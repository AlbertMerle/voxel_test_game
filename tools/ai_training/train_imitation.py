"""Behavior-cloning trainer for the Pig/Chicken 500k .pcnn models.

Architecture matches Pinecone PCNN exactly:
  48 -> 512r (HardTanh) -> 408 (ReLU) -> 8 (HardTanh)
  = 499,808 trainable parameters.
"""
import argparse
import os
import sys
import time

import numpy as np
import torch
import torch.nn as nn

sys.path.insert(0, os.environ.get("PINECONE_EDITOR_DIR", "/home/albert/Work/pinecone-engine/editor"))
import pinecone_ai as pa  # noqa: E402


sys.path.insert(0, os.path.dirname(__file__))
from animal_teachers import teacher_pig, teacher_chicken, teacher_sheep  # noqa: E402


def clamp(v, lo, hi):
    return max(lo, min(hi, v))


def rand_dir_vec(rng, dist, scale, clip_components=True):
    ang = rng.uniform(0.0, 2.0 * math.pi)
    dx = math.sin(ang) * dist
    dz = math.cos(ang) * dist
    if clip_components:
        return clamp(dx / scale, -1.0, 1.0), clamp(dz / scale, -1.0, 1.0), clamp(dist / scale, 0.0, 1.0)
    return dx / scale, dz / scale, dist / scale


import math  # noqa: E402


