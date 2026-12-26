"""Collect teacher demonstrations from the Pinecone headless ai-serve lockstep env."""
import argparse
import os
import subprocess
import sys
import time

import numpy as np

sys.path.insert(0, os.path.dirname(__file__))
from animal_teachers import teacher_pig, teacher_chicken, teacher_sheep  # noqa: E402

sys.path.insert(0, "/home/albert/Work/pinecone-engine/editor")
import pinecone_ai as pa  # noqa: E402


def collect(kind, script, episodes, steps, out_path):
    if kind == "pig":
        teacher = teacher_pig
    elif kind == "sheep":
        teacher = teacher_sheep
    else:
        teacher = teacher_chicken
    proc = subprocess.Popen(
        ["pinecone-script", "ai-serve", script, "--bind", "127.0.0.1:0", "--lockstep"],
        stdout=subprocess.PIPE,
        stderr=subprocess.PIPE,
        text=True,
    )
    try:
        ready = proc.stdout.readline().strip()
        if not ready.startswith(pa.READY_PREFIX):
            time.sleep(0.2)
            err = proc.stderr.read()
            raise RuntimeError(f"ai-serve failed: {ready}\n{err}")
        host, port = ready.split()[-1].rsplit(":", 1)
        client = pa.PineconeAiClient(host, int(port), timeout=30.0)
        client.connect()
        frame = client.recv_obs(timeout=30.0)
        data_obs = []
        data_act = []
        for ep in range(episodes):
            if ep > 0:
                client.send_reset()
                frame = client.recv_obs(timeout=30.0)
            ep_obs = []
            ep_act = []
            for t in range(steps):
                actions = []
                step_obs = []
                step_act = []
                for agent in frame["agents"]:
                    obs = np.asarray(agent["obs"], dtype=np.float32)
                    act = teacher(obs)
                    step_obs.append(obs)
                    step_act.append(act)
                    actions.append({"slot": int(agent["slot"]), "values": [float(v) for v in act]})
                ep_obs.append(step_obs)
                ep_act.append(step_act)
                client.send_step(actions=actions)
                frame = client.recv_obs(timeout=30.0)
            data_obs.append(ep_obs)
            data_act.append(ep_act)
            if (ep + 1) % 10 == 0:
                print(f"  {kind}: episode {ep + 1}/{episodes}", flush=True)
        client.close()
        np.savez_compressed(out_path, obs=np.asarray(data_obs, dtype=np.float32), act=np.asarray(data_act, dtype=np.float32))
        print(f"saved {out_path}: obs={np.asarray(data_obs).shape} act={np.asarray(data_act).shape}")
    finally:
        proc.terminate()
        try:
            proc.wait(timeout=2)
        except Exception:
            proc.kill()


if __name__ == "__main__":
    ap = argparse.ArgumentParser()
    ap.add_argument("kind", choices=["pig", "chicken", "sheep"])
    ap.add_argument("--episodes", type=int, default=80)
    ap.add_argument("--steps", type=int, default=200)
    ap.add_argument("--out", required=True)
    args = ap.parse_args()
    script = f"scripts/training/train_{args.kind}_ai.lua"
    collect(args.kind, script, args.episodes, args.steps, args.out)
