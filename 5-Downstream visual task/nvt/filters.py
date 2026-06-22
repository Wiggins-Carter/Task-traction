import numpy as np

try:
    from filterpy.kalman import UnscentedKalmanFilter as UKF
    from filterpy.kalman import MerweScaledSigmaPoints
except Exception:  # optional dependency
    UKF = None
    MerweScaledSigmaPoints = None

from .geometry import bbox_cxcywh_to_xyxy


class BBoxKalman:
    def __init__(self, dt=1.0):
        self.dt = float(dt)
        self.x = None
        self.P = None
        self.F = np.eye(8, dtype=np.float32)
        for i in range(4):
            self.F[i, i + 4] = self.dt
        self.H = np.zeros((4, 8), dtype=np.float32)
        self.H[0, 0] = self.H[1, 1] = self.H[2, 2] = self.H[3, 3] = 1
        self.I = np.eye(8, dtype=np.float32)
        self.q_pos, self.q_size = 3.0, 3.0
        self.r_pos, self.r_size = 30.0, 50.0

    def set_noise(self, q_pos, q_size, r_pos, r_size):
        self.q_pos, self.q_size = float(q_pos), float(q_size)
        self.r_pos, self.r_size = float(r_pos), float(r_size)

    def _Q(self):
        Q = np.zeros((8, 8), dtype=np.float32)
        Q[0, 0] = Q[1, 1] = Q[4, 4] = Q[5, 5] = self.q_pos
        Q[2, 2] = Q[3, 3] = Q[6, 6] = Q[7, 7] = self.q_size
        return Q

    def _R(self):
        R = np.zeros((4, 4), dtype=np.float32)
        R[0, 0] = R[1, 1] = self.r_pos
        R[2, 2] = R[3, 3] = self.r_size
        return R

    def init_from_measurement(self, z_cxcywh):
        z = z_cxcywh.astype(np.float32).reshape(4, 1)
        self.x = np.zeros((8, 1), dtype=np.float32)
        self.x[0:4] = z
        self.P = np.eye(8, dtype=np.float32) * 100.0

    def predict(self):
        if self.x is None:
            return None
        self.x = self.F @ self.x
        self.P = self.F @ self.P @ self.F.T + self._Q()
        return self.x.copy()

    def update(self, z_cxcywh):
        if self.x is None:
            self.init_from_measurement(z_cxcywh)
            return self.x.copy()
        z = z_cxcywh.astype(np.float32).reshape(4, 1)
        S = self.H @ self.P @ self.H.T + self._R()
        K = self.P @ self.H.T @ np.linalg.inv(S + 1e-9 * np.eye(4, dtype=np.float32))
        self.x = self.x + K @ (z - self.H @ self.x)
        self.P = (self.I - K @ self.H) @ self.P
        return self.x.copy()

    def get_filt_xyxy(self):
        return None if self.x is None else bbox_cxcywh_to_xyxy(self.x[0:4].reshape(-1))

    def get_pred_next_xyxy(self):
        return None if self.x is None else bbox_cxcywh_to_xyxy((self.F @ self.x)[0:4].reshape(-1))


class FlowDrivenUKF:
    def __init__(self, cfg):
        self.cfg = cfg
        self.u = np.zeros(2, dtype=np.float32)
        self.inited = False
        self.beta = 0.6
        self.ukf = None
        self.x = np.zeros(4, dtype=np.float32)
        self.P = np.eye(4, dtype=np.float32)
        self.Q = np.diag([cfg.q_pos, cfg.q_pos, cfg.q_vel, cfg.q_vel]).astype(np.float32)
        self.R = np.diag([cfg.r_meas, cfg.r_meas]).astype(np.float32)

        if UKF is not None:
            points = MerweScaledSigmaPoints(n=4, alpha=0.1, beta=2.0, kappa=0.0)
            self.ukf = UKF(dim_x=4, dim_z=2, fx=self.fx, hx=self.hx, dt=float(cfg.dt), points=points)
            self.ukf.Q = self.Q.copy()
            self.ukf.R = self.R.copy()

    def init(self, cx, cy):
        x0 = np.array([cx, cy, 0.0, 0.0], dtype=np.float32)
        p0 = np.diag([self.cfg.p0_pos, self.cfg.p0_pos, self.cfg.p0_vel, self.cfg.p0_vel]).astype(np.float32)
        if self.ukf is not None:
            self.ukf.x = x0
            self.ukf.P = p0
        else:
            self.x = x0
            self.P = p0
        self.inited = True

    def set_control(self, du, dv):
        self.u[:] = [float(du), float(dv)]

    def fx(self, x, dt):
        cx, cy, vx, vy = map(float, x)
        du, dv = map(float, self.u)
        g, dt, beta = float(self.cfg.flow_gain), float(dt), float(self.beta)
        cx2 = cx + vx * dt + g * du
        cy2 = cy + vy * dt + g * dv
        vfx = g * du / max(1e-6, dt)
        vfy = g * dv / max(1e-6, dt)
        return np.array([cx2, cy2, vx + beta * (vfx - vx), vy + beta * (vfy - vy)], dtype=np.float32)

    def hx(self, x):
        return np.array([float(x[0]), float(x[1])], dtype=np.float32)

    def _state(self):
        return self.ukf.x if self.ukf is not None else self.x

    def predict(self):
        if not self.inited:
            return
        if self.ukf is not None:
            self.ukf.predict()
        else:
            self.x = self.fx(self.x, float(self.cfg.dt))
            self.P = self.P + self.Q

    def update(self, meas):
        if not self.inited or meas is None:
            return
        z = np.array([float(meas[0]), float(meas[1])], dtype=np.float32)
        if self.ukf is not None:
            self.ukf.update(z)
            return

        H = np.array([[1, 0, 0, 0], [0, 1, 0, 0]], dtype=np.float32)
        S = H @ self.P @ H.T + self.R
        K = self.P @ H.T @ np.linalg.inv(S + 1e-9 * np.eye(2, dtype=np.float32))
        self.x = self.x + K @ (z - H @ self.x)
        self.P = (np.eye(4, dtype=np.float32) - K @ H) @ self.P

    def get_pred_bbox_for_assoc(self, box_size=80.0):
        if not self.inited:
            return None
        x = self._state()
        cx, cy = float(x[0]), float(x[1])
        s = float(box_size)
        return np.array([cx - 0.5 * s, cy - 0.5 * s, cx + 0.5 * s, cy + 0.5 * s], dtype=np.float32)

    def predict_k_steps_list(self, k):
        if not self.inited:
            return np.zeros((0, 2), dtype=np.float32)
        x = self._state().copy()
        out = []
        for _ in range(int(k)):
            x = self.fx(x, float(self.cfg.dt))
            out.append([float(x[0]), float(x[1])])
        return np.asarray(out, dtype=np.float32)
