import cv2
import numpy as np


def calc_farneback(prev_gray, curr_gray, cfg):
    return cv2.calcOpticalFlowFarneback(
        prev_gray, curr_gray, None,
        float(cfg.pyr_scale), int(cfg.levels), int(cfg.winsize), int(cfg.iterations),
        int(cfg.poly_n), float(cfg.poly_sigma), int(cfg.flags)
    )


def flow_hsv_vis(flow):
    mag, ang = cv2.cartToPolar(flow[..., 0], flow[..., 1])
    hsv = np.zeros((flow.shape[0], flow.shape[1], 3), dtype=np.uint8)
    hsv[..., 1] = 255
    hsv[..., 0] = (ang * 180 / np.pi / 2).astype(np.uint8)
    hsv[..., 2] = cv2.normalize(mag, None, 0, 255, cv2.NORM_MINMAX).astype(np.uint8)
    return cv2.cvtColor(hsv, cv2.COLOR_HSV2BGR)


def global_flow(flow, method="median", stride=4):
    stride = max(1, int(stride))
    u = flow[::stride, ::stride, 0].reshape(-1)
    v = flow[::stride, ::stride, 1].reshape(-1)
    if str(method).lower() == "mean":
        return float(np.mean(u)), float(np.mean(v))
    return float(np.median(u)), float(np.median(v))


def residual_flow(flow, enabled=False, method="median", stride=4):
    out = flow.copy()
    if enabled:
        u0, v0 = global_flow(out, method, stride)
        out[..., 0] -= u0
        out[..., 1] -= v0
    return out


def estimate_warp_ecc(prev_gray, curr_gray, cfg):
    motion = cv2.MOTION_HOMOGRAPHY if str(cfg.ecc_motion).lower() == "homography" else cv2.MOTION_AFFINE
    prev_gray = _u8(prev_gray)
    curr_gray = _u8(curr_gray)
    scale = float(cfg.ecc_downscale)
    if scale and scale != 1.0:
        prev_s = cv2.resize(prev_gray, None, fx=scale, fy=scale, interpolation=cv2.INTER_AREA)
        curr_s = cv2.resize(curr_gray, None, fx=scale, fy=scale, interpolation=cv2.INTER_AREA)
    else:
        prev_s, curr_s = prev_gray, curr_gray
    warp = np.eye(3, dtype=np.float32) if motion == cv2.MOTION_HOMOGRAPHY else np.eye(2, 3, dtype=np.float32)
    criteria = (cv2.TERM_CRITERIA_EPS | cv2.TERM_CRITERIA_COUNT, int(cfg.ecc_iters), float(cfg.ecc_eps))
    try:
        _, warp = cv2.findTransformECC(prev_s, curr_s, warp, motion, criteria, None, int(cfg.ecc_gauss))
    except cv2.error:
        return None
    if scale and scale != 1.0:
        s = 1.0 / scale
        if warp.shape == (2, 3):
            warp = warp.copy()
            warp[0, 2] *= s
            warp[1, 2] *= s
        else:
            S = np.array([[s, 0, 0], [0, s, 0], [0, 0, 1]], dtype=np.float32)
            warp = S @ warp @ np.linalg.inv(S)
    return warp


def align_curr_to_prev(prev_gray, curr_gray, cfg):
    if not bool(cfg.enable_warp) or str(cfg.warp_method).lower() == "none":
        return curr_gray, None, "warp_off"
    warp = estimate_warp_ecc(prev_gray, curr_gray, cfg)
    if warp is None:
        return curr_gray, None, "ecc_fail"
    H, W = curr_gray.shape[:2]
    if warp.shape == (3, 3):
        out = cv2.warpPerspective(curr_gray, warp, (W, H), flags=cv2.INTER_LINEAR + cv2.WARP_INVERSE_MAP)
    else:
        out = cv2.warpAffine(curr_gray, warp, (W, H), flags=cv2.INTER_LINEAR + cv2.WARP_INVERSE_MAP)
    return out, warp, "ecc_ok"


def _u8(gray):
    if gray.dtype == np.uint8:
        return gray
    return cv2.normalize(gray, None, 0, 255, cv2.NORM_MINMAX).astype(np.uint8)
