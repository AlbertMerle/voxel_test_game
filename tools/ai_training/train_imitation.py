"""Pure-NumPy behavior-cloning trainer for the ~11k-parameter .pcnn animal brains.

Architecture matches Pinecone PCNN exactly:
  59 -> 64r (HardTanh) -> 44 (ReLU) -> 10 (HardTanh)
  = (59 + 64)*64 + 64 + 64*44 + 44 + 44*10 + 10
  = 11,246 trainable parameters (~11k params, ~11.5 KB Q8).
"""
import argparse
import math
import os
import sys
import time

import numpy as np

sys.path.insert(0, os.environ.get("PINECONE_EDITOR_DIR", "/home/albert/Work/pinecone-engine/editor"))
import pinecone_ai as pa  # noqa: E402

sys.path.insert(0, os.path.dirname(__file__))
from animal_teachers import teacher_pig, teacher_chicken, teacher_sheep  # noqa: E402

IN_DIM = 59
HID_R = 64
HID_2 = 44
OUT_DIM = 10


def clamp(v, lo, hi):
    return max(lo, min(hi, v))


def rand_dir_vec(rng, dist, scale, clip_components=True):
    ang = rng.uniform(0.0, 2.0 * math.pi)
    dx = math.sin(ang) * dist
    dz = math.cos(ang) * dist
    if clip_components:
        return clamp(dx / scale, -1.0, 1.0), clamp(dz / scale, -1.0, 1.0), clamp(dist / scale, 0.0, 1.0)
    return dx / scale, dz / scale, dist / scale


def _fill_move_head_obs(o, rng):
    """Repurposed obs[44..47]: move_urge, look_cue, goal_dx, goal_dz."""
    moving = rng.random() < 0.35
    o[44] = 1.0 if moving else 0.0
    o[45] = float(rng.uniform(-1.0, 1.0))
    if moving:
        ang = rng.uniform(0.0, 2.0 * math.pi)
        o[46] = math.sin(ang)
        o[47] = math.cos(ang)
    else:
        o[46] = 0.0
        o[47] = 0.0


def _sample_hunger(rng):
    # Extra density around 0..0.40 so the 0.35 food-seeking threshold is sharp.
    if rng.random() < 0.42:
        return float(rng.uniform(0.0, 0.40))
    return float(rng.uniform(0.35, 1.0))


def _sample_player_dist(rng):
    r = rng.random()
    if r < 0.25:
        return float(rng.uniform(1.5, 5.0))
    if r < 0.55:
        return float(rng.uniform(5.0, 9.5))
    return float(rng.uniform(9.5, 42.0))


