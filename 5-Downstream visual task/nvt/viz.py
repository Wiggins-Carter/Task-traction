import cv2
import numpy as np

from .geometry import clip_xyxy


COL = {
    "roi": (0, 128, 255),
    "cand": (255, 255, 0),
    "meas": (0, 255, 255),
    "pred": (0, 0, 255),
    "gt": (0, 255, 0),
}


def draw_rect(img, b, color, thickness=2):
    H, W = img.shape[:2]
    bb = clip_xyxy(b, W, H).astype(int)
    cv2.rectangle(img, (bb[0], bb[1]), (bb[2], bb[3]), color, int(thickness), lineType=cv2.LINE_AA)
    return img


def draw_point(img, x, y, color=(0, 0, 255), radius=4, thickness=-1):
    H, W = img.shape[:2]
    xi = max(0, min(W - 1, int(round(float(x)))))
    yi = max(0, min(H - 1, int(round(float(y)))))
    cv2.circle(img, (xi, yi), int(radius), color, int(thickness), lineType=cv2.LINE_AA)
    return img


def tracking_overlay(frame, candidates, meas, filt, pred, roi=None, gt=None, show_gt=True):
    vis = frame.copy()
    if roi is not None:
        draw_rect(vis, roi, COL["roi"], 2)
    for b in candidates:
        draw_rect(vis, b[:4], COL["cand"], 2)
    if meas is not None:
        draw_rect(vis, meas, COL["meas"], 2)
    if filt is not None:
        draw_rect(vis, filt, COL["cand"], 2)
    if pred is not None:
        draw_rect(vis, pred, COL["pred"], 3)
    if show_gt and gt is not None:
        draw_rect(vis, gt, COL["gt"], 2)
    return vis


def mask_overlay(bgr, pred_255, gt_255, alpha=0.35):
    vis = bgr.copy()
    color = np.zeros_like(vis, dtype=np.uint8)
    if gt_255 is not None:
        color[gt_255 > 0, 1] = 255
    if pred_255 is not None:
        color[pred_255 > 0, 2] = 255
    return cv2.addWeighted(vis, 1.0, color, float(alpha), 0.0)
