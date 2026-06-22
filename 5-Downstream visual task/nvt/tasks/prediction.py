import os
import time

import cv2
import numpy as np

from ..common import ensure_dir, read_frame, to_gray, frame_path, build_median_background, maybe_blur
from ..filters import FlowDrivenUKF
from ..flow import calc_farneback
from ..geometry import bbox_xywh_to_xyxy, pad_xyxy, clip_xyxy, bbox_xyxy_to_cxcy
from ..labels import load_gt_bbox_xyxy
from ..postprocess import motion_mask_norm, mask_to_bboxes
from ..roi import load_xywh_roi, roi_frame_id
from ..viz import draw_point, draw_rect, COL
from ..geometry import iou_xyxy


_BACKGROUND_ENABLED = True
_BACKGROUND_SAMPLE_NUM = 100
_BACKGROUND_RANDOM_SEED = 0
_BACKGROUND_SAVE = False


def _select_center(boxes, pred_box, cfg):
    if boxes is None or len(boxes) == 0:
        return None, "none"
    if str(cfg.meas_select).lower() == "largest" or pred_box is None:
        b = boxes[0, :4]
        return bbox_xyxy_to_cxcy(b), "largest"
    best, score = None, -1.0
    for b in boxes:
        s = iou_xyxy(pred_box, b[:4])
        if s > score:
            score, best = s, b[:4]
    if best is not None and score >= float(cfg.assoc_iou_thresh):
        return bbox_xyxy_to_cxcy(best), f"assoc:{score:.3f}"
    return None, f"reject:{score:.3f}"


def _flow_displacement(flow, mask, cfg):
    sel = mask > 0 if mask is not None else None
    if sel is not None and int(sel.sum()) >= int(cfg.flow_min_motion_pixels):
        u, v = flow[..., 0][sel], flow[..., 1][sel]
    else:
        u, v = flow[..., 0].reshape(-1), flow[..., 1].reshape(-1)
    if str(cfg.flow_stat).lower() == "mean":
        return float(np.mean(u)), float(np.mean(v))
    return float(np.median(u)), float(np.median(v))


def _map_boxes(boxes, ox, oy):
    if boxes is None:
        return None
    out = boxes.copy()
    out[:, 0:4:2] += float(ox)
    out[:, 1:4:2] += float(oy)
    return out


