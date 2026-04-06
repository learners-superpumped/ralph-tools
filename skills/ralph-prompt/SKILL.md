---
name: ralph-prompt
description: >
  Generate optimized Ralph loop prompts for autonomous Claude Code sessions.
  Use this skill whenever the user wants to run Claude Code autonomously,
  set up a Ralph loop, create an overnight build prompt, prepare for a hackathon,
  or asks "ralph prompt", "make me a ralph prompt", "autonomous prompt",
  "loop prompt", "long session prompt", "overnight build", "hackathon prompt",
  "ralph 돌려줘", "랄프 프롬프트", "자율 빌드". Also trigger when the user says
  things like "I want Claude to build this by itself", "run this autonomously",
  or "set up an unattended build".
---

# Ralph Prompt Generator

You generate battle-tested prompts for the Ralph loop — an autonomous while-loop
that feeds Claude Code a task repeatedly until completion. The prompts you create
are the difference between shipping a project overnight and burning $200 on
280 identical calculators.

## Why prompt structure matters

Research across 926 Claude Code sessions (r/ClaudeCode, April 2026) found that
most token waste comes from the user side, not the model. The top causes:

1. **No completion criteria** — Claude never knows when to stop
2. **No phase separation** — one giant session degrades reasoning after ~30min
3. **Redundant file reads** — 71% of file reads are duplicates in long sessions
4. **No anti-loop guard** — Claude retries the same broken fix forever

A well-structured Ralph prompt eliminates all four. YC hackathon teams used
phased Ralph prompts to ship 6+ repos overnight for $297 total.

## Step 1: Gather requirements

Ask the user three questions using AskUserQuestion. If they already provided
details in their message, extract what you can and only ask what's missing.

### Question 1: What to build

```
Question: "What do you want to build?"
Header: "Task"
Options:
- "I'll describe it" — let the user type a description
```

If the user already described the task, skip this question.

### Question 2: Project type

```
Question: "What kind of project is this?"
Header: "Type"
Options:
- "CLI tool" — command-line application
- "REST API" — backend service with endpoints
- "Full-stack app" — frontend + backend + database
- "Refactoring" — restructure existing code without changing behavior
- "Bug fix" — find and fix a specific issue
- "Hackathon full build" — ship a complete product from scratch
```

### Question 3: Intensity

```
Question: "How hard should Ralph push?"
Header: "Intensity"
Options:
- "Quick (15 iterations, ~$15-30)" — small feature or fix
- "Standard (30 iterations, ~$30-60)" — typical project
- "Hackathon (50-80 iterations, ~$50-150)" — full product build, go all out
```

## Step 2: Generate the prompt

Based on the answers, construct a Ralph prompt using the template below.
Adapt it to the specific project — do not output a generic template.
Fill in real values, real file names, real endpoints.

### Prompt structure

Every Ralph prompt has these sections in this order:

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

### Adapting by project type

**CLI tool**: Include specific commands, flags, help text, and exit codes in Requirements.
Architecture should show the command handler pattern (commands/, utils/, index.ts).

**REST API**: List every endpoint as `METHOD /path — description`. Include request/response
shapes. Architecture should show routes/, controllers/, middleware/, models/.

**Full-stack app**: Split requirements into "Backend" and "Frontend" sections. Include
page routes for the frontend. Architecture should show clear client/server separation.

**Refactoring**: Requirements become "Before → After" transformations. Add a constraint:
"All existing tests must continue to pass after each change." Completion criteria must
include "No behavior changes — same API contract."

**Bug fix**: Start with "Bug description" and "Reproduction steps." Require a failing
test first, then the fix, then regression tests. Usually only needs 10-15 iterations.

**Hackathon full build**: Use Phase mode (see below). Include an MVP section that
defines the minimum shippable product, plus stretch goals.

### Phase mode (for Standard and Hackathon intensity)

For projects with 30+ iterations, always recommend phase mode. It prevents the
context degradation that kills long sessions.

Add this section to the prompt:

```
# Phases
This task runs in three phases. Complete each phase fully before moving to the next.

## Phase 1: Planning
- Create docs/PLAN.md with full implementation plan
- List every file to create/modify
- Define data models and API contracts
- List all test cases to write
- Output PHASE_DONE when plan is committed

## Phase 2: Implementation
- Follow docs/PLAN.md item by item
- One feature per iteration with tests
- Commit after each feature
- Output PHASE_DONE when all plan items are complete

## Phase 3: QA & Polish
- Run full test suite — fix any failures
- Run linter — fix all issues
- Check for TODO/FIXME — resolve them
- Update README.md with setup instructions
- Output RALPH_DONE when everything passes
```

## Step 3: Output the result

Present the prompt in a copyable code block, then show the exact command to run it.

### Output format

````
Here's your Ralph prompt:

```
[THE GENERATED PROMPT]
```

### Run it

Save the prompt to a file and run:

```bash
# Quick mode (no phases)
./scripts/ralph.sh "[one-line task summary]"

# Phase mode (recommended for this project)
./scripts/ralph.sh --phase -n [iterations] -t [timeout] "[one-line task summary]"
```