def synth_pig(n, rng):
    obs = np.zeros((n, IN_DIM), dtype=np.float32)
    for i in range(n):
        o = obs[i]
        o[0] = 1.0
        o[1] = rng.uniform(0.0, 1.0)
        tod = rng.uniform(0.0, 24.0)
        th = math.radians(tod * 15.0)
        ts, tc = math.sin(th), math.cos(th)
        o[2] = clamp(tc * 0.5 + 0.5, 0.0, 1.0)
        o[3] = 1.0 if (tod >= 19.0 or tod < 5.0) else 0.0
        o[4], o[5] = ts, tc
        depth = rng.choice([0, 1, 2], p=[0.42, 0.42, 0.16])
        o[6] = 1.0 if depth == 0 else 0.0
        o[7] = 1.0 if depth > 0 else 0.0
        o[8] = 1.0 if depth == 1 else 0.0
        o[9] = 1.0
        o[10] = rng.uniform(0.0, 1.0)
        o[11] = 1.0 if depth == 2 else 0.0
        near = 0.0
        for k in range(4):
            if rng.random() < 0.78:
                if k == 0 and rng.random() < 0.12:
                    d = rng.uniform(0.8, 1.6)
                    near = 1.0 if float(o[1]) < 0.80 else 0.0
                else:
                    d = rng.uniform(1.5, 32.0)
                dx, dz, dn = rand_dir_vec(rng, d, 24.0)
                o[12 + 3 * k], o[13 + 3 * k], o[14 + 3 * k] = dx, dz, dn
            else:
                o[12 + 3 * k], o[13 + 3 * k], o[14 + 3 * k] = 0.0, 0.0, 1.0
        if depth == 1:
            o[24], o[25], o[26] = 0.0, 0.0, 0.0
        elif rng.random() < 0.72:
            o[24], o[25], o[26] = rand_dir_vec(rng, rng.uniform(1.5, 24.0), 24.0)
        else:
            o[24], o[25], o[26] = 0.0, 0.0, 1.0
        has_herd = rng.random() < 0.72
        if has_herd:
            o[27], o[28], o[29] = rand_dir_vec(rng, rng.uniform(1.0, 24.0), 24.0)
        else:
            o[27], o[28], o[29] = 0.0, 0.0, 1.0 / 24.0
        has_pig = rng.random() < 0.8
        nd = 1.0
        if has_pig:
            if rng.random() < 0.25:
                nd = rng.uniform(0.5, 1.8)
            else:
                nd = rng.uniform(0.5, 16.0)
            o[30], o[31], o[32] = rand_dir_vec(rng, nd, 16.0)
            close_n = int(rng.integers(1, 4)) if nd <= 4.0 else 0
            mid_n = close_n + (int(rng.integers(0, 4 - close_n)) if nd <= 10.0 and close_n < 3 else 0)
            if nd <= 10.0 and mid_n == 0:
                mid_n = 1
            o[33] = close_n / 3.0
            o[34] = mid_n / 3.0
        else:
            o[30], o[31], o[32] = 0.0, 0.0, 1.0 / 16.0
            o[33], o[34] = 0.0, 0.0
        if rng.random() < 0.30:
            pd = rng.uniform(1.5, 3.2)
        else:
            pd = rng.uniform(1.5, 42.0)
        o[35], o[36], o[37] = rand_dir_vec(rng, pd, 24.0)
        pspeed = rng.uniform(0.0, 8.0)
        o[38] = pspeed / 8.0
        o[39] = 1.0 if (pd < 6.0 and pspeed > 3.2) else 0.0
        o[40] = 1.0 if rng.random() < 0.18 else 0.0
        o[41] = 1.0 if rng.random() < 0.25 else 0.0
        o[42] = 1.0 if (o[3] > 0.5 and has_pig and nd < 5.0) else 0.0
        o[43] = near
        ph = rng.uniform(0.0, 2.0 * math.pi)
        o[44], o[45] = math.sin(ph), math.cos(ph)
        ph2 = rng.uniform(0.0, 2.0 * math.pi)
        o[46], o[47] = math.sin(ph2), math.cos(ph2)

        # New observations 48..58.
        if depth > 0:
            wt = rng.uniform(0.0, 4.5) if rng.random() < 0.35 else rng.uniform(0.0, 1.6)
            sd_ = None
            if depth == 2 and rng.random() < 0.85:
                sd_ = rand_dir_vec(rng, rng.uniform(0.8, 16.0), 24.0)
            elif depth == 1 and rng.random() < 0.75:
                sd_ = rand_dir_vec(rng, rng.uniform(0.8, 16.0), 24.0)
            if sd_ is not None:
                o[56], o[57], o[58] = sd_
        else:
            wt = 0.0
        o[48] = clamp(wt / 8.0, 0.0, 1.0)
        o[49] = clamp((wt - 1.2) / 3.0, 0.0, 1.0)
        pan = rng.random() < 0.13
        if pan:
            o[50] = rng.uniform(0.25, 1.0)
            o[51] = 1.0
            o[35], o[36], o[37] = rand_dir_vec(rng, rng.uniform(1.5, 16.0), 24.0)
            o[39] = 1.0 if o[37] * 24.0 < 6.0 else o[39]
        else:
            o[50], o[51] = 0.0, 0.0
        pd_eff = float(o[37]) * 24.0
        o[52] = clamp((3.2 - pd_eff) / 3.2, 0.0, 1.0)
        if has_pig:
            o[53] = clamp((2.0 - nd) / 2.0, 0.0, 1.0)
            o[54] = (1.0 / 3.0) if nd <= 1.5 else 0.0
        else:
            o[53], o[54] = 0.0, 0.0
        if depth > 0:
            o[55] = max(float(o[2]), float(o[3]))
        else:
            o[55] = 0.0
    acts = np.stack([teacher_pig(obs[i]) for i in range(n)]).astype(np.float32)
    return obs, acts


