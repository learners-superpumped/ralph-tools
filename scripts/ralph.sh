#!/usr/bin/env bash
set -euo pipefail

# ============================================================
# Ralph Loop — Autonomous Claude Code Runner
# Based on research: r/ClaudeCode, Ray Fernando, DEV Community
# ============================================================

# --- Configuration ---
MAX_ITERATIONS=${RALPH_MAX_ITERATIONS:-30}    # Cost control: 30 iterations ~= $30-60
TIMEOUT_PER_ITER=${RALPH_TIMEOUT:-300}        # 5 min per iteration
SESSION_DIR=".ralph"
SESSION_FILE="$SESSION_DIR/session.json"
LOG_FILE="$SESSION_DIR/ralph.log"
PROMISE="RALPH_DONE"
COOLDOWN=${RALPH_COOLDOWN:-5}                 # seconds between iterations

# --- Colors ---
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
CYAN='\033[0;36m'
NC='\033[0m'

# --- Usage ---
usage() {
  cat <<EOF
Usage: ./scripts/ralph.sh [options] "your task description"

Options:
  -n, --max-iterations N   Max iterations (default: 30)
  -t, --timeout N          Timeout per iteration in seconds (default: 300)
  -c, --cooldown N         Cooldown between iterations in seconds (default: 5)
  -p, --phase              Run in phased mode (auto-split into plan/impl/test)
  -d, --dry-run            Show what would be executed without running
  -h, --help               Show this help

Examples:
  ./scripts/ralph.sh "Build a REST API with user auth"
  ./scripts/ralph.sh -n 50 -t 600 "Refactor the database layer"
  ./scripts/ralph.sh --phase "Build a full-stack todo app"

Environment:
  RALPH_MAX_ITERATIONS   Override max iterations
  RALPH_TIMEOUT          Override timeout per iteration
  RALPH_COOLDOWN         Override cooldown between iterations
EOF
  exit 0
}

# --- Parse args ---
PHASED=false
DRY_RUN=false
TASK=""

while [[ $# -gt 0 ]]; do
  case $1 in
    -n|--max-iterations) MAX_ITERATIONS="$2"; shift 2 ;;
    -t|--timeout) TIMEOUT_PER_ITER="$2"; shift 2 ;;
    -c|--cooldown) COOLDOWN="$2"; shift 2 ;;
    -p|--phase) PHASED=true; shift ;;
    -d|--dry-run) DRY_RUN=true; shift ;;
    -h|--help) usage ;;
    *) TASK="$1"; shift ;;
  esac
done

if [[ -z "$TASK" ]]; then
  echo -e "${RED}Error: No task provided${NC}"
  usage
fi

# --- Setup ---
mkdir -p "$SESSION_DIR"
START_TIME=$(date +%s)
ITERATION=0
TOTAL_COST_EST=0

log() {
  local msg="[$(date '+%H:%M:%S')] $1"
  echo -e "$msg" | tee -a "$LOG_FILE"
}

# --- Session tracking ---
save_session() {
  cat > "$SESSION_FILE" <<SESS
{
  "task": $(printf '%s' "$TASK" | python3 -c 'import json,sys; print(json.dumps(sys.stdin.read()))'),
  "iteration": $ITERATION,
  "max_iterations": $MAX_ITERATIONS,
  "started_at": "$START_TIME",
  "last_updated": "$(date +%s)",
  "status": "$1"
}
SESS
}

