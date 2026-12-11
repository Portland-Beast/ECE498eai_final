# Closed-loop evaluation for Doha

Does training on the first eligible stopping point increase successful stops on unseen routes? Austin's trained adapters are in `task5_experiments/outputs/`. Compare **A_match_M5** (original endpoints, matched training size) with **M5** (first visible target within 1.5 m). **M0** uses the original full trajectories. The matched pair has different stop-label frequencies and route composition. See the [training design](../../task5_experiments/retrain/README.md).

## Environment

Use the WSL2 Ubuntu environment and display that ran Task 4. The runner calls the original evaluator with its CPU float32 inference path. The first run needs access to the AI2-THOR Unity build and Qwen/Qwen3-VL-2B-Instruct (~4.5 GB) unless already cached. For a fresh Python 3.12 environment, follow the [Task 4 system setup](../README.md), then run from the repository root:

```bash
python3.12 -m venv .venv-eval
source .venv-eval/bin/activate
python -m pip install torch==2.8.0 torchvision==0.23.0 --index-url https://download.pytorch.org/whl/cpu
python -m pip install -r task4_eval/task5/requirements.txt
```

## Run and return results

1. Run `bash task4_eval/task5/run.sh smoke`. The expert replays fp228_00000 in FloorPlan228. The script checks success and first-frame difference below 10/255, then runs M5 from the same pose. On the Mac the expert stopped after 26 steps, 0.596 m from the floor lamp, with first-frame difference 2.38/255. Check that M5 writes its own episode record, even if navigation fails.
2. Run `bash task4_eval/task5/run.sh full`. All three adapters use the same 72 held-out episodes, last four actions, seed 0 and 50-step cap. Rerun the same command after interruption to resume completed episodes. Smoke and full runs use separate directories. Use a fresh output directory if changing weights or settings.
3. Return `runs/task5_closed_loop/full/comparison.md`, `paired_stops.json`, and each model's `config.json`, `episodes.jsonl`, `episodes.csv` and `summary.json`. Keep the replays for inspecting gained and lost routes. Record the Git commit, Python and package versions, and machine used for timing.

The primary metric is an explicit Done within 1.5 m. Read it alongside oracle reach, SPL, timeouts, blocked moves and repeated rotations. The paired report lists each route gained or lost by M5 relative to A_match_M5. The earlier Task 4 fine-tuned baseline is in [runs/finetuned](../runs/finetuned/).