def synth_pig(n, rng):
    obs = np.zeros((n, IN_DIM), dtype=np.float32)
    for i in range(n):
        o = obs[i]
        o[0] = 1.0
        o[1] = _sample_hunger(rng)
        tod = rng.uniform(0.0, 24.0)
        th = math.radians(tod * 15.0)
        ts, tc = math.sin(th), math.cos(th)
        o[2] = clamp(tc * 0.5 + 0.5, 0.0, 1.0)
        o[3] = 1.0 if (tod >= 19.0 or tod < 5.0) else 0.0
        o[4], o[5] = ts, tc
        depth = rng.choice([0, 1, 2], p=[0.74, 0.16, 0.10])
        o[6] = 1.0 if depth == 0 else 0.0
        o[7] = 1.0 if depth > 0 else 0.0
        o[8] = 1.0 if depth == 1 else 0.0
        o[9] = 1.0
        o[10] = float(rng.uniform(0.0, 1.0))
        o[11] = 1.0 if depth == 2 else 0.0
        near = 0.0
        for k in range(4):
            if rng.random() < 0.78:
                if k == 0 and rng.random() < 0.18:
                    d = rng.uniform(0.8, 1.6)
                    near = 1.0 if float(o[1]) <= 0.35 else 0.0
                else:
                    d = rng.uniform(1.5, 32.0)
                dx, dz, dn = rand_dir_vec(rng, d, 24.0)
                o[12 + 3 * k], o[13 + 3 * k], o[14 + 3 * k] = dx, dz, dn
            else:
                o[12 + 3 * k], o[13 + 3 * k], o[14 + 3 * k] = 0.0, 0.0, 1.0
        if depth == 1:
            o[24], o[25], o[26] = 0.0, 0.0, 0.0
        elif rng.random() < 0.55:
            o[24], o[25], o[26] = rand_dir_vec(rng, rng.uniform(1.5, 24.0), 24.0)
        else:
            o[24], o[25], o[26] = 0.0, 0.0, 1.0
        if rng.random() < 0.72:
            o[27], o[28], o[29] = rand_dir_vec(rng, rng.uniform(1.0, 24.0), 24.0)
        else:
            o[27], o[28], o[29] = 0.0, 0.0, 1.0 / 24.0
        has_pig = rng.random() < 0.78
        nd = 1.0
        if has_pig:
            nd = rng.uniform(0.5, 1.8) if rng.random() < 0.22 else rng.uniform(1.6, 16.0)
            o[30], o[31], o[32] = rand_dir_vec(rng, nd, 16.0)
            close_n = int(rng.integers(1, 4)) if nd <= 4.0 else 0
            mid_n = close_n + (int(rng.integers(0, 4 - close_n)) if nd <= 10.0 and close_n < 3 else 0)
            o[33], o[34] = close_n / 3.0, mid_n / 3.0
        else:
            o[30], o[31], o[32] = 0.0, 0.0, 1.0 / 16.0
        pd = _sample_player_dist(rng)
        o[35], o[36], o[37] = rand_dir_vec(rng, pd, 24.0)
        pspeed = float(rng.uniform(0.0, 8.0))
        o[38] = pspeed / 8.0
        o[39] = 1.0 if (pd < 7.0 and pspeed > 4.5) else 0.0
        o[40] = 1.0 if rng.random() < 0.08 else 0.0
        o[41] = 1.0 if rng.random() < 0.15 else 0.0
        o[42] = 1.0 if (o[3] > 0.5 and has_pig and nd < 5.0) else 0.0
        o[43] = near
        _fill_move_head_obs(o, rng)
        wt = float(rng.uniform(0.0, 4.5)) if (depth > 0 and rng.random() < 0.4) else 0.0
        if depth > 0 and rng.random() < 0.85:
            o[56], o[57], o[58] = rand_dir_vec(rng, rng.uniform(0.8, 16.0), 24.0)
        o[48] = clamp(wt / 8.0, 0.0, 1.0)
        o[49] = clamp((wt - 1.2) / 3.0, 0.0, 1.0)
        if rng.random() < 0.14:
            o[50] = float(rng.uniform(0.25, 1.0))
            o[51] = 1.0
            o[35], o[36], o[37] = rand_dir_vec(rng, rng.uniform(1.5, 16.0), 24.0)
            pd = float(o[37]) * 24.0
        o[52] = clamp((5.5 - pd) / 5.5, 0.0, 1.0)
        if has_pig:
            o[53] = clamp((2.0 - nd) / 2.0, 0.0, 1.0)
            o[54] = (1.0 / 3.0) if nd <= 1.5 else 0.0
        o[55] = max(float(o[2]), float(o[3])) if depth > 0 else 0.0
    acts = np.stack([teacher_pig(obs[i]) for i in range(n)]).astype(np.float32)
    return obs, acts


