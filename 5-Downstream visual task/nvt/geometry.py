import numpy as np


def clip_xyxy(b, W, H):
    x1, y1, x2, y2 = map(float, b)
    x1 = min(max(x1, 0.0), W - 1.0)
    y1 = min(max(y1, 0.0), H - 1.0)
    x2 = min(max(x2, 0.0), W - 1.0)
    y2 = min(max(y2, 0.0), H - 1.0)
    if x2 <= x1:
        x2 = min(W - 1.0, x1 + 1.0)
    if y2 <= y1:
        y2 = min(H - 1.0, y1 + 1.0)
    return np.array([x1, y1, x2, y2], dtype=np.float32)


def clip_xywh(x, y, w, h, W, H):
    x, y, w, h = map(float, (x, y, w, h))
    w = max(1.0, w)
    h = max(1.0, h)
    x1 = max(0.0, min(x, W - 1.0))
    y1 = max(0.0, min(y, H - 1.0))
    x2 = max(0.0, min(x + w, float(W)))
    y2 = max(0.0, min(y + h, float(H)))
    if x2 <= x1 + 1:
        x2 = min(float(W), x1 + 2.0)
    if y2 <= y1 + 1:
        y2 = min(float(H), y1 + 2.0)
    xi, yi = int(round(x1)), int(round(y1))
    wi, hi = int(round(x2 - x1)), int(round(y2 - y1))
    wi = max(1, min(wi, W - xi))
    hi = max(1, min(hi, H - yi))
    return xi, yi, wi, hi


def expand_xywh(x, y, w, h, pad, W, H):
    return clip_xywh(x - pad, y - pad, w + 2 * pad, h + 2 * pad, W, H)


def pad_xyxy(b, pad, W, H):
    x1, y1, x2, y2 = map(float, b)
    return clip_xyxy([x1 - pad, y1 - pad, x2 + pad, y2 + pad], W, H)


def bbox_area_xyxy(b):
    x1, y1, x2, y2 = map(float, b)
    return max(0.0, x2 - x1) * max(0.0, y2 - y1)


def bbox_xyxy_to_cxcywh(b):
    x1, y1, x2, y2 = map(float, b)
    w = max(1.0, x2 - x1)
    h = max(1.0, y2 - y1)
    return np.array([x1 + 0.5 * w, y1 + 0.5 * h, w, h], dtype=np.float32)


def bbox_cxcywh_to_xyxy(z):
    cx, cy, w, h = map(float, z)
    w, h = max(1.0, w), max(1.0, h)
    return np.array([cx - 0.5 * w, cy - 0.5 * h, cx + 0.5 * w, cy + 0.5 * h], dtype=np.float32)


def bbox_xywh_to_xyxy(b):
    x, y, w, h = map(float, b)
    return np.array([x, y, x + w, y + h], dtype=np.float32)


def bbox_xyxy_to_cxcy(b):
    x1, y1, x2, y2 = map(float, b)
    return 0.5 * (x1 + x2), 0.5 * (y1 + y2)


def iou_xyxy(a, b):
    ax1, ay1, ax2, ay2 = map(float, a)
    bx1, by1, bx2, by2 = map(float, b)
    ix1, iy1 = max(ax1, bx1), max(ay1, by1)
    ix2, iy2 = min(ax2, bx2), min(ay2, by2)
    iw, ih = max(0.0, ix2 - ix1), max(0.0, iy2 - iy1)
    inter = iw * ih
    area_a = bbox_area_xyxy(a)
    area_b = bbox_area_xyxy(b)
    return inter / (area_a + area_b - inter + 1e-9)