def synth_chicken(n, rng):
    obs = np.zeros((n, IN_DIM), dtype=np.float32)
    for i in range(n):
        o = obs[i]
        o[0] = 1.0
        o[1] = rng.uniform(0.0, 1.0)
        o[2] = rng.uniform(0.0, 1.0)
        tod = rng.uniform(0.0, 24.0)
        th = math.radians(tod * 15.0)
        ts, tc = math.sin(th), math.cos(th)
        o[3] = 1.0 if (tod >= 19.0 or tod < 5.0) else 0.0
        o[4], o[5] = ts, tc
        depth = rng.choice([0, 1, 2], p=[0.66, 0.18, 0.16])
        o[6] = 1.0 if depth == 0 else 0.0
        o[7] = 1.0 if depth > 0 else 0.0
        o[8] = 1.0 if depth == 1 else 0.0
        o[9] = 1.0
        o[10] = rng.uniform(0.0, 1.0)
        o[11] = 1.0 if depth == 2 else 0.0
        # up to three flock mates sorted near-to-far
        mates = []
        count = rng.choice([0, 1, 2, 3], p=[0.1, 0.2, 0.3, 0.4])
        for _ in range(count):
            if rng.random() < 0.25:
                d = rng.uniform(0.6, 1.9)
            else:
                d = rng.uniform(0.6, 16.0)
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
        has_center = rng.random() < 0.75
        if has_center:
            o[18], o[19], o[20] = rand_dir_vec(rng, rng.uniform(1.0, 24.0), 24.0)
        else:
            o[18], o[19], o[20] = 0.0, 0.0, 1.0 / 24.0
        o[21], o[22] = close_n / 5.0, mid_n / 5.0
        night_close = 1.0 if (o[3] > 0.5 and len(mates) > 0 and mates[0][0] < 5.0) else 0.0
        o[23] = night_close
        if depth > 0 and rng.random() < 0.85:
            o[24], o[25], o[26] = rand_dir_vec(rng, rng.uniform(0.8, 16.0), 16.0)
        else:
            o[24], o[25], o[26] = 0.0, 0.0, 0.0
        o[27] = o[2]
        if rng.random() < 0.30:
            pd = rng.uniform(1.5, 3.2)
        else:
            pd = rng.uniform(1.5, 42.0)
        o[28], o[29], o[30] = rand_dir_vec(rng, pd, 24.0)
        pspeed = rng.uniform(0.0, 8.0)
        o[31] = pspeed / 8.0
        o[32] = 1.0 if (pd < 6.0 and pspeed > 3.2) else 0.0
        o[36] = 1.0 if rng.random() < 0.35 else 0.0
        o[37] = 1.0 if rng.random() < 0.2 else 0.0
        o[38] = 1.0 if rng.random() < 0.25 else 0.0
        o[39] = night_close
        near_plant = 0.0
        if rng.random() < 0.72:
            if rng.random() < 0.14:
                pl_d = rng.uniform(0.8, 1.6)
                near_plant = 1.0 if float(o[1]) < 0.80 else 0.0
            else:
                pl_d = rng.uniform(1.5, 32.0)
            o[40], o[41], o[42] = rand_dir_vec(rng, pl_d, 24.0)
        else:
            o[40], o[41], o[42] = 0.0, 0.0, 1.0
        o[43] = near_plant
        ph = rng.uniform(0.0, 2.0 * math.pi)
        o[44], o[45] = math.sin(ph), math.cos(ph)
        ph2 = rng.uniform(0.0, 2.0 * math.pi)
        o[46], o[47] = math.sin(ph2), math.cos(ph2)

        # New observations 48..58.
        if depth > 0:
            wt = rng.uniform(0.0, 3.5) if rng.random() < 0.35 else rng.uniform(0.0, 1.5)
            if rng.random() < 0.85:
                o[56], o[57], o[58] = rand_dir_vec(rng, rng.uniform(0.6, 15.0), 24.0)
        else:
            wt = 0.0
        o[48] = clamp(wt / 8.0, 0.0, 1.0)
        o[49] = clamp((wt - 1.2) / 3.0, 0.0, 1.0)
        pan = rng.random() < 0.13
        if pan:
            o[50] = rng.uniform(0.25, 1.0)
            o[51] = 1.0
            o[28], o[29], o[30] = rand_dir_vec(rng, rng.uniform(1.5, 16.0), 24.0)
            o[32] = 1.0 if o[30] * 24.0 < 6.0 else o[32]
        else:
            o[50], o[51] = 0.0, 0.0
        pd_eff = float(o[30]) * 24.0
        o[52] = clamp((3.2 - pd_eff) / 3.2, 0.0, 1.0)
        nd_eff = 999.0
        if len(mates) > 0:
            nd_eff = float(o[14]) * 16.0
        o[53] = clamp((2.0 - nd_eff) / 2.0, 0.0, 1.0) if nd_eff < 999.0 else 0.0
        o[54] = (1.0 / 3.0) if nd_eff <= 1.5 else 0.0
        o[55] = float(o[3]) if depth > 0 else 0.0
    acts = np.stack([teacher_chicken(obs[i]) for i in range(n)]).astype(np.float32)
    return obs, acts


