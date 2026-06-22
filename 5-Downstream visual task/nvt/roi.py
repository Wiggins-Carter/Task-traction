import os
from typing import Optional, Tuple

import numpy as np

from .geometry import clip_xywh, expand_xywh, clip_xyxy, bbox_xywh_to_xyxy, pad_xyxy, bbox_area_xyxy


def _boxes_array(raw):
    arr = np.asarray(raw)
    if arr.size == 0:
        return np.empty((0, 4), dtype=np.float32)
    if arr.ndim == 1:
        arr = arr.reshape(1, -1)
    if arr.shape[1] < 4:
        return np.empty((0, 4), dtype=np.float32)
    return arr[:, :4].astype(np.float32)


def _pick_xywh(boxes, mode="largest"):
    if boxes is None or len(boxes) == 0:
        return None
    if str(mode).lower() == "first":
        return boxes[0, :4].astype(np.float32)
    areas = np.maximum(0, boxes[:, 2]) * np.maximum(0, boxes[:, 3])
    return boxes[int(np.argmax(areas)), :4].astype(np.float32)


def load_xywh_roi(roi_dir: str, frame_id: int, W: int, H: int, pad: int = 0, pick: str = "largest") -> Optional[Tuple[int, int, int, int]]:
    path = os.path.join(roi_dir, f"{frame_id}.npy")
    if not os.path.exists(path):
        return None
    try:
        boxes = _boxes_array(np.load(path, allow_pickle=True))
    except Exception:
        return None
    b = _pick_xywh(boxes, pick)
    if b is None:
        return None
    x, y, w, h = map(float, b)
    x, y, w, h = clip_xywh(x, y, w, h, W, H)
    if int(pad) > 0:
        x, y, w, h = expand_xywh(x, y, w, h, int(pad), W, H)
    if w <= 1 or h <= 1:
        return None
    return x, y, w, h


def load_xyxy_roi(roi_dir: str, frame_id: int, W: int, H: int, pad: int = 0, min_size: int = 1) -> Optional[np.ndarray]:
    xywh = load_xywh_roi(roi_dir, frame_id, W, H, pad=0)
    if xywh is None:
        return None
    b = clip_xyxy(bbox_xywh_to_xyxy(xywh), W, H)
    if int(pad) > 0:
        b = pad_xyxy(b, int(pad), W, H)
    if bbox_area_xyxy(b) < max(4, int(min_size) ** 2):
        return None
    return b.astype(np.float32)


def roi_frame_id(i: int, mode: str):
    return i - 1 if str(mode).lower() == "prev" else i