def synth_sheep(n, rng):
    obs = np.zeros((n, IN_DIM), dtype=np.float32)
    for i in range(n):
        o = obs[i]
        o[0] = 1.0
        o[1] = _sample_hunger(rng)
        tod = rng.uniform(0.0, 24.0)
        th = math.radians(tod * 15.0)
        ts, tc = math.sin(th), math.cos(th)
        o[2] = clamp(tc * 0.5 + 0.5, 0.0, 1.0)
        o[3] = 1.0 if (tod >= 19.0 or tod < 5.0) else 0.0
        o[4], o[5] = ts, tc
        depth = rng.choice([0, 1, 2], p=[0.78, 0.12, 0.10])
        o[6] = 1.0 if depth == 0 else 0.0
        o[7] = 1.0 if depth > 0 else 0.0
        o[8] = 1.0 if depth == 1 else 0.0
        o[9] = 1.0
        o[10] = float(rng.uniform(0.0, 1.0))
        o[11] = 1.0 if depth == 2 else 0.0
        near = 0.0
        for k in range(4):
            if rng.random() < 0.78:
                if k == 0 and rng.random() < 0.18:
                    d = rng.uniform(0.8, 1.6)
                    near = 1.0 if float(o[1]) <= 0.35 else 0.0
                else:
                    d = rng.uniform(1.5, 32.0)
                dx, dz, dn = rand_dir_vec(rng, d, 24.0)
                o[12 + 3 * k], o[13 + 3 * k], o[14 + 3 * k] = dx, dz, dn
            else:
                o[12 + 3 * k], o[13 + 3 * k], o[14 + 3 * k] = 0.0, 0.0, 1.0
        if depth == 1:
            o[24], o[25], o[26] = 0.0, 0.0, 0.0
        elif rng.random() < 0.55:
            o[24], o[25], o[26] = rand_dir_vec(rng, rng.uniform(1.5, 24.0), 24.0)
        else:
            o[24], o[25], o[26] = 0.0, 0.0, 1.0
        if rng.random() < 0.72:
            o[27], o[28], o[29] = rand_dir_vec(rng, rng.uniform(1.0, 24.0), 24.0)
        else:
            o[27], o[28], o[29] = 0.0, 0.0, 1.0 / 24.0
        has_sheep = rng.random() < 0.78
        nd = 1.0
        if has_sheep:
            nd = rng.uniform(0.5, 1.8) if rng.random() < 0.22 else rng.uniform(1.6, 16.0)
            o[30], o[31], o[32] = rand_dir_vec(rng, nd, 16.0)
            close_n = int(rng.integers(1, 4)) if nd <= 4.0 else 0
            mid_n = close_n + (int(rng.integers(0, 4 - close_n)) if nd <= 10.0 and close_n < 3 else 0)
            o[33], o[34] = close_n / 3.0, mid_n / 3.0
        else:
            o[30], o[31], o[32] = 0.0, 0.0, 1.0 / 16.0
        pd = _sample_player_dist(rng)
        o[35], o[36], o[37] = rand_dir_vec(rng, pd, 24.0)
        pspeed = float(rng.uniform(0.0, 8.0))
        o[38] = pspeed / 8.0
        o[39] = 1.0 if (pd < 7.0 and pspeed > 4.5) else 0.0
        o[40] = 0.0
        o[41] = 1.0 if rng.random() < 0.15 else 0.0
        o[42] = 1.0 if (o[3] > 0.5 and has_sheep and nd < 5.0) else 0.0
        o[43] = near
        _fill_move_head_obs(o, rng)
        wt = float(rng.uniform(0.0, 4.0)) if (depth > 0 and rng.random() < 0.4) else 0.0
        if depth > 0 and rng.random() < 0.85:
            o[56], o[57], o[58] = rand_dir_vec(rng, rng.uniform(0.8, 16.0), 24.0)
        o[48] = clamp(wt / 8.0, 0.0, 1.0)
        o[49] = clamp((wt - 1.2) / 3.0, 0.0, 1.0)
        if rng.random() < 0.14:
            o[50] = float(rng.uniform(0.25, 1.0))
            o[51] = 1.0
            o[35], o[36], o[37] = rand_dir_vec(rng, rng.uniform(1.5, 16.0), 24.0)
            pd = float(o[37]) * 24.0
        o[52] = clamp((5.5 - pd) / 5.5, 0.0, 1.0)
        if has_sheep:
            o[53] = clamp((2.0 - nd) / 2.0, 0.0, 1.0)
            o[54] = (1.0 / 3.0) if nd <= 1.5 else 0.0
        o[55] = max(float(o[2]), float(o[3])) if depth > 0 else 0.0
    acts = np.stack([teacher_sheep(obs[i]) for i in range(n)]).astype(np.float32)
    return obs, acts


