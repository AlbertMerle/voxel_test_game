# Animal AI LAN retraining

- LAN box: `ssh agent-sandbox` (192.168.12.66:2222, 28 cores, 31 GiB RAM); persistent `/workspace`; `~/Work/docker-job-api/lan-ssh.sh` wraps ssh/scp/rsync. Old 192.168.12.35 is retired.
- Project training scripts: `tools/ai_training/collect_teacher_data.py` collects teacher demonstrations via `pinecone-script ai-serve` lockstep; `train_imitation.py` trains the 59 -> 512r -> 408 -> 8 PCNN (505,440 params).
- On the box: create `/workspace/animal_ai_env` venv, pip install numpy and CPU torch; copy `tools/ai_training`, `editor/pinecone_ai.py` + `editor/pems.py` (set `PINECONE_EDITOR_DIR`), and data npz files. Run with `TORCH_THREADS=12` per species in parallel; 80 epochs over 180k samples took ~3 min.
- Check models with local `pinecone-script eval-ai <train_script> --model <pcnn> --episodes 5 --episode-steps 200` and copy final `.pcnn` into both `models/` and `scripts/models/`.
- Keep game-side safety guards (water exit, panic, spacing) even when policies are trained: PCNN outputs are smoothed approximations of hard teacher decisions.