def synth_sheep(n, rng):
    obs = np.zeros((n, IN_DIM), dtype=np.float32)
    for i in range(n):
        o = obs[i]
        o[0] = 1.0
        o[1] = rng.uniform(0.0, 1.0)
        tod = rng.uniform(0.0, 24.0)
        th = math.radians(tod * 15.0)
        ts, tc = math.sin(th), math.cos(th)
        o[2] = clamp(tc * 0.5 + 0.5, 0.0, 1.0)
        o[3] = 1.0 if (tod >= 19.0 or tod < 5.0) else 0.0
        o[4], o[5] = ts, tc
        depth = rng.choice([0, 1, 2], p=[0.78, 0.14, 0.08])
        o[6] = 1.0 if depth == 0 else 0.0
        o[7] = 1.0 if depth > 0 else 0.0
        o[8] = 1.0 if depth == 1 else 0.0
        o[9] = 1.0
        o[10] = rng.uniform(0.0, 1.0)
        o[11] = 1.0 if depth == 2 else 0.0
        near = 0.0
        for k in range(4):
            if rng.random() < 0.78:
                if k == 0 and rng.random() < 0.13:
                    d = rng.uniform(0.8, 1.6)
                    near = 1.0 if float(o[1]) < 0.80 else 0.0
                else:
                    d = rng.uniform(1.5, 32.0)
                dx, dz, dn = rand_dir_vec(rng, d, 24.0)
                o[12 + 3 * k], o[13 + 3 * k], o[14 + 3 * k] = dx, dz, dn
            else:
                o[12 + 3 * k], o[13 + 3 * k], o[14 + 3 * k] = 0.0, 0.0, 1.0
        if depth == 1:
            o[24], o[25], o[26] = 0.0, 0.0, 0.0
        elif rng.random() < 0.72:
            o[24], o[25], o[26] = rand_dir_vec(rng, rng.uniform(1.5, 24.0), 24.0)
        else:
            o[24], o[25], o[26] = 0.0, 0.0, 1.0
        has_herd = rng.random() < 0.72
        if has_herd:
            o[27], o[28], o[29] = rand_dir_vec(rng, rng.uniform(1.0, 24.0), 24.0)
        else:
            o[27], o[28], o[29] = 0.0, 0.0, 1.0 / 24.0
        has_sheep = rng.random() < 0.8
        nd = 1.0
        if has_sheep:
            if rng.random() < 0.25:
                nd = rng.uniform(0.5, 1.8)
            else:
                nd = rng.uniform(0.5, 16.0)
            o[30], o[31], o[32] = rand_dir_vec(rng, nd, 16.0)
            close_n = int(rng.integers(1, 4)) if nd <= 4.0 else 0
            mid_n = close_n + (int(rng.integers(0, 4 - close_n)) if nd <= 10.0 and close_n < 3 else 0)
            if nd <= 10.0 and mid_n == 0:
                mid_n = 1
            o[33] = close_n / 3.0
            o[34] = mid_n / 3.0
        else:
            o[30], o[31], o[32] = 0.0, 0.0, 1.0 / 16.0
            o[33], o[34] = 0.0, 0.0
        if rng.random() < 0.30:
            pd = rng.uniform(1.5, 3.2)
        else:
            pd = rng.uniform(1.5, 42.0)
        o[35], o[36], o[37] = rand_dir_vec(rng, pd, 24.0)
        pspeed = rng.uniform(0.0, 8.0)
        o[38] = pspeed / 8.0
        o[39] = 1.0 if (pd < 6.0 and pspeed > 3.2) else 0.0
        o[40] = 0.0
        o[41] = 1.0 if rng.random() < 0.25 else 0.0
        o[42] = 1.0 if (o[3] > 0.5 and has_sheep and nd < 5.0) else 0.0
        o[43] = near
        ph = rng.uniform(0.0, 2.0 * math.pi)
        o[44], o[45] = math.sin(ph), math.cos(ph)
        ph2 = rng.uniform(0.0, 2.0 * math.pi)
        o[46], o[47] = math.sin(ph2), math.cos(ph2)
        if depth > 0:
            wt = rng.uniform(0.0, 4.0) if rng.random() < 0.35 else rng.uniform(0.0, 1.5)
            sd_ = None
            if rng.random() < 0.85:
                sd_ = rand_dir_vec(rng, rng.uniform(0.8, 16.0), 24.0)
            if sd_ is not None:
                o[56], o[57], o[58] = sd_
        else:
            wt = 0.0
        o[48] = clamp(wt / 8.0, 0.0, 1.0)
        o[49] = clamp((wt - 1.2) / 3.0, 0.0, 1.0)
        pan = rng.random() < 0.13
        if pan:
            o[50] = rng.uniform(0.25, 1.0)
            o[51] = 1.0
            o[35], o[36], o[37] = rand_dir_vec(rng, rng.uniform(1.5, 16.0), 24.0)
            o[39] = 1.0 if o[37] * 24.0 < 6.0 else o[39]
        else:
            o[50], o[51] = 0.0, 0.0
        pd_eff = float(o[37]) * 24.0
        o[52] = clamp((3.2 - pd_eff) / 3.2, 0.0, 1.0)
        if has_sheep:
            o[53] = clamp((2.0 - nd) / 2.0, 0.0, 1.0)
            o[54] = (1.0 / 3.0) if nd <= 1.5 else 0.0
        else:
            o[53], o[54] = 0.0, 0.0
        if depth > 0:
            o[55] = max(float(o[2]), float(o[3]))
        else:
            o[55] = 0.0
    acts = np.stack([teacher_sheep(obs[i]) for i in range(n)]).astype(np.float32)
    return obs, acts

