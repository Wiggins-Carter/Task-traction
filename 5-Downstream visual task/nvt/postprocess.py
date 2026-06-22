import cv2
import numpy as np

from .geometry import bbox_area_xyxy


def nms_xyxy(dets: np.ndarray, thresh: float):
    if dets is None or len(dets) == 0:
        return []
    x1, y1, x2, y2, scores = dets[:, 0], dets[:, 1], dets[:, 2], dets[:, 3], dets[:, 4]
    areas = (y2 - y1 + 1) * (x2 - x1 + 1)
    order = scores.argsort()[::-1]
    keep = []
    while order.size:
        i = int(order[0])
        keep.append(i)
        xx1 = np.maximum(x1[i], x1[order[1:]])
        yy1 = np.maximum(y1[i], y1[order[1:]])
        xx2 = np.minimum(x2[i], x2[order[1:]])
        yy2 = np.minimum(y2[i], y2[order[1:]])
        inter = np.maximum(0, xx2 - xx1 + 1) * np.maximum(0, yy2 - yy1 + 1)
        iou = inter / (areas[i] + areas[order[1:]] - inter + 1e-9)
        order = order[np.where(iou <= thresh)[0] + 1]
    return keep


def motion_mask_norm(flow, cfg, remove_bg=False, method="median", stride=4):
    from .flow import residual_flow
    f = residual_flow(flow, remove_bg, method, stride)
    mag, _ = cv2.cartToPolar(f[..., 0], f[..., 1])
    mag_u8 = cv2.normalize(mag, None, 0, 255, cv2.NORM_MINMAX).astype(np.uint8)
    k = max(1, int(cfg.morph_kernel_size))
    kernel = cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (k, k))
    mag_u8 = cv2.morphologyEx(mag_u8, cv2.MORPH_CLOSE, kernel)
    _, mask = cv2.threshold(mag_u8, float(cfg.bin_thresh), 255, cv2.THRESH_BINARY)
    return mask, f


def motion_mask_raw(flow, cfg):
    mag, _ = cv2.cartToPolar(flow[..., 0], flow[..., 1])
    mask = (mag > float(cfg.bin_thresh)).astype(np.uint8) * 255
    k = max(1, int(cfg.morph_kernel_size))
    kernel = cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (k, k))
    for _ in range(max(0, int(cfg.morph_iterations))):
        mask = cv2.dilate(mask, kernel)
        mask = cv2.erode(mask, kernel)
    _, mask = cv2.threshold(mask, 1, 255, cv2.THRESH_BINARY)
    return mask


def mask_to_bboxes(mask, min_area, nms_iou, offset_xy=(0, 0)):
    contours, _ = cv2.findContours(mask.copy(), cv2.RETR_EXTERNAL, cv2.CHAIN_APPROX_SIMPLE)
    boxes = []
    ox, oy = offset_xy
    for c in contours:
        area = float(cv2.contourArea(c))
        if area < float(min_area):
            continue
        x, y, w, h = cv2.boundingRect(c)
        boxes.append([x + ox, y + oy, x + w + ox, y + h + oy, area])
    if not boxes:
        return None
    boxes = np.asarray(boxes, dtype=np.float32)
    boxes = boxes[boxes[:, 4].argsort()[::-1]]
    return boxes[nms_xyxy(boxes, nms_iou)]


def choose_candidates(boxes, cfg):
    if boxes is None or len(boxes) == 0:
        return []
    if str(cfg.output_mode).lower() == "largest":
        return [max(boxes, key=lambda b: bbox_area_xyxy(b[:4])).tolist()]
    max_area = max(bbox_area_xyxy(b[:4]) for b in boxes)
    return [b.tolist() for b in boxes if bbox_area_xyxy(b[:4]) >= float(cfg.keep_boxes_area_ratio) * max_area]
