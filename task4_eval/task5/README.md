# Run the Task 5 adapters in Doha’s Task 4 environment

Doha, please run Austin’s three trained navigation adapters on the Intel machine you used for Task 4. The expert replay worked on my Mac, but I could not complete the M5 model run there. Reusing your WSL2 environment keeps the simulator, rendering setup and hardware consistent with the original evaluation.

**What we want to learn:** If we teach the agent to stop the first time it sees the target within 1.5 m, does it successfully finish more unseen routes? A route counts as successful when the agent itself chooses `Done` within 1.5 m of the target. Reaching that distance and then walking away counts only toward oracle success.

| Adapter | How Austin trained it | Role in this evaluation |
|---|---|---|
| `A_match_M5` | Original expert endpoints, sampled down to 7,852 decisions | Main control |
| `M5` | End the demonstration at the first step where the target is visible and within 1.5 m, giving 7,852 decisions | Compare with the control on each route |
| `M0` | Original expert endpoints, all 10,984 decisions | Reference for training on the full original trajectories |

The main pair matches the total number of training decisions. The number of stop examples and the route composition also differ, which matters when interpreting the results. [Training design](../../task5_experiments/retrain/README.md)

## 1. Open your existing Task 4 environment

Activate the Python environment you used for Task 4 and use the same WSL2 display. From your existing project checkout, run:

```bash
cd "$(git rev-parse --show-toplevel)"
git fetch origin
git switch handoff/task5-closed-loop
git pull --ff-only origin handoff/task5-closed-loop
ls task5_experiments/outputs/{A_match_M5,M5,M0}/adapter_model.safetensors
```

You should see three weight files. Training is complete. The runner loads each adapter on top of the same Qwen/Qwen3-VL-2B-Instruct base. Your existing Qwen and Unity caches can be reused. A first run on a fresh machine also downloads the base model (about 4.5 GB) and the simulator.

## 2. Check one route first

```bash
bash task4_eval/task5/run.sh smoke
```

The script first replays the recorded expert actions on `fp228_00000` (the floor lamp in FloorPlan228). It proceeds to M5 only if the expert succeeds and the first-frame difference is below 10/255. For reference, the Mac expert stopped after 26 steps at 0.596 m with a frame difference of 2.38/255.

M5 then drives the agent from the same starting pose using live images. **Proceed to the full run when the command finishes and `runs/task5_closed_loop/smoke/M5/episodes.jsonl` contains a completed episode.** M5 may miss the target on this route. That is a valid model outcome. If the command exits with an error, send the terminal output and the name of the stage that failed.

## 3. Evaluate all three adapters

```bash
bash task4_eval/task5/run.sh full
```

This calls the original Task 4 evaluator in order: A_match_M5, M5, M0. Each model drives all **72 held-out routes**, for **216 model episodes**. Each run uses the last four actions, a 50-step cap, seed 0 and CPU float32 inference. If interrupted, rerun the same command with the same checkout and settings. The evaluator skips completed episodes.

## 4. Send back the results

Once the full command finishes, run this from the repository root in WSL2:

```bash
(
  cd runs/task5_closed_loop/full || exit 1
  { git rev-parse HEAD; uname -sm; lscpu; python --version; python -m pip freeze; } > environment.txt
  tar -czf ../doha-task5-results.tar.gz comparison.md paired_stops.json environment.txt \
    {A_match_M5,M5,M0}/{config.json,summary.json,episodes.csv,episodes.jsonl}
)
```

Please send **`runs/task5_closed_loop/doha-task5-results.tar.gz`** back to the team. Keep the videos locally so we can request specific routes after reviewing the comparison.

| Output | What we will use it for |
|---|---|
| `comparison.md` | Compare success, oracle reach, path efficiency and repeated actions across the three models. |
| `paired_stops.json` | Identify routes where only M5 succeeded (gained) or only A_match_M5 succeeded (lost). |
| Per-model logs and configuration | Check stops, collisions and timeouts on individual routes and reproduce the settings. |

## Fresh environment only

If rebuilding on WSL2, follow the [Task 4 system and display setup](../README.md), then install the Python dependencies from the repository root:

```bash
python3.12 -m venv .venv-eval
source .venv-eval/bin/activate
python -m pip install torch==2.8.0 torchvision==0.23.0 --index-url https://download.pytorch.org/whl/cpu
python -m pip install -r task4_eval/task5/requirements.txt
```
