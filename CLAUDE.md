# Ralph Tools

Autonomous Claude Code toolkit — Ralph loop runner + prompt generator.

## Quick Start
1. Clone this repo as a template for your new project
2. Ask "랄프 프롬프트 만들어줘" or "ralph prompt" to generate an optimized prompt
3. Run `./scripts/ralph.sh --phase "your task"` to execute

## Scripts
- `./scripts/ralph.sh` — Ralph loop runner (standard + phase mode)
- `./scripts/ralph-monitor.sh` — monitor a running Ralph session

## Ralph Loop Rules
- When running in Ralph mode, check completion criteria before outputting RALPH_DONE
- Never output RALPH_DONE unless ALL checklist items pass
- If stuck for 3+ iterations on same error, try a different approach
- Prefer small incremental changes over large rewrites
- One feature per iteration — implement, test, commit

## Project Conventions
- Read existing code before modifying any file
- Write tests for every new feature
- One logical change per commit — atomic commits only
- Keep functions under 50 lines

## Forbidden
- Never read node_modules/
- Never modify package-lock.json directly
- Never skip error handling at system boundaries

---

## Ralph Prompt Generator

When the user asks to generate a Ralph prompt, create an autonomous loop prompt,
asks "ralph prompt", "랄프 프롬프트", "자율 빌드", "overnight build",
"hackathon prompt", or wants Claude to build something autonomously — follow
the instructions below.

### Why prompt structure matters

Research across 926 Claude Code sessions (r/ClaudeCode, April 2026) found that
most token waste comes from the user side, not the model. The top causes:

1. **No completion criteria** — Claude never knows when to stop
2. **No phase separation** — one giant session degrades reasoning after ~30min
3. **Redundant file reads** — 71% of file reads are duplicates in long sessions
4. **No anti-loop guard** — Claude retries the same broken fix forever

A well-structured Ralph prompt eliminates all four. YC hackathon teams used
phased Ralph prompts to ship 6+ repos overnight for $297 total.

### Step 1: Gather requirements

Ask the user three questions using AskUserQuestion. If they already provided
details in their message, extract what you can and only ask what's missing.

**Question 1: What to build**
If the user already described the task, skip this.

**Question 2: Project type**
Options: CLI tool, REST API, Full-stack app, Refactoring, Bug fix, Hackathon full build

**Question 3: Intensity**
Options:
- Quick (15 iterations, ~$15-30) — small feature or fix
- Standard (30 iterations, ~$30-60) — typical project
- Hackathon (50-80 iterations, ~$50-150) — full product build

### Step 2: Generate the prompt

Every Ralph prompt MUST have these sections in this order:

```
# Task
[One paragraph: what to build, why, who it's for]

# Tech Stack
[Explicit list — language, framework, database, tools]

# Requirements
[Numbered list of concrete features with acceptance criteria]

# Architecture
[File/folder structure to create — be specific]

# Completion Criteria
[Checkboxes — every item must be verifiable by running a command]
- [ ] All tests pass: `npm test` exits 0
- [ ] No type errors: `npx tsc --noEmit` exits 0
- [ ] Lint clean: `npm run lint` exits 0
- [ ] All features from Requirements are implemented
- [ ] Code is committed to git

# Rules
1. Read CLAUDE.md before starting — it has project conventions
2. One feature per iteration — implement, test, commit
3. Run tests after every change
4. Never re-read files you read in this iteration
5. If a test fails, fix it before moving to the next feature

# Anti-Loop Guard
If you've attempted the same fix 3+ times without progress, STOP and output:
RALPH_STUCK: [what's blocking you and what you've tried]

# Completion Signal
When ALL completion criteria are met, output exactly on its own line:
RALPH_DONE
```

Adapt to the specific project — fill in real values, not placeholders.

### Adapting by project type

**CLI tool**: Include specific commands, flags, help text. Architecture: commands/, utils/, index.ts.

**REST API**: List every endpoint as `METHOD /path — description`. Architecture: routes/, controllers/, middleware/, models/.

**Full-stack app**: Split requirements into Backend/Frontend. Include page routes. Clear client/server separation.

**Refactoring**: Requirements = "Before → After" transformations. Constraint: existing tests must pass. No behavior changes.

**Bug fix**: Start with bug description + reproduction steps. Require failing test first, then fix. Usually 10-15 iterations.

**Hackathon full build**: Always use Phase mode. Include MVP + stretch goals.

### Phase mode (for 30+ iterations)

For Standard and Hackathon intensity, always add phases to prevent context degradation:

```
# Phases

## Phase 1: Planning
- Create docs/PLAN.md with full implementation plan
- List every file to create/modify, define data models and API contracts
- Output PHASE_DONE when plan is committed

## Phase 2: Implementation
- Follow docs/PLAN.md item by item
- One feature per iteration with tests, commit after each
- Output PHASE_DONE when all plan items are complete

## Phase 3: QA & Polish
- Run full test suite — fix any failures
- Run linter, resolve TODO/FIXME, update README.md
- Output RALPH_DONE when everything passes
```

### Step 3: Output

Present the prompt in a copyable code block, then the exact command:

```bash
# Phase mode (recommended)
./scripts/ralph.sh --phase -n [iterations] -t [timeout] "[task summary]"

# Standard mode
./scripts/ralph.sh "[task summary]"
```

Include cost estimate and 1-2 project-specific tips.

After generating, offer: "Want me to adjust anything — features, stack, or intensity?"
