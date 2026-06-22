import json
import os
from typing import Optional, Tuple

import cv2
import numpy as np

from .geometry import clip_xyxy, bbox_area_xyxy


def _is_norm(vals):
    if len(vals) == 0:
        return False
    vals = np.asarray(vals, dtype=np.float32)
    return float(vals.min()) >= 0.0 and float(vals.max()) <= 1.5


def _pick_largest(boxes):
    if not boxes:
        return None
    return max(boxes, key=bbox_area_xyxy)


def load_gt_bbox_xyxy(label_dir: str, frame_id: int, W: int, H: int):
    if not label_dir or not os.path.isdir(label_dir):
        return None, "gt_dir_invalid"
    txt_path = os.path.join(label_dir, f"{frame_id}.txt")
    json_path = os.path.join(label_dir, f"{frame_id}.json")

    if os.path.exists(txt_path):
        boxes = []
        try:
            with open(txt_path, "r", encoding="utf-8") as f:
                for line in f:
                    p = line.strip().split()
                    if len(p) < 5:
                        continue
                    cx, cy, w, h = map(float, p[1:5])
                    if _is_norm([cx, cy, w, h]):
                        cx, w = cx * W, w * W
                        cy, h = cy * H, h * H
                    boxes.append(clip_xyxy([cx - 0.5 * w, cy - 0.5 * h, cx + 0.5 * w, cy + 0.5 * h], W, H))
            gt = _pick_largest(boxes)
            return (gt.astype(np.float32), "gt_txt_ok") if gt is not None else (None, "gt_txt_empty")
        except Exception:
            return None, "gt_txt_fail"

    if os.path.exists(json_path):
        boxes = []
        try:
            with open(json_path, "r", encoding="utf-8") as f:
                data = json.load(f)
            for sh in data.get("shapes", []):
                if str(sh.get("shape_type", "")).lower() != "rectangle":
                    continue
                pts = sh.get("points", [])
                if len(pts) < 2:
                    continue
                (x1, y1), (x2, y2) = pts[0], pts[1]
                if _is_norm([x1, y1, x2, y2]):
                    x1, x2 = x1 * W, x2 * W
                    y1, y2 = y1 * H, y2 * H
                boxes.append(clip_xyxy([min(x1, x2), min(y1, y2), max(x1, x2), max(y1, y2)], W, H))
            gt = _pick_largest(boxes)
            return (gt.astype(np.float32), "gt_json_ok") if gt is not None else (None, "gt_json_empty")
        except Exception:
            return None, "gt_json_fail"
    return None, "gt_missing"


def _parse_label(x):
    try:
        return int(float(str(x).strip()))
    except Exception:
        return None


def load_labelme_mask(json_path: str, H: int, W: int, class_filter=None) -> Optional[np.ndarray]:
    if not os.path.isfile(json_path):
        return None
    try:
        with open(json_path, "r", encoding="utf-8") as f:
            data = json.load(f)
    except Exception:
        return None
    mask = np.zeros((H, W), dtype=np.uint8)
    ok = False
    for sh in data.get("shapes", []):
        pts = sh.get("points", None)
        if not pts or len(pts) < 2:
            continue
        if class_filter is not None and _parse_label(sh.get("label")) != int(class_filter):
            continue
        arr = np.asarray(pts, dtype=np.float32)
        arr[:, 0] = np.clip(arr[:, 0], 0, W - 1)
        arr[:, 1] = np.clip(arr[:, 1], 0, H - 1)
        pts_i = arr.astype(np.int32)
        st = str(sh.get("shape_type", "")).lower()
        if st == "polygon" and len(pts_i) >= 3:
            cv2.fillPoly(mask, [pts_i.reshape(-1, 1, 2)], 255)
            ok = True
        elif st == "rectangle":
            x1, y1 = pts_i[0]
            x2, y2 = pts_i[1]
            xa, xb = min(x1, x2), max(x1, x2)
            ya, yb = min(y1, y2), max(y1, y2)
            if xb > xa and yb > ya:
                cv2.rectangle(mask, (xa, ya), (xb, yb), 255, -1)
                ok = True
    return mask if ok else None


def f1_score(pred_255, gt_255):
    pred = pred_255 > 0
    gt = gt_255 > 0
    tp = int(np.logical_and(pred, gt).sum())
    fp = int(np.logical_and(pred, ~gt).sum())
    fn = int(np.logical_and(~pred, gt).sum())
    denom = 2 * tp + fp + fn
    return (float(2 * tp / denom) if denom else 0.0), tp, fp, fn