IN_DIM = 59
HID_R = 512
HID_2 = 408
OUT_DIM = 8


class PcnnLikeModel(nn.Module):
    def __init__(self):
        super().__init__()
        # Recurrent layer gets concatenated [obs(59), prev_hidden(512)].
        self.rec = nn.Linear(IN_DIM + HID_R, HID_R)
        self.fc2 = nn.Linear(HID_R, HID_2)
        self.fc3 = nn.Linear(HID_2, OUT_DIM)
        # Start recurrent feedback small; it is trained later with truncated BPTT.
        with torch.no_grad():
            self.rec.weight[:, IN_DIM:] *= 0.05

    @staticmethod
    def act_rec(x):
        return torch.clamp(x, -1.0, 1.0)

    @staticmethod
    def act_relu(x):
        return torch.relu(x)

    @staticmethod
    def act_out(x):
        return torch.clamp(x, -1.0, 1.0)

    def forward_stateless(self, x):
        zeros = torch.zeros(x.shape[0], HID_R, dtype=x.dtype, device=x.device)
        h = self.act_rec(self.rec(torch.cat([x, zeros], dim=1)))
        h2 = self.act_relu(self.fc2(h))
        return self.act_out(self.fc3(h2))

    def forward_seq(self, x):
        # x: (B, T, IN_DIM)
        b, t, _ = x.shape
        h = torch.zeros(b, HID_R, dtype=x.dtype, device=x.device)
        outs = []
        for i in range(t):
            h = self.act_rec(self.rec(torch.cat([x[:, i, :], h], dim=1)))
            h2 = self.act_relu(self.fc2(h))
            outs.append(self.act_out(self.fc3(h2)))
        return torch.stack(outs, dim=1)


