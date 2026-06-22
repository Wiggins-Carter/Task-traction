import os
import time

import cv2
import numpy as np

from ..common import ensure_dir, read_frame, to_gray, frame_path, build_median_background, maybe_blur
from ..flow import calc_farneback, flow_hsv_vis
from ..labels import load_labelme_mask, f1_score
from ..postprocess import motion_mask_raw
from ..roi import load_xywh_roi, roi_frame_id
from ..viz import mask_overlay


_BACKGROUND_ENABLED = True
_BACKGROUND_SAMPLE_NUM = 100
_BACKGROUND_RANDOM_SEED = 0
_BACKGROUND_SAVE = False


def _paste_gray(mask, H, W, roi):
    x, y, w, h = roi
    out = np.zeros((H, W), dtype=np.uint8)
    out[y:y + h, x:x + w] = mask
    return out


def _paste_bgr(img, H, W, roi):
    x, y, w, h = roi
    out = np.zeros((H, W, 3), dtype=np.uint8)
    out[y:y + h, x:x + w] = img
    return out


def run(cfg):
    p, fcfg, rcfg, scfg = cfg.project, cfg.flow, cfg.roi, cfg.segmentation
    out_dir = scfg.output_dir or os.path.join(p.output_root, "segmentation")
    ensure_dir(out_dir)
    if scfg.save_flow_vis:
        ensure_dir(os.path.join(out_dir, "flow_vis"))
    if scfg.save_eval_overlay:
        ensure_dir(os.path.join(out_dir, "eval_overlay"))

    gray_bg = None
    if _BACKGROUND_ENABLED:
        bg, gray_bg = build_median_background(p.image_dir, p.image_ext, p.start_id, p.end_id,
                                              _BACKGROUND_SAMPLE_NUM, _BACKGROUND_RANDOM_SEED)
        if _BACKGROUND_SAVE:
            cv2.imwrite(os.path.join(out_dir, "median_background.jpg"), bg)

    rows, elapsed = [], []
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

        roi = (0, 0, W, H)
        note = "full"
        if rcfg.enabled:
            rid = roi_frame_id(i, rcfg.id_mode)
            roi0 = load_xywh_roi(p.roi_dir, rid, W, H, pad=rcfg.pad_segmentation, pick=scfg.mem_pick)
            if roi0 is None and str(rcfg.fallback).lower() == "skip":
                continue
            if roi0 is not None:
                roi, note = roi0, f"roi:{rid}"

        x, y, w, h = roi
        t0 = time.time()
        flow = calc_farneback(gprev[y:y + h, x:x + w], gcurr[y:y + h, x:x + w], fcfg)
        dt = time.time() - t0
        if i > int(p.start_id) + 10:
            elapsed.append(dt)

        mask_roi = motion_mask_raw(flow, scfg)
        mask = _paste_gray(mask_roi, H, W, roi)
        cv2.imwrite(os.path.join(out_dir, f"{i}.{p.image_ext}"), mask)

        if scfg.save_flow_vis:
            cv2.imwrite(os.path.join(out_dir, "flow_vis", f"{i}.{p.image_ext}"),
                        _paste_bgr(flow_hsv_vis(flow), H, W, roi))

        gt = load_labelme_mask(os.path.join(p.seg_label_dir, f"{i}.json"), H, W, scfg.label_class_filter)
        if gt is not None:
            if not (gt > 0).any() and str(scfg.empty_gt_policy).lower() == "skip":
                pass
            else:
                f1, tp, fp, fn = f1_score(mask, gt)
                rows.append([i, f1, tp, fp, fn, note, dt])
                if scfg.save_eval_overlay:
                    ov = mask_overlay(curr, mask, gt, scfg.overlay_alpha)
                    cv2.imwrite(os.path.join(out_dir, "eval_overlay", f"{i}.{p.image_ext}"), ov)

        if scfg.verbose:
            print(f"[segmentation] {i}: {note}, dt={dt:.4f}s")

    if scfg.verbose:
        mean_f1 = float(np.mean([r[1] for r in rows])) if rows else float("nan")
        avg_t = np.mean(elapsed) if elapsed else float("nan")
        print(f"[segmentation] mean_f1={mean_f1:.4f}, avg_flow_time={avg_t:.6f}s")
