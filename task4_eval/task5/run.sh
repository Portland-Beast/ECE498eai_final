#!/usr/bin/env bash
set -eu
cd "$(dirname "$0")/../.."
stage=${1:-smoke}
route=fp228_00000
root=runs/task5_closed_loop
runner=(python task4_eval/closed_loop_eval.py --split heldout --history 4 --max-steps 50 --dtype float32 --seed 0)
case "$stage" in
  smoke)
    "${runner[@]}" --episodes "$route" --policy expert --out "$root/smoke/expert"
    python - "$root/smoke/expert/episodes.jsonl" "$route" <<'PY'
import json, sys
from pathlib import Path
rows = [json.loads(line) for line in Path(sys.argv[1]).read_text().splitlines()]
if len(rows) != 1 or rows[0]["episode_id"] != sys.argv[2]:
    sys.exit("Unexpected expert episode set")
row = rows[0]
if not row["success_1_5"] or not 0 <= row["start_frame_diff"] < 10:
    sys.exit(f"Inspect expert replay before evaluating models: {row}")
PY
    "${runner[@]}" --episodes "$route" --policy model --adapter task5_experiments/outputs/M5 --out "$root/smoke/M5"
    ;;
  full)
    for model in A_match_M5 M5 M0; do
      "${runner[@]}" --policy model --adapter "task5_experiments/outputs/$model" --out "$root/full/$model"
    done
    python task4_eval/task5/paired.py "$root/full"
    python task4_eval/compare_runs.py --root "$root/full" --runs A_match_M5 M5 M0
    ;;
  *) echo "Usage: bash task4_eval/task5/run.sh [smoke|full]" >&2; exit 2 ;;
esac