def export_pcnn(model, path, quant="q8"):
    state = model.state_dict()
    layers = [
        {
            "in_dim": IN_DIM + HID_R,
            "out_dim": HID_R,
            "activation": "hardtanh",
            "kind": "recurrent",
            "weights": state["rec.weight"].detach().cpu().numpy().astype(np.float32).tolist(),
            "biases": state["rec.bias"].detach().cpu().numpy().astype(np.float32).tolist(),
        },
        {
            "in_dim": HID_R,
            "out_dim": HID_2,
            "activation": "relu",
            "kind": "dense",
            "weights": state["fc2.weight"].detach().cpu().numpy().astype(np.float32).tolist(),
            "biases": state["fc2.bias"].detach().cpu().numpy().astype(np.float32).tolist(),
        },
        {
            "in_dim": HID_2,
            "out_dim": OUT_DIM,
            "activation": "hardtanh",
            "kind": "dense",
            "weights": state["fc3.weight"].detach().cpu().numpy().astype(np.float32).tolist(),
            "biases": state["fc3.bias"].detach().cpu().numpy().astype(np.float32).tolist(),
        },
    ]
    pa.save_pcnn(path, layers, quant=quant)
    total = sum(l["in_dim"] * l["out_dim"] + l["out_dim"] for l in layers)
    print(f"exported {path} ({quant}, {total} params, {os.path.getsize(path)} bytes)")


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("kind", choices=["pig", "chicken", "sheep"])
    ap.add_argument("--data", required=True)
    ap.add_argument("--out", required=True)
    ap.add_argument("--epochs", type=int, default=10)
    ap.add_argument("--bptt-epochs", type=int, default=2)
    ap.add_argument("--batch", type=int, default=2048)
    ap.add_argument("--lr", type=float, default=2e-3)
    ap.add_argument("--quant", default="q8")
    ap.add_argument("--seed", type=int, default=42)
    ap.add_argument("--synthetic", type=int, default=0)
    ap.add_argument("--init", default="")
    args = ap.parse_args()

    torch.manual_seed(args.seed)
    np.random.seed(args.seed)
    torch.set_num_threads(int(os.environ.get("TORCH_THREADS", "8")))

    data = np.load(args.data)
    obs_np = data["obs"].astype(np.float32)
    act_np = data["act"].astype(np.float32)
    e, t, a, _ = obs_np.shape
    print(f"{args.kind}: obs{obs_np.shape} act{act_np.shape}")

    flat_x_np = obs_np.reshape(-1, IN_DIM)
    flat_y_np = act_np.reshape(-1, OUT_DIM)
    if args.synthetic > 0:
        rng = np.random.default_rng(args.seed)
        if args.kind == "pig":
            sx, sy = synth_pig(args.synthetic, rng)
        elif args.kind == "sheep":
            sx, sy = synth_sheep(args.synthetic, rng)
        else:
            sx, sy = synth_chicken(args.synthetic, rng)
        flat_x_np = np.concatenate([flat_x_np, sx], axis=0)
        flat_y_np = np.concatenate([flat_y_np, sy], axis=0)
        print(f"synthetic samples added: {args.synthetic}")
    flat_x = torch.from_numpy(flat_x_np)
    flat_y = torch.from_numpy(flat_y_np)
    n = flat_x.shape[0]
    print(f"stateless samples: {n}")

    model = PcnnLikeModel()
    params = sum(p.numel() for p in model.parameters())
    print(f"parameter count: {params}")
    expected = (IN_DIM + HID_R) * HID_R + HID_R + HID_R * HID_2 + HID_2 + HID_2 * OUT_DIM + OUT_DIM
    print(f"expected parameter count: {expected}")
    assert params == expected, params
    if args.init:
        ck = pa.load_pcnn(args.init)
        ck_layers = ck["layers"]
        with torch.no_grad():
            model.rec.weight.copy_(torch.tensor(ck_layers[0]["weights"], dtype=torch.float32).reshape(HID_R, IN_DIM + HID_R))
            model.rec.bias.copy_(torch.tensor(ck_layers[0]["biases"], dtype=torch.float32))
            model.fc2.weight.copy_(torch.tensor(ck_layers[1]["weights"], dtype=torch.float32).reshape(HID_2, HID_R))
            model.fc2.bias.copy_(torch.tensor(ck_layers[1]["biases"], dtype=torch.float32))
            model.fc3.weight.copy_(torch.tensor(ck_layers[2]["weights"], dtype=torch.float32).reshape(OUT_DIM, HID_2))
            model.fc3.bias.copy_(torch.tensor(ck_layers[2]["biases"], dtype=torch.float32))
        print(f"initialized weights from {args.init}")

    opt = torch.optim.Adam(model.parameters(), lr=args.lr)
    sched = torch.optim.lr_scheduler.CosineAnnealingLR(opt, T_max=args.epochs)
    loss_fn = nn.MSELoss()

    # Stateless behaviour cloning first (teacher is a Markov policy).
    model.train()
    for ep in range(args.epochs):
        perm = torch.randperm(n)
        total = 0.0
        batches = 0
        t0 = time.time()
        for start in range(0, n, args.batch):
            idx = perm[start:start + args.batch]
            xb = flat_x[idx]
            yb = flat_y[idx]
            # Tiny input noise helps the recurrent layer tolerate hidden feedback later.
            xb = xb + 0.01 * torch.randn_like(xb)
            pred = model.forward_stateless(xb)
            loss = loss_fn(pred, yb)
            opt.zero_grad()
            loss.backward()
            torch.nn.utils.clip_grad_norm_(model.parameters(), 1.0)
            opt.step()
            total += loss.item()
            batches += 1
        sched.step()
        print(f"  stateless epoch {ep + 1}/{args.epochs} loss={total / max(batches, 1):.5f} ({time.time() - t0:.1f}s)", flush=True)

    # Short BPTT fine-tune so the per-individual recurrent hidden state is meaningful.
    if args.bptt_epochs > 0:
        seq_x = torch.from_numpy(obs_np.reshape(e, t, a, IN_DIM))
        seq_y = torch.from_numpy(act_np.reshape(e, t, a, OUT_DIM))
        chunk = 16
        opt2 = torch.optim.Adam(model.parameters(), lr=args.lr * 0.4)
        for ep in range(args.bptt_epochs):
            total = 0.0
            batches = 0
            t0 = time.time()
            # Split each episode into agent sequences; sample random 16-step windows.
            seqs = seq_x.permute(0, 2, 1, 3).reshape(e * a, t, IN_DIM)
            tgts = seq_y.permute(0, 2, 1, 3).reshape(e * a, t, OUT_DIM)
            windows = []
            for si in range(seqs.shape[0]):
                for st in range(0, t - chunk + 1, chunk):
                    windows.append((si, st))
            pick = np.random.permutation(len(windows))
            for wi in range(0, len(pick), 32):
                sel = pick[wi:wi + 32]
                xb = torch.stack([seqs[windows[j][0], windows[j][1]:windows[j][1] + chunk] for j in sel])
                yb = torch.stack([tgts[windows[j][0], windows[j][1]:windows[j][1] + chunk] for j in sel])
                pred = model.forward_seq(xb)
                loss = loss_fn(pred, yb)
                opt2.zero_grad()
                loss.backward()
                torch.nn.utils.clip_grad_norm_(model.parameters(), 1.0)
                opt2.step()
                total += loss.item()
                batches += 1
                if batches % 50 == 0:
                    print(f"    bptt batch {batches} loss={total / batches:.5f} ({time.time() - t0:.1f}s)", flush=True)
            print(f"  bptt epoch {ep + 1}/{args.bptt_epochs} loss={total / max(batches, 1):.5f} ({time.time() - t0:.1f}s)", flush=True)

    model.eval()
    # Check accuracy on the dataset (teacher agreement per channel threshold).
    with torch.no_grad():
        pred = model.forward_stateless(flat_x[:20000])
        mse = loss_fn(pred, flat_y[:20000]).item()
        print(f"final stateless eval MSE (20k sample) = {mse:.5f}")
    export_pcnn(model, args.out, args.quant)


if __name__ == "__main__":
    main()