# --- Build the prompt ---
build_prompt() {
  local iter=$1
  cat <<PROMPT
# Task
$TASK

# Iteration $iter of $MAX_ITERATIONS

## Rules
1. Read CLAUDE.md first if this is iteration 1
2. Make ONE meaningful change per iteration
3. Run tests after every change
4. If tests fail, fix them before moving on
5. Commit working code at each iteration

## Completion Criteria
Before outputting the completion signal, verify ALL of these:
- [ ] The task is fully implemented (not partially)
- [ ] All tests pass (\`npm test\` exits 0)
- [ ] No TypeScript errors (\`npx tsc --noEmit\` exits 0)
- [ ] Code is committed to git

## Output
- If DONE: output exactly "$PROMISE" on its own line
- If NOT DONE: describe what you did and what's next
- If STUCK: describe the blocker and try a different approach

## Anti-Loop Guard
If you've attempted the same fix 3+ times, STOP and output:
RALPH_STUCK: [description of what's blocking you]
PROMPT
}

build_phased_prompt() {
  local phase=$1
  local iter=$2
  case $phase in
    plan)
      cat <<PROMPT
# Phase 1: PLANNING (iteration $iter)
Task: $TASK

Create a detailed implementation plan:
1. List all files to create/modify
2. Define the data model
3. List all API endpoints or features
4. Define test cases
5. Save the plan to docs/PLAN.md

When plan is saved and committed, output: PHASE_DONE
PROMPT
      ;;
    implement)
      cat <<PROMPT
# Phase 2: IMPLEMENTATION (iteration $iter of $MAX_ITERATIONS)
Task: $TASK

Read docs/PLAN.md and implement the next incomplete item.
- One feature per iteration
- Write tests alongside implementation
- Commit after each feature

If ALL plan items are implemented and tests pass, output: PHASE_DONE
If not done, describe progress and what's next.
PROMPT
      ;;
    test)
      cat <<PROMPT
# Phase 3: QA & CLEANUP (iteration $iter)
Task: Finalize "$TASK"

1. Run full test suite — fix any failures
2. Run linter — fix any issues
3. Check for TODO/FIXME comments — resolve them
4. Verify all plan items from docs/PLAN.md are complete
5. Update README.md if needed

When everything passes, output: $PROMISE
PROMPT
      ;;
  esac
}

# --- Main loop ---
echo -e "${CYAN}================================================${NC}"
echo -e "${CYAN}  Ralph Loop v1.0 — Autonomous Claude Runner${NC}"
echo -e "${CYAN}================================================${NC}"
log "${GREEN}Task:${NC} $TASK"
log "${GREEN}Max iterations:${NC} $MAX_ITERATIONS"
log "${GREEN}Timeout:${NC} ${TIMEOUT_PER_ITER}s per iteration"
log "${GREEN}Mode:${NC} $(if $PHASED; then echo 'Phased (plan→implement→test)'; else echo 'Standard'; fi)"
echo ""

if $DRY_RUN; then
  echo -e "${YELLOW}[DRY RUN] Would execute with above settings${NC}"
  build_prompt 1
  exit 0
fi

save_session "running"

if $PHASED; then
  # --- Phased mode ---
  for phase in plan implement test; do
    log "${CYAN}=== Phase: $phase ===${NC}"
    phase_done=false

    while [[ $ITERATION -lt $MAX_ITERATIONS ]] && ! $phase_done; do
      ITERATION=$((ITERATION + 1))
      log "${YELLOW}--- Iteration $ITERATION ($phase) ---${NC}"

      PROMPT=$(build_phased_prompt "$phase" "$ITERATION")
      OUTPUT=$(timeout "$TIMEOUT_PER_ITER" claude --print -p "$PROMPT" 2>&1) || true

      echo "$OUTPUT" >> "$LOG_FILE"

      if echo "$OUTPUT" | grep -q "PHASE_DONE\|$PROMISE"; then
        log "${GREEN}Phase '$phase' complete${NC}"
        phase_done=true
      elif echo "$OUTPUT" | grep -q "RALPH_STUCK"; then
        log "${RED}Stuck in phase '$phase'${NC}"
        save_session "stuck_in_$phase"
        echo "$OUTPUT" | grep "RALPH_STUCK" | tee -a "$LOG_FILE"
        exit 2
      fi

      sleep "$COOLDOWN"
    done

    if ! $phase_done; then
      log "${RED}Max iterations reached during phase '$phase'${NC}"
      save_session "max_iterations_in_$phase"
      exit 1
    fi
  done

  log "${GREEN}All phases complete!${NC}"
  save_session "completed"

else
  # --- Standard mode ---
  while [[ $ITERATION -lt $MAX_ITERATIONS ]]; do
    ITERATION=$((ITERATION + 1))
    log "${YELLOW}--- Iteration $ITERATION / $MAX_ITERATIONS ---${NC}"

    PROMPT=$(build_prompt "$ITERATION")
    OUTPUT=$(timeout "$TIMEOUT_PER_ITER" claude --print -p "$PROMPT" 2>&1) || true

    echo "$OUTPUT" >> "$LOG_FILE"

    if echo "$OUTPUT" | grep -q "$PROMISE"; then
      log "${GREEN}Task completed at iteration $ITERATION!${NC}"
      save_session "completed"

      ELAPSED=$(( $(date +%s) - START_TIME ))
      log "${CYAN}Total time: $((ELAPSED / 60))m $((ELAPSED % 60))s${NC}"
      log "${CYAN}Iterations used: $ITERATION / $MAX_ITERATIONS${NC}"
      exit 0
    fi

    if echo "$OUTPUT" | grep -q "RALPH_STUCK"; then
      log "${RED}Claude is stuck. Stopping.${NC}"
      save_session "stuck"
      echo "$OUTPUT" | grep "RALPH_STUCK" | tee -a "$LOG_FILE"
      exit 2
    fi

    save_session "running"
    sleep "$COOLDOWN"
  done

  log "${RED}Max iterations ($MAX_ITERATIONS) reached without completion${NC}"
  save_session "max_iterations"
  exit 1
fi
