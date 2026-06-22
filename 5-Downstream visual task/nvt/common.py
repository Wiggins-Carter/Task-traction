import os
import random
from typing import Tuple

import cv2
import numpy as np


def ensure_dir(path: str):
    os.makedirs(path, exist_ok=True)


def read_frame(path: str):
    img = cv2.imread(path)
    if img is None:
        raise RuntimeError(f"Failed to read image: {path}")
    return img


def to_gray(bgr: np.ndarray):
    return cv2.cvtColor(bgr, cv2.COLOR_BGR2GRAY)


def odd_kernel(k: int) -> int:
    k = max(1, int(k))
    return k + 1 if k % 2 == 0 else k


def frame_path(image_dir: str, idx: int, ext: str):
    return os.path.join(image_dir, f"{idx}.{ext}")


def build_median_background(image_dir: str, image_ext: str, start_id: int, end_id: int,
                            sample_num: int, seed: int) -> Tuple[np.ndarray, np.ndarray]:
    ids = list(range(int(start_id), int(end_id) + 1))
    if not ids:
        raise ValueError("empty frame range")
    random.seed(int(seed))
    sample_ids = random.sample(ids, min(int(sample_num), len(ids)))
    frames = [read_frame(frame_path(image_dir, i, image_ext)) for i in sample_ids]
    bg = np.median(np.stack(frames, axis=0), axis=0).astype(np.uint8)
    return bg, to_gray(bg)


def maybe_blur(gray: np.ndarray, enabled: bool, ksize: int, sigma: float = 0.0):
    if not enabled:
        return gray
    k = odd_kernel(ksize)
    return cv2.GaussianBlur(gray, (k, k), float(sigma))