def synth_chicken(n, rng):
    obs = np.zeros((n, IN_DIM), dtype=np.float32)
    for i in range(n):
        o = obs[i]
        o[0] = 1.0
        o[1] = _sample_hunger(rng)
        o[2] = float(rng.uniform(0.0, 1.0))
        tod = rng.uniform(0.0, 24.0)
        th = math.radians(tod * 15.0)
        ts, tc = math.sin(th), math.cos(th)
        o[3] = 1.0 if (tod >= 19.0 or tod < 5.0) else 0.0
        o[4], o[5] = ts, tc
        depth = rng.choice([0, 1, 2], p=[0.78, 0.12, 0.10])
        o[6] = 1.0 if depth == 0 else 0.0
        o[7] = 1.0 if depth > 0 else 0.0
        o[8] = 1.0 if depth == 1 else 0.0
        o[9] = 1.0
        o[10] = float(rng.uniform(0.0, 1.0))
        o[11] = 1.0 if depth == 2 else 0.0
        mates = []
        count = int(rng.choice([0, 1, 2, 3], p=[0.1, 0.2, 0.3, 0.4]))
        for _ in range(count):
            d = rng.uniform(0.6, 1.4) if rng.random() < 0.22 else rng.uniform(1.4, 16.0)
            dx, dz, dn = rand_dir_vec(rng, d, 16.0)
            mates.append((d, dx, dz, dn))
        mates.sort(key=lambda x: x[0])
        for k in range(3):
            base = 12 + 3 * k if k < 2 else 33
            if k < len(mates):
                o[base], o[base + 1], o[base + 2] = mates[k][1], mates[k][2], mates[k][3]
            else:
                o[base], o[base + 1], o[base + 2] = 0.0, 0.0, 1.0
        close_n = sum(1 for m in mates if m[0] <= 4.0)
        mid_n = sum(1 for m in mates if m[0] <= 10.0)
        if rng.random() < 0.75:
            o[18], o[19], o[20] = rand_dir_vec(rng, rng.uniform(1.0, 24.0), 24.0)
        else:
            o[18], o[19], o[20] = 0.0, 0.0, 1.0 / 24.0
        o[21], o[22] = close_n / 5.0, mid_n / 5.0
        night_close = 1.0 if (o[3] > 0.5 and len(mates) > 0 and mates[0][0] < 5.0) else 0.0
        o[23] = night_close
        if depth > 0 and rng.random() < 0.85:
            o[24], o[25], o[26] = rand_dir_vec(rng, rng.uniform(0.8, 16.0), 16.0)
        o[27] = o[2]
        pd = _sample_player_dist(rng)
        o[28], o[29], o[30] = rand_dir_vec(rng, pd, 24.0)
        pspeed = float(rng.uniform(0.0, 8.0))
        o[31] = pspeed / 8.0
        o[32] = 1.0 if (pd < 7.0 and pspeed > 4.5) else 0.0
        o[36] = 1.0 if rng.random() < 0.2 else 0.0
        o[37] = 1.0 if rng.random() < 0.1 else 0.0
        o[38] = 1.0 if rng.random() < 0.15 else 0.0
        o[39] = night_close
        # Chickens ignore carrots: leave plant obs zeroed (safe default).
        _fill_move_head_obs(o, rng)
        wt = float(rng.uniform(0.0, 3.5)) if (depth > 0 and rng.random() < 0.4) else 0.0
        if depth > 0 and rng.random() < 0.85:
            o[56], o[57], o[58] = rand_dir_vec(rng, rng.uniform(0.6, 15.0), 24.0)
        o[48] = clamp(wt / 8.0, 0.0, 1.0)
        o[49] = clamp((wt - 1.2) / 3.0, 0.0, 1.0)
        if rng.random() < 0.14:
            o[50] = float(rng.uniform(0.25, 1.0))
            o[51] = 1.0
            o[28], o[29], o[30] = rand_dir_vec(rng, rng.uniform(1.5, 16.0), 24.0)
            pd = float(o[30]) * 24.0
        o[52] = clamp((5.5 - pd) / 5.5, 0.0, 1.0)
        nd_eff = float(o[14]) * 16.0 if len(mates) > 0 else 999.0
        o[53] = clamp((2.0 - nd_eff) / 2.0, 0.0, 1.0) if nd_eff < 999.0 else 0.0
        o[54] = (1.0 / 3.0) if nd_eff <= 1.5 else 0.0
        o[55] = float(o[3]) if depth > 0 else 0.0
    acts = np.stack([teacher_chicken(obs[i]) for i in range(n)]).astype(np.float32)
    return obs, acts


