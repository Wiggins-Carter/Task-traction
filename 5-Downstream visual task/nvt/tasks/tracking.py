import os
import time

import cv2
import numpy as np

from ..common import ensure_dir, read_frame, to_gray, frame_path, build_median_background, maybe_blur
from ..filters import BBoxKalman
from ..flow import calc_farneback, align_curr_to_prev, flow_hsv_vis
from ..geometry import bbox_xyxy_to_cxcywh, iou_xyxy
from ..labels import load_gt_bbox_xyxy
from ..postprocess import motion_mask_norm, mask_to_bboxes, choose_candidates
from ..roi import load_xyxy_roi, roi_frame_id
from ..viz import tracking_overlay, draw_rect, COL


_BACKGROUND_ENABLED = True
_BACKGROUND_SAMPLE_NUM = 100
_BACKGROUND_RANDOM_SEED = 0
_BACKGROUND_SAVE = False


def _select_measurement(boxes, pred_box, cfg):
    if boxes is None or len(boxes) == 0:
        return None, -1.0
    if str(cfg.meas_select).lower() == "largest" or pred_box is None:
        return max(boxes, key=lambda b: (b[2] - b[0]) * (b[3] - b[1]))[:4], 1.0
    best, best_iou = None, -1.0
    for b in boxes:
        s = iou_xyxy(pred_box, b[:4])
        if s > best_iou:
            best_iou, best = s, b[:4]
    return (best, best_iou) if best_iou >= float(cfg.assoc_iou_thresh) else (None, best_iou)


def run(cfg):
    p, fcfg, rcfg, tcfg = cfg.project, cfg.flow, cfg.roi, cfg.tracking
    out_dir = tcfg.output_dir or os.path.join(p.output_root, "tracking")
    ensure_dir(out_dir)
    flow_dir = os.path.join(out_dir, "flow_vis")
    pred_dir = os.path.join(out_dir, "pred_only")
    if tcfg.save_flow_vis:
        ensure_dir(flow_dir)
    if tcfg.save_pred_only:
        ensure_dir(pred_dir)

    gray_bg = None
    if _BACKGROUND_ENABLED:
        bg, gray_bg = build_median_background(p.image_dir, p.image_ext, p.start_id, p.end_id,
                                              _BACKGROUND_SAMPLE_NUM, _BACKGROUND_RANDOM_SEED)
        if _BACKGROUND_SAVE:
            cv2.imwrite(os.path.join(out_dir, "median_background.jpg"), bg)

    kf = BBoxKalman(dt=1.0)
    kf.set_noise(tcfg.kf_q_pos, tcfg.kf_q_size, tcfg.kf_r_pos, tcfg.kf_r_size)
    inited, missed = False, 0

    eval_count = eval_success = 0
    eval_sum = 0.0
    elapsed = []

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

        roi = None
        if rcfg.enabled:
            roi = load_xyxy_roi(p.roi_dir, roi_frame_id(i, rcfg.id_mode), W, H,
                                pad=rcfg.pad_tracking, min_size=rcfg.min_size)

        if roi is not None:
            x1, y1, x2, y2 = roi.astype(int).tolist()
            gprev_r, gcurr_r = gprev[y1:y2, x1:x2], gcurr[y1:y2, x1:x2]
            offset = (x1, y1)
        else:
            gprev_r, gcurr_r = gprev, gcurr
            offset = (0, 0)

        gcurr_aligned, _, _ = align_curr_to_prev(gprev_r, gcurr_r, tcfg)
        t0 = time.time()
        flow = calc_farneback(gprev_r, gcurr_aligned, fcfg)
        dt = time.time() - t0
        if i > int(p.start_id) + 10:
            elapsed.append(dt)

        mask, flow_used = motion_mask_norm(flow, tcfg, fcfg.remove_global_flow,
                                           fcfg.global_flow_method, fcfg.global_flow_sample_stride)
        boxes = mask_to_bboxes(mask, tcfg.min_contour_area, tcfg.nms_iou_thresh, offset)
        candidates = choose_candidates(boxes, tcfg)

        pred_for_assoc = None
        if tcfg.enable_kf and inited:
            kf.predict()
            pred_for_assoc = kf.get_filt_xyxy()

        meas, meas_iou = _select_measurement(boxes, pred_for_assoc, tcfg)

        if tcfg.enable_kf:
            if not inited and meas is not None:
                kf.init_from_measurement(bbox_xyxy_to_cxcywh(meas))
                inited, missed = True, 0
            elif inited:
                if meas is not None:
                    kf.update(bbox_xyxy_to_cxcywh(meas))
                    missed = 0
                else:
                    missed += 1
                if missed >= int(tcfg.max_missed):
                    inited, missed = False, 0

        filt = kf.get_filt_xyxy() if inited else None
        pred = kf.get_pred_next_xyxy() if inited else None
        gt, _ = load_gt_bbox_xyxy(p.track_label_dir, i, W, H)

        piou = iou_xyxy(pred, gt) if (pred is not None and gt is not None) else -1.0
        fiou = iou_xyxy(filt, gt) if (filt is not None and gt is not None) else -1.0
        if pred is not None and gt is not None:
            eval_count += 1
            eval_sum += piou
            eval_success += int(piou >= float(tcfg.success_iou_thresh))

        vis = tracking_overlay(curr, candidates, meas, filt, pred, roi, gt, tcfg.draw_gt_on_vis)
        cv2.imwrite(os.path.join(out_dir, f"{i}.{p.image_ext}"), vis)

        if tcfg.save_pred_only:
            v2 = curr.copy()
            if tcfg.draw_gt_on_pred_only and gt is not None:
                draw_rect(v2, gt, COL["gt"], 2)
            if pred is not None:
                draw_rect(v2, pred, COL["pred"], 3)
            cv2.imwrite(os.path.join(pred_dir, f"{i}.{p.image_ext}"), v2)

        if tcfg.save_flow_vis:
            fv = flow_hsv_vis(flow_used)
            if roi is not None:
                canvas = np.zeros_like(curr)
                x1, y1, x2, y2 = roi.astype(int).tolist()
                canvas[y1:y2, x1:x2] = fv
                fv = canvas
            cv2.imwrite(os.path.join(flow_dir, f"{i}.{p.image_ext}"), fv)

        if tcfg.verbose:
            print(f"[tracking] {i}: IoU={piou:.3f}, dt={dt:.4f}s, meas={meas_iou:.3f}")

    if tcfg.verbose:
        mean_iou = eval_sum / eval_count if eval_count else float("nan")
        succ = eval_success / eval_count if eval_count else float("nan")
        avg_t = np.mean(elapsed) if elapsed else float("nan")
        print(f"[tracking] mean_iou={mean_iou:.4f}, success={succ:.4f}, avg_flow_time={avg_t:.6f}s")
