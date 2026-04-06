# Ralph Tools

Autonomous Claude Code toolkit. Run Claude for hours unattended and actually get results.

Based on research from 926+ Claude Code sessions, YC hackathon data, and the Ralph loop community.

## What's inside

| Component | What it does |
|-----------|-------------|
| `scripts/ralph.sh` | Ralph loop runner — feeds Claude a task until completion |
| `scripts/ralph-monitor.sh` | Monitor a running Ralph session in real-time |
| `skills/ralph-prompt/` | Claude Code skill that generates optimized Ralph prompts |
| `CLAUDE.md` | Project rules that reduce token waste by 65%+ |
| `.claude/settings.json` | Hooks for atomic commits and test tracking |

## Installation

### Use this template (recommended)

Click **"Use this template"** on GitHub, or:

```bash
git clone https://github.com/learners-superpumped/ralph-tools.git my-project
cd my-project
rm -rf .git && git init
```

That's it. No extra setup. Open Claude Code in the project and:
- Say "랄프 프롬프트 만들어줘" or "ralph prompt" to generate a prompt
- Or run `./scripts/ralph.sh --phase "your task"` directly

Everything works via `CLAUDE.md` — no skill installation needed.

### Alternative: Copy into existing project

```bash
# Copy ralph scripts
cp -r ralph-tools/scripts/ your-project/scripts/

# Append ralph rules to your CLAUDE.md
cat ralph-tools/CLAUDE.md >> your-project/CLAUDE.md
```

## Usage

### Generate a Ralph prompt (skill)

In Claude Code:

```
/ralph-prompt
```

It will ask you:
1. What to build
2. Project type (CLI, API, full-stack, refactoring, bug fix, hackathon)
3. Intensity (quick $15-30, standard $30-60, hackathon $50-150)

Then outputs a ready-to-paste prompt + the exact command to run.

### Run Ralph loop directly

```bash
# Basic — 30 iterations
./scripts/ralph.sh "Build a REST API with user auth"

# Phase mode — auto-splits into plan/implement/test (recommended)
./scripts/ralph.sh --phase "Build a URL shortener"

# Hackathon mode — 80 iterations, 10min timeout
./scripts/ralph.sh --phase -n 80 -t 600 "Build a real-time poll app"

# Quick bug fix — 15 iterations
./scripts/ralph.sh -n 15 "Fix the login 500 error when email has uppercase"

# Dry run — see the prompt without executing
./scripts/ralph.sh --dry-run "Build a CLI tool"
```

### Monitor a running session

```bash
# In another terminal
./scripts/ralph-monitor.sh
```

## How it works

Ralph loop = while loop that feeds Claude your task until it outputs `RALPH_DONE`.

```
┌──────────────┐
│  Your Prompt  │
└──────┬───────┘
       │
       ▼
┌──────────────┐     ┌─────────────┐
│  Claude Code  │────▶│  RALPH_DONE │──▶ Exit (success)
└──────┬───────┘     └─────────────┘
       │
       │ not done
       ▼
┌──────────────┐     ┌─────────────┐
│  Next iteration│────▶│ RALPH_STUCK │──▶ Exit (blocked)
└──────┬───────┘     └─────────────┘
       │
       │ continue
       ▼
      ...repeat until MAX_ITERATIONS
```

### Phase mode (recommended for big projects)

```
Phase 1: PLANNING     → docs/PLAN.md → PHASE_DONE
Phase 2: IMPLEMENTATION → feature by feature → PHASE_DONE
Phase 3: QA & POLISH  → tests + lint + cleanup → RALPH_DONE
```

Phase mode prevents context degradation. Research shows 71% of file reads are
redundant in long sessions — splitting into phases forces fresh context per phase.

## Research-backed best practices baked in

- **Explicit completion criteria** — Claude never stops early or loops forever
- **One feature per iteration** — atomic commits, testable increments
- **Anti-loop guard** — RALPH_STUCK detection after 3 repeated failures
- **Phase separation** — prevents reasoning degradation in 30+ iteration sessions
- **CLAUDE.md rules** — reduces redundant file reads (71% waste in unguided sessions)
- **Hooks** — 100% enforced rules (vs CLAUDE.md's 80% compliance)
- **Cost control** — --max-iterations prevents runaway spending

## Cost reference

| Intensity | Iterations | Estimated cost | Best for |
|-----------|-----------|---------------|----------|
| Quick | 15 | $15-30 | Bug fixes, small features |
| Standard | 30 | $30-60 | Typical projects |
| Hackathon | 50-80 | $50-150 | Full product builds |

YC hackathon teams shipped 6+ repos overnight for $297 total using phased Ralph prompts.

## License

MIT