class NumpyPcnn:
    """59 -> 64r (hardtanh) -> 44 (relu) -> 10 (hardtanh), 11,246 params."""

    def __init__(self, seed=42):
        rng = np.random.default_rng(seed)
        self.W1 = rng.normal(0.0, math.sqrt(2.0 / (IN_DIM + HID_R)), (HID_R, IN_DIM + HID_R)).astype(np.float32)
        self.W1[:, IN_DIM:] *= 0.05  # gentle initial recurrent feedback
        self.b1 = np.zeros(HID_R, dtype=np.float32)
        self.W2 = rng.normal(0.0, math.sqrt(2.0 / HID_R), (HID_2, HID_R)).astype(np.float32)
        self.b2 = np.zeros(HID_2, dtype=np.float32)
        self.W3 = rng.normal(0.0, math.sqrt(1.0 / HID_2), (OUT_DIM, HID_2)).astype(np.float32)
        self.b3 = np.zeros(OUT_DIM, dtype=np.float32)
        self.params = [self.W1, self.b1, self.W2, self.b2, self.W3, self.b3]
        self.m = [np.zeros_like(p) for p in self.params]
        self.v = [np.zeros_like(p) for p in self.params]
        self.step = 0

    def param_count(self):
        return sum(int(p.size) for p in self.params)

    def forward_stateless(self, x):
        # x: (B, IN_DIM)
        b = x.shape[0]
        zeros = np.zeros((b, HID_R), dtype=np.float32)
        x1 = np.concatenate([x, zeros], axis=1)
        z1 = x1 @ self.W1.T + self.b1
        h1 = np.clip(z1, -1.0, 1.0)
        z2 = h1 @ self.W2.T + self.b2
        h2 = np.maximum(z2, 0.0)
        z3 = h2 @ self.W3.T + self.b3
        y = np.clip(z3, -1.0, 1.0)
        return y, (x1, z1, h1, z2, h2, z3)

    def backward_stateless(self, y, target, cache):
        x1, z1, h1, z2, h2, z3 = cache
        b = float(target.shape[0])
        diff = y - target
        loss = float(np.mean(diff * diff))
        dy = (2.0 / (b * OUT_DIM)) * diff
        dz3 = dy * ((z3 > -1.0) & (z3 < 1.0))
        dW3 = dz3.T @ h2
        db3 = np.sum(dz3, axis=0)
        dh2 = dz3 @ self.W3
        dz2 = dh2 * (z2 > 0.0)
        dW2 = dz2.T @ h1
        db2 = np.sum(dz2, axis=0)
        dh1 = dz2 @ self.W2
        dz1 = dh1 * ((z1 > -1.0) & (z1 < 1.0))
        dW1 = dz1.T @ x1
        db1 = np.sum(dz1, axis=0)
        return loss, [dW1, db1, dW2, db2, dW3, db3]

    def adam_step(self, grads, lr):
        self.step += 1
        b1, b2, eps = 0.9, 0.999, 1e-8
        # Global gradient norm clip = 1.0
        gn = math.sqrt(sum(float(np.sum(g * g)) for g in grads))
        scale = 1.0 / gn if gn > 1.0 else 1.0
        bc1 = 1.0 - b1 ** self.step
        bc2 = 1.0 - b2 ** self.step
        for i, (p, g) in enumerate(zip(self.params, grads)):
            g = g * scale
            self.m[i] = b1 * self.m[i] + (1.0 - b1) * g
            self.v[i] = b2 * self.v[i] + (1.0 - b2) * (g * g)
            mh = self.m[i] / bc1
            vh = self.v[i] / bc2
            p -= lr * mh / (np.sqrt(vh) + eps)

    def train_bptt_epoch(self, seq_x, seq_y, lr, rng, chunk=12, batch_seqs=64):
        # seq_x: (N, T, IN_DIM), seq_y: (N, T, OUT_DIM)
        n, t, _ = seq_x.shape
        perm = rng.permutation(n)
        total = 0.0
        batches = 0
        for start in range(0, n, batch_seqs):
            sel = perm[start:start + batch_seqs]
            bs = len(sel)
            # Pick a random window of length `chunk` per batch
            t0 = int(rng.integers(0, max(1, t - chunk + 1)))
            xb = seq_x[sel, t0:t0 + chunk, :]
            yb = seq_y[sel, t0:t0 + chunk, :]
            h = np.zeros((bs, HID_R), dtype=np.float32)
            caches = []
            ys = []
            for k in range(xb.shape[1]):
                x1 = np.concatenate([xb[:, k, :], h], axis=1)
                z1 = x1 @ self.W1.T + self.b1
                h1 = np.clip(z1, -1.0, 1.0)
                z2 = h1 @ self.W2.T + self.b2
                h2 = np.maximum(z2, 0.0)
                z3 = h2 @ self.W3.T + self.b3
                y = np.clip(z3, -1.0, 1.0)
                caches.append((x1, z1, h1, z2, h2, z3))
                ys.append(y)
                h = h1
            grads = [np.zeros_like(p) for p in self.params]
            dh_next = np.zeros((bs, HID_R), dtype=np.float32)
            loss_sum = 0.0
            norm = float(bs * xb.shape[1] * OUT_DIM)
            for k in range(xb.shape[1] - 1, -1, -1):
                x1, z1, h1, z2, h2, z3 = caches[k]
                diff = ys[k] - yb[:, k, :]
                loss_sum += float(np.sum(diff * diff))
                dy = (2.0 / norm) * diff
                dz3 = dy * ((z3 > -1.0) & (z3 < 1.0))
                grads[4] += dz3.T @ h2
                grads[5] += np.sum(dz3, axis=0)
                dh2 = dz3 @ self.W3
                dz2 = dh2 * (z2 > 0.0)
                grads[2] += dz2.T @ h1
                grads[3] += np.sum(dz2, axis=0)
                dh1 = dz2 @ self.W2 + dh_next
                dz1 = dh1 * ((z1 > -1.0) & (z1 < 1.0))
                grads[0] += dz1.T @ x1
                grads[1] += np.sum(dz1, axis=0)
                dx1 = dz1 @ self.W1
                dh_next = dx1[:, IN_DIM:]
            self.adam_step(grads, lr)
            total += loss_sum / norm
            batches += 1
        return total / max(batches, 1)

    def export_pcnn(self, path, quant="q8"):
        layers = [
            {
                "in_dim": IN_DIM + HID_R,
                "out_dim": HID_R,
                "activation": "hardtanh",
                "kind": "recurrent",
                "weights": self.W1.astype(np.float32).tolist(),
                "biases": self.b1.astype(np.float32).tolist(),
            },
            {
                "in_dim": HID_R,
                "out_dim": HID_2,
                "activation": "relu",
                "kind": "dense",
                "weights": self.W2.astype(np.float32).tolist(),
                "biases": self.b2.astype(np.float32).tolist(),
            },
            {
                "in_dim": HID_2,
                "out_dim": OUT_DIM,
                "activation": "hardtanh",
                "kind": "dense",
                "weights": self.W3.astype(np.float32).tolist(),
                "biases": self.b3.astype(np.float32).tolist(),
            },
        ]
        pa.save_pcnn(path, layers, quant=quant)
        total = self.param_count()
        print(f"exported {path} ({quant}, {total} params, {os.path.getsize(path)} bytes)")


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("kind", choices=["pig", "chicken", "sheep"])
    ap.add_argument("--data", default="")
    ap.add_argument("--out", required=True)
    ap.add_argument("--epochs", type=int, default=55)
    ap.add_argument("--bptt-epochs", type=int, default=6)
    ap.add_argument("--batch", type=int, default=1024)
    ap.add_argument("--lr", type=float, default=6e-3)
    ap.add_argument("--quant", default="q8")
    ap.add_argument("--seed", type=int, default=42)
    ap.add_argument("--synthetic", type=int, default=60000)
    args = ap.parse_args()

    rng = np.random.default_rng(args.seed)
    xs = []
    ys = []
    seq_x = None
    seq_y = None
    if args.data and os.path.exists(args.data):
        data = np.load(args.data)
        obs_np = data["obs"].astype(np.float32)
        act_np = data["act"].astype(np.float32)
        e, t, a, _ = obs_np.shape
        print(f"{args.kind}: loaded {args.data} obs{obs_np.shape} act{act_np.shape}")
        xs.append(obs_np.reshape(-1, IN_DIM))
        ys.append(act_np.reshape(-1, OUT_DIM))
        seq_x = np.transpose(obs_np, (0, 2, 1, 3)).reshape(e * a, t, IN_DIM)
        seq_y = np.transpose(act_np, (0, 2, 1, 3)).reshape(e * a, t, OUT_DIM)

    if args.synthetic > 0:
        if args.kind == "pig":
            sx, sy = synth_pig(args.synthetic, rng)
        elif args.kind == "sheep":
            sx, sy = synth_sheep(args.synthetic, rng)
        else:
            sx, sy = synth_chicken(args.synthetic, rng)
        xs.append(sx)
        ys.append(sy)
        print(f"{args.kind}: synthetic samples added: {args.synthetic}")

    flat_x = np.concatenate(xs, axis=0)
    flat_y = np.concatenate(ys, axis=0)
    n = flat_x.shape[0]
    print(f"{args.kind}: total stateless samples = {n}")

    model = NumpyPcnn(seed=args.seed)
    expected = (IN_DIM + HID_R) * HID_R + HID_R + HID_R * HID_2 + HID_2 + HID_2 * OUT_DIM + OUT_DIM
    print(f"{args.kind}: parameter count = {model.param_count()} (expected {expected})")
    assert model.param_count() == expected

    for ep in range(args.epochs):
        t0 = time.time()
        lr = args.lr * 0.5 * (1.0 + math.cos(math.pi * ep / max(args.epochs, 1)))
        lr = max(lr, args.lr * 0.05)
        perm = rng.permutation(n)
        total = 0.0
        batches = 0
        for start in range(0, n, args.batch):
            idx = perm[start:start + args.batch]
            xb = flat_x[idx] + (0.01 * rng.standard_normal((len(idx), IN_DIM))).astype(np.float32)
            yb = flat_y[idx]
            y, cache = model.forward_stateless(xb)
            loss, grads = model.backward_stateless(y, yb, cache)
            model.adam_step(grads, lr)
            total += loss
            batches += 1
        if (ep + 1) % 10 == 0 or ep == 0 or ep + 1 == args.epochs:
            print(f"  [{args.kind}] epoch {ep + 1}/{args.epochs} loss={total / max(batches, 1):.5f} lr={lr:.5f} ({time.time() - t0:.2f}s)", flush=True)

    if args.bptt_epochs > 0:
        if seq_x is None:
            # Build short synthetic sequences with smooth idle/move blocks for recurrent stability.
            m = min(2048, n // 12)
            seq_x = flat_x[:m * 12].reshape(m, 12, IN_DIM)
            seq_y = flat_y[:m * 12].reshape(m, 12, OUT_DIM)
        for ep in range(args.bptt_epochs):
            loss = model.train_bptt_epoch(seq_x, seq_y, args.lr * 0.2, rng, chunk=12, batch_seqs=64)
            print(f"  [{args.kind}] bptt {ep + 1}/{args.bptt_epochs} loss={loss:.5f}", flush=True)

    sample = min(20000, n)
    pred, _ = model.forward_stateless(flat_x[:sample])
    mse = float(np.mean((pred - flat_y[:sample]) ** 2))
    print(f"[{args.kind}] final stateless eval MSE = {mse:.5f}")
    model.export_pcnn(args.out, args.quant)


if __name__ == "__main__":
    main()
