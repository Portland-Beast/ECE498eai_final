"""Validate the held-out episode sets and summarize the matched stopping comparison."""
import json
import sys
from pathlib import Path

root = Path(sys.argv[1])
data = Path(__file__).resolve().parents[2] / "data/episodes/heldout"
expected = {json.loads(p.read_text())["episode_id"] for p in data.glob("*.json")}
if len(expected) != 72:
    sys.exit(f"Expected 72 held-out IDs, found {len(expected)}")

successes = {}
for model in ("A_match_M5", "M5", "M0"):
    rows = [json.loads(line) for line in (root / model / "episodes.jsonl").read_text().splitlines()]
    if len(rows) != len(expected) or {r["episode_id"] for r in rows} != expected:
        sys.exit(f"{model}: incomplete, duplicated, or unexpected episodes")
    successes[model] = {r["episode_id"] for r in rows if r["success_1_5"]}

control, m5 = successes["A_match_M5"], successes["M5"]
result = {
    "episodes": len(expected),
    "both_success": len(control & m5),
    "both_failed": len(expected - (control | m5)),
    "gained_with_M5": sorted(m5 - control),
    "lost_with_M5": sorted(control - m5),
}
(root / "paired_stops.json").write_text(json.dumps(result, indent=2) + "\n")
