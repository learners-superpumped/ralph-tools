#!/usr/bin/env bash
# ============================================================
# Ralph Monitor — Watch ralph loop progress in real-time
# Usage: ./scripts/ralph-monitor.sh
# ============================================================

SESSION_FILE=".ralph/session.json"
LOG_FILE=".ralph/ralph.log"

if [[ ! -f "$SESSION_FILE" ]]; then
  echo "No active ralph session found."
  exit 1
fi

echo "=== Ralph Session Status ==="
python3 -c "
import json, time
with open('$SESSION_FILE') as f:
    s = json.load(f)
elapsed = int(time.time()) - int(s['started_at'])
print(f\"Task:       {s['task']}\")
print(f\"Status:     {s['status']}\")
print(f\"Iteration:  {s['iteration']} / {s['max_iterations']}\")
print(f\"Elapsed:    {elapsed // 60}m {elapsed % 60}s\")
"
echo ""
echo "=== Recent Log ==="
tail -20 "$LOG_FILE" 2>/dev/null || echo "No log yet."