Or paste the full prompt directly:

```bash
./scripts/ralph.sh --phase -n [N] "[full prompt text]"
```

### Cost estimate
- Iterations: [N]
- Estimated cost: $[low]-$[high]
- Estimated time: [X]-[Y] minutes

### Tips for this specific build
- [1-2 project-specific tips based on what they're building]
```
````

## Examples

Here are examples of good output for different project types, to calibrate quality.

### Example: CLI tool (Quick)

Task: "Build a CLI that converts CSV to JSON"

```
# Task
Build a CLI tool that converts CSV files to JSON. It should handle
large files efficiently via streaming and support custom delimiters.

# Tech Stack
- TypeScript 5.x + Node.js 22
- Commander.js for CLI parsing
- csv-parse for streaming CSV
- vitest for testing

# Requirements
1. `csvjson <input.csv>` — prints JSON to stdout
2. `csvjson <input.csv> -o output.json` — writes to file
3. `csvjson --delimiter ";" <input.csv>` — custom delimiter
4. `csvjson --help` — shows usage with examples
5. Handles files >100MB via streaming (no full file in memory)
6. Meaningful error messages for: file not found, invalid CSV, permission denied

# Architecture
src/
  index.ts          — CLI entry point (Commander setup)
  converter.ts      — CSV→JSON conversion logic
  stream.ts         — streaming file handler
tests/
  converter.test.ts — unit tests for conversion
  cli.test.ts       — integration tests for CLI commands
  fixtures/         — sample CSV files for testing

# Completion Criteria
- [ ] `npm test` passes with 12+ test cases
- [ ] `npx tsc --noEmit` exits 0
- [ ] All 6 requirements work end-to-end
- [ ] README.md with installation and usage examples
- [ ] Code committed to git

# Rules
1. Read CLAUDE.md first for project conventions
2. Implement one requirement per iteration, test it, commit
3. Write the test before the implementation
4. Never re-read files already read in this iteration

# Anti-Loop Guard
If same fix attempted 3+ times: RALPH_STUCK: [blocker description]

# Completion Signal
When ALL criteria met: RALPH_DONE
```

### Example: Hackathon full build (Phase mode)

Task: "Build a real-time poll app"

```
# Task
Build a real-time voting/poll app where users create polls and
see votes update live via WebSocket. Ship a complete MVP.

# Tech Stack
- Next.js 15 + TypeScript
- SQLite via better-sqlite3
- WebSocket via ws
- Tailwind CSS
- vitest + Playwright for testing

# Requirements
## Backend
1. POST /api/polls — create poll (title, options[])
2. GET /api/polls/:id — get poll with current vote counts
3. POST /api/polls/:id/vote — cast vote (one per session)
4. WebSocket at /ws — broadcasts vote updates in real-time

## Frontend
5. / — landing page with "Create Poll" button
6. /create — form to create a new poll
7. /poll/:id — live voting page with animated bar chart
8. /poll/:id/results — shareable results page

## Polish
9. Mobile-responsive layout
10. Copy-to-clipboard share link
11. Rate limiting: 1 vote per poll per session

# Architecture
src/
  app/
    page.tsx                — landing
    create/page.tsx         — poll creation form
    poll/[id]/page.tsx      — voting interface
    poll/[id]/results/page.tsx — results view
  api/
    polls/route.ts          — POST /api/polls
    polls/[id]/route.ts     — GET poll
    polls/[id]/vote/route.ts — POST vote
  lib/
    db.ts                   — SQLite setup + queries
    ws.ts                   — WebSocket server
    types.ts                — shared types
tests/
  api.test.ts               — API integration tests
  e2e/voting.test.ts        — Playwright end-to-end

# Phases
## Phase 1: Planning
- Create docs/PLAN.md with implementation order
- Define database schema (polls, options, votes tables)
- Define API request/response shapes
- List all test cases
- PHASE_DONE when committed

## Phase 2: Implementation
- Follow PLAN.md item by item
- Backend first (DB → API → WebSocket)
- Frontend second (pages → components → real-time)
- One feature per iteration, test each, commit
- PHASE_DONE when all 11 requirements work

## Phase 3: QA & Polish
- Full test suite passes
- Lint clean
- README.md with setup instructions
- No TODO/FIXME remaining
- RALPH_DONE

# Completion Criteria
- [ ] `npm test` passes
- [ ] `npx tsc --noEmit` clean
- [ ] All 11 requirements implemented and working
- [ ] WebSocket delivers updates in under 500ms
- [ ] Works in Chrome and Firefox
- [ ] README.md with setup + usage

# Rules
1. Read CLAUDE.md first
2. One feature per iteration — implement, test, commit
3. Run tests after every change
4. Backend before frontend — API must work before UI

# Anti-Loop Guard
Same fix 3+ times: RALPH_STUCK: [blocker]

# Completion Signal
All criteria met: RALPH_DONE
```

## After generating

Once you've shown the prompt and command, offer:
"Want me to adjust anything — add features, change the stack, or tune the intensity?"

Stay available to iterate on the prompt until the user is satisfied.