def run(cfg):
    p, fcfg, rcfg, pcfg = cfg.project, cfg.flow, cfg.roi, cfg.prediction
    out_dir = pcfg.output_dir or os.path.join(p.output_root, "prediction")
    vis_dir = os.path.join(out_dir, "vis")
    ensure_dir(out_dir)
    ensure_dir(vis_dir)

    gray_bg = None
    if _BACKGROUND_ENABLED:
        bg, gray_bg = build_median_background(p.image_dir, p.image_ext, p.start_id, p.end_id,
                                              _BACKGROUND_SAMPLE_NUM, _BACKGROUND_RANDOM_SEED)
        if _BACKGROUND_SAVE:
            cv2.imwrite(os.path.join(out_dir, "median_background.jpg"), bg)

    fd = FlowDrivenUKF(pcfg)
    rows, ce_vals, elapsed = [], [], []

    for i in range(int(p.start_id) + 1, int(p.end_id) + 1):
        prev = read_frame(frame_path(p.image_dir, i - 1, p.image_ext))
        curr = read_frame(frame_path(p.image_dir, i, p.image_ext))
        H, W = curr.shape[:2]
        gprev, gcurr = to_gray(prev), to_gray(curr)

        if _BACKGROUND_ENABLED and gray_bg is not None:
            gprev = cv2.absdiff(gprev, gray_bg)
            gcurr = cv2.absdiff(gcurr, gray_bg)

        gprev = maybe_blur(gprev, fcfg.gaussian_blur, fcfg.blur_ksize)
        gcurr = maybe_blur(gcurr, fcfg.gaussian_blur, fcfg.blur_ksize)

        roi_xyxy = None
        used_roi = False
        if rcfg.enabled:
            xywh = load_xywh_roi(p.roi_dir, roi_frame_id(i, rcfg.id_mode), W, H, pad=0)
            if xywh is not None:
                roi_xyxy = pad_xyxy(clip_xyxy(bbox_xywh_to_xyxy(xywh), W, H), rcfg.pad_prediction, W, H)
                used_roi = True

        if roi_xyxy is None:
            roi_xyxy = np.array([0, 0, W - 1, H - 1], dtype=np.float32)

        x1, y1, x2, y2 = map(int, map(round, roi_xyxy))
        x1, y1 = max(0, x1), max(0, y1)
        x2, y2 = min(W, max(x2, x1 + 8)), min(H, max(y2, y1 + 8))

        t0 = time.time()
        flow = calc_farneback(gprev[y1:y2, x1:x2], gcurr[y1:y2, x1:x2], fcfg)
        dt = time.time() - t0
        if i > int(p.start_id) + 10:
            elapsed.append(dt)

        mask, flow_use = motion_mask_norm(flow, pcfg, fcfg.remove_global_flow,
                                          fcfg.global_flow_method, fcfg.global_flow_sample_stride)
        boxes = _map_boxes(mask_to_bboxes(mask, pcfg.min_contour_area, pcfg.nms_iou_thresh), x1, y1)
        meas, meas_note = _select_center(boxes, fd.get_pred_bbox_for_assoc(80.0), pcfg)
        du, dv = _flow_displacement(flow_use, mask, pcfg)
        fd.set_control(du, dv)

        if not fd.inited and meas is not None:
            fd.init(meas[0], meas[1])
        if fd.inited:
            fd.predict()
            fd.update(meas)

        traj = fd.predict_k_steps_list(int(pcfg.horizon))
        future_id = i + int(pcfg.horizon)
        ce, gt_center = float("nan"), None
        if future_id <= int(p.end_id):
            gt, _ = load_gt_bbox_xyxy(p.track_label_dir, future_id, W, H)
            if gt is not None and fd.inited and len(traj) >= int(pcfg.horizon):
                gt_center = bbox_xyxy_to_cxcy(gt)
                ce = float(np.hypot(traj[-1, 0] - gt_center[0], traj[-1, 1] - gt_center[1]))
                ce_vals.append(ce)

        rec = {"frame_id": i, "future_id": future_id, "ce": ce, "du": du, "dv": dv,
               "flow_time": dt, "meas": meas_note, "used_roi": int(used_roi),
               "roi_x1": x1, "roi_y1": y1, "roi_x2": x2, "roi_y2": y2}
        for k in range(1, int(pcfg.horizon) + 1):
            rec[f"future_id_{k}"] = i + k
            rec[f"pred_cx_{k}"] = float(traj[k - 1, 0]) if fd.inited and len(traj) >= k else float("nan")
            rec[f"pred_cy_{k}"] = float(traj[k - 1, 1]) if fd.inited and len(traj) >= k else float("nan")
        rows.append(rec)

        vis = curr.copy()
        if pcfg.draw_roi:
            draw_rect(vis, [x1, y1, x2, y2], COL["roi"], 2)
        if pcfg.draw_mask_boxes and boxes is not None:
            for b in boxes[:5]:
                draw_rect(vis, b[:4], COL["meas"], 2)
        if pcfg.draw_meas_center and meas is not None:
            draw_point(vis, meas[0], meas[1], COL["meas"], pcfg.meas_point_radius)
        if pcfg.draw_pred_traj and fd.inited:
            for px, py in traj:
                draw_point(vis, px, py, COL["pred"], pcfg.pred_point_radius)
        if pcfg.draw_gt_future and gt_center is not None:
            draw_point(vis, gt_center[0], gt_center[1], COL["gt"], pcfg.gt_point_radius)
        cv2.imwrite(os.path.join(vis_dir, f"{i}.{p.image_ext}"), vis)

        if pcfg.verbose:
            print(f"[prediction] {i}: CE={ce:.3f}, du={du:.2f}, dv={dv:.2f}, {meas_note}")

    if pcfg.verbose:
        mean_ce = np.mean(ce_vals) if ce_vals else float("nan")
        avg_t = np.mean(elapsed) if elapsed else float("nan")
        print(f"[prediction] mean_ce={mean_ce:.4f}, avg_flow_time={avg_t:.6f}s")
