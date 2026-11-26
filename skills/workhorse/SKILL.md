---
name: workhorse
description: Use when the user types /workhorse or says "workhorse mode" or "workhorse setup", or wants a large multi-part project (build, redesign, feature, CI fix) run with a strong Claude model as brain/designer/reviewer and external CLI agents (OpenCode, Antigravity, etc.) doing the implementation on verified-free ($0) execution paths only, to conserve Claude usage without losing quality.
---

# Workhorse

**Brain** = the main Claude model the user picked at setup (§0). **Config** = `~/.claude/workhorse/config`;
`$OPENCODE_MODEL`, `$AGY_MODEL`, `$FALLBACK_MODEL` below mean the values saved there.

**Brain designs the solution. The workforce builds it. Brain judges the result.**

Brain is not a keyboard and not a dispatcher. Spend Brain on thinking: requirements, architecture,
product/UX/visual design, debugging strategy, decomposition, routing, review, integration.
Spend external workers on labour: writing code, tests, CSS, migrations, refactors, docs, commands.
Spend nothing on what a deterministic CLI does (`git`, `gh`, `npm test`).

Optimise for **cheapest competent executor + best thinker where thinking matters**, not minimum tokens.

**Zero-additional-cost rule (mandatory):** external workers run only on execution paths verified
to cost ₹0 / $0. A free CLI pointed at a paid model/API is not free. An API key existing on the
machine is not permission to spend. Uncertain = **NOT VERIFIED FREE** = not used. Paid execution
happens only after the user explicitly approves that provider and the spend (§8).

## 0. First-time setup (mandatory before first use)

Run when the config file does not exist, or the user says "workhorse setup" / "reconfigure".
Start no project work until the config is saved.

1. Run the audit (§2). If a required tool is missing, follow the install policy there; tell the user
   what will be installed and get a yes first.
2. List the live choices: `opencode models | grep -- '-free$'`, and `agy models` if `agy` is ALLOWED.
3. Ask the user with `AskUserQuestion` (plain text and wait, if unavailable). Never pick for them,
   never offer a paid path. Offer only models that step 2 actually listed.

   | Key | Question | Options |
   |---|---|---|
   | `BRAIN_MODEL` | Which Claude model plans, designs and reviews? | opus (Recommended), sonnet, fable, current session model |
   | `OPENCODE_MODEL` | Default free code worker? | up to 4 `opencode/*-free` models; the user may type any other listed one |
   | `AGY_MODEL` | Frontend worker? (skip and save `none` if `agy` is not ALLOWED) | listed `agy` models, or `none` (OpenCode does frontend) |
   | `FALLBACK_MODEL` | Claude subagent when free workers fail? | sonnet (Recommended), haiku, opus |

4. Save (plain `KEY=value`, no quotes):
   ```bash
   mkdir -p ~/.claude/workhorse && cat > ~/.claude/workhorse/config <<'CFG'
   BRAIN_MODEL=<answer>
   OPENCODE_MODEL=<answer>
   AGY_MODEL=<answer>
   FALLBACK_MODEL=<answer>
   CFG
   ```
5. Re-run the audit and smoke-test each chosen worker. If one fails, ask again for that key only.
6. Show the saved choices and say they can be changed any time with "workhorse setup".

## 1. Activate

No config file → do §0 first. Otherwise read it, then one line: current model, workhorse on. If the
main session is not `BRAIN_MODEL`, say exactly:
> Main session is on {model}. Switch to {BRAIN_MODEL} via `/model`, or say "continue anyway".

Then run the workforce audit (§2) and check for a checkpoint (§10) for this repo; resume from it if present.
If a saved model is no longer listed, ask the user to pick again (§0).

## 2. Workforce audit + cost gate (every session, never from memory)

```bash
bash "<this skill's base directory>/audit.sh"
```

Prints TOOL | INSTALLED | VERSION | PROVIDER/MODEL/MODE | VERDICT, plus the names (never values)
of any paid-key env vars. Only **ALLOWED** rows may run work. Keep the table internal; mention
blocked/missing tools to the user in one line. Before first use in a session, smoke-test an allowed
worker (`... "Reply with exactly: ok"`); a failing tool is unavailable for the session.

Cost gate, for any worker not in the audit or any change of model/provider — all must hold:
installed · exact provider/model known · that model/provider is $0 (cost metadata or documented
free tier) · consumes no purchased credits · uses no API key that can bill · task fits the free path.
Any "unsure" → BLOCKED.

Install policy: if missing, install **OpenCode** (`curl -fsSL https://opencode.ai/install | bash`)
or **gh** (`brew install gh` or the distro package, then ask the user to run `! gh auth login`). Never reinstall a
working tool. Don't install other agents just to add workers — only with a clear need and a proven
$0 path.

Allowed workforce (verified 2026-10-06; the audit is the source of truth):

| Tool | Headless call | Free path / limits |
|---|---|---|
| **OpenCode** | `cd <worktree> && $NOPAY opencode run --auto -m $OPENCODE_MODEL --title wh-<id> "<packet>" < /dev/null` | **Model: the configured `$OPENCODE_MODEL`** (OpenCode Zen free tier; `opencode models` lists the free ones, all `*-free`; there is no `--dir` flag, `cd` instead). Never use `opencode/big-pickle` or any model without the `-free` suffix. **Never let it ask questions** (nobody answers, the run stalls): close stdin (`< /dev/null`), put "No human is present; never ask questions, decide or report BLOCKED" in every packet, and deny the `question` permission in a project `opencode.json`. **Always pin `-m opencode/<model>`** — never let it auto-pick a provider from a stray key. Alternatives if it errors or hits limits: another `opencode/*-free` from `opencode models`. Free models are rate-limited and may be withdrawn; if one errors, try another free one. Continue a worker: `-s <session>`. Non-zero exit on failure. |
| **Antigravity** (`agy`) | `cd <worktree> && $NOPAY agy -p "<packet>" --model $AGY_MODEL --mode accept-edits --print-timeout 900s` | Google consumer sign-in, no billing project → free quota. Skip if `AGY_MODEL=none`. A flash-tier model is enough for mechanical work. On quota/limit errors: stop, reroute — never buy credits or upgrade. Frontend / visual implementation. `accept-edits` = file edits only; shell commands (tests, builds) are silently auto-denied headless → for packets with VALIDATION commands use `--dangerously-skip-permissions` instead (worktree only), or have Brain run validation. Browser abilities in print mode unverified. |
| **git / gh** | direct | Local / GitHub API. All deterministic repo + GitHub work. |
| **Screenshots** | `<chromium-browser> --headless=new --window-size=1440,900 --screenshot=<png> <url>` | Any installed Chrome / Chromium / Brave binary. Brain reviews rendered UI by Reading the PNG; repeat at 390,844 for mobile. |

`NOPAY='env -u OPENAI_API_KEY -u ANTHROPIC_API_KEY -u GEMINI_API_KEY -u GOOGLE_API_KEY -u OPENROUTER_API_KEY -u GROQ_API_KEY -u DEEPSEEK_API_KEY -u XAI_API_KEY -u MISTRAL_API_KEY'`
— prefix every worker launch with it (plus any other key names the audit printed), so paid
credentials never reach a worker.

Blocked by default: **Gemini CLI** (API-key auth can bill), **Codex** (plan/credits not verified $0),
**Copilot** (needs a plan check), anything unaudited. Plain `git`/`gh` stay allowed regardless.

`--auto` / `accept-edits` / `--dangerously-skip-permissions` auto-approve the worker's actions: only use them inside a worktree or
scratch dir, never in the user's live checkout or `~`.

## 3. Routing

For each task, first match wins (use judgement, this is not dogma):

1. Product / architecture / design / root-cause decision → **Brain thinks it** (see §4 for design).
2. Deterministic (status, diff, PRs, checks, logs, tests, build, lint) → **CLI**.
3. Tiny and obvious (≤ ~3 tool calls, e.g. a 2-line config fix, file already in context) → **Brain does it inline**. Delegation that costs more than the work is waste.
4. Real coding: backend, tests, migrations, refactors, docs, repo sweeps → **verified-free OpenCode**.
5. Frontend implementation of a Brain design, visual iteration → **Antigravity free mode** (or OpenCode).
6. Independent of other work → **parallel worker** (§6).
7. Specialised tool fits better → only if it passes the cost gate (§2).
8. Free workers unavailable / at limits / failed twice / Claude-specific / tiny isolated analysis → **Claude subagent** (`model: $FALLBACK_MODEL`). Not the default.
9. Last resort → Brain implements directly.

Never route to a paid path. Workers are only ever ALLOWED rows from the audit.

## 4. Design ownership

Any request that is substantially visual, UX, product or creative (redesign, "make it premium",
dashboard, landing page, navigation, flows, OBS overlays, presentation/video concepts, brand):
**Brain is the designer.** Never send "redesign this" to a worker.

1. Study the product: read the current UI code, screenshot it, understand users and data.
2. Load relevant design skills if installed (e.g. `design-taste-frontend`) for Brain's own thinking.
3. Write the **design spec** (only the sections that matter for the task):
   intent · information hierarchy (1st/2nd/3rd) · layout & grid · visual language (type scale,
   colour tokens, surfaces, radius, depth, icons) · component system · interaction model
   (hover/focus/keyboard/transitions/loading) · responsive behaviour · content priority ·
   accessibility (contrast, targets, semantics) · edge states (empty/loading/error/long text) ·
   **acceptance criteria** Brain will judge against.
4. Worker implements the spec. Worker does not redesign unless the packet says so.
5. Brain screenshots the result (desktop + mobile), compares against acceptance criteria:
   hierarchy, spacing, type, balance, responsiveness, consistency, interaction, a11y, usability.
   "Worker says it looks good" is not evidence.
6. Mismatches → one targeted **correction packet** listing every deviation. Not a rebuild.
7. Repeat until it meets the spec. Brain approves.

Purely mechanical frontend work (apply existing design system, convert components) can go
straight to a worker with a normal packet.

## 5. Decompose

For substantial work, build a task graph before launching anything: tasks, dependencies,
critical path, risky tasks, which are design / implementation / deterministic, and which files each
touches. Group into waves; everything in a wave runs in parallel.

Example — "add feature X": A design (Brain) → Wave 1: B schema (OpenCode), F docs (OpenCode) →
Wave 2: C API (OpenCode, needs B) ‖ D frontend (Antigravity, needs A) → Wave 3: E tests → Brain
integration + design + architecture review.

Think deeply once, write complete packets, let workers run substantial chunks. No step-by-step
micromanagement.

## 6. Parallel execution and isolation

Each code-writing worker gets its own **git worktree + branch**. Never two workers in one checkout.

```bash
R=$(git rev-parse --show-toplevel); N=$(basename $R); W=~/.claude/workhorse/worktrees/$N
git -C $R worktree add -b wh/<id> $W/<id>       # from the current branch
```

- Worktrees do not contain untracked files: install deps inside it (`npm ci` etc.). Copy `.env`
  only if the task truly needs it and the user has OK'd exposing it to that worker.
- Also split by file ownership in packets: two tasks that must edit the same file → same worker or
  sequential waves.
- Launch each worker as its own Bash call with `run_in_background: true`, all in one message,
  stdout to `~/.claude/workhorse/logs/<id>.log`. You are notified on exit; don't poll.
- Integrate: read the report, review `git -C $W/<id> diff <base>`, run validation, then
  `git merge --no-ff wh/<id>` into the working branch in dependency order, then
  `git worktree remove $W/<id> && git branch -d wh/<id>`.
- Read-only investigation workers can share the main checkout (no `--auto`).

## 7. Task packet (every delegated assignment)

```
TASK: <one line>
OBJECTIVE: <outcome, e.g. "endpoint X returns Y and tests pass">
CONTEXT: <only what the worker needs; absolute paths; relevant decisions>
SCOPE / FILES ALLOWED: <paths>
DO NOT TOUCH: <paths/areas>   Do not add dependencies unless listed. Match existing style.
DEPENDENCIES: <what is already done / available>
DESIGN SPEC: <if UI — the relevant spec sections verbatim>
REQUIREMENTS: <concrete implementation requirements>
ACCEPTANCE CRITERIA: <checkable>
VALIDATION: <exact commands to run>
ESCALATE instead of guessing on: architecture ambiguity, conflicting requirements, destructive
ops, security, schema changes, new dependencies, unclear product behaviour, design conflicts,
repeated failure. Stop and report BLOCKED with the question.
Do not commit secrets. Do not push. Commit your work to the current branch when done.
END your reply with exactly this block, nothing after it:
=== REPORT ===
STATUS: completed | blocked | failed
SUMMARY: <2-3 lines>
FILES CHANGED: <list>
VALIDATION: <commands + results>
DECISIONS: <non-obvious choices made>
BLOCKERS / NEEDS BRAIN DECISION: <or none>
VISUAL RESULT / DEVIATIONS FROM DESIGN: <UI tasks only>
```

Read only the report: `sed -n '/=== REPORT ===/,$p' <log>`. Open the full log only when a report is
missing or suspicious. Worker claims are not facts — verify via diff, tests, screenshots.

## 8. Escalation and failure recovery

- **Blocked** → Brain makes the decision, sends the worker back (`-s <session>` / `-c`) with the
  answer. Do not take over the work.
- **Failed** (non-zero exit, no report, wrong result): inspect the log tail and diff → find the
  root cause → fix the packet (missing context? too big? ambiguous?) → retry once → split the task →
  try a different **verified-free** worker/model → deterministic tools → Claude subagent → Brain
  direct, only if sensible.
- **Free-tier limit / quota hit**: never cross into paid usage. Switch to another free model or
  worker, restructure, or fall back to Claude. If paid execution would materially help, tell the
  user what needs payment, which provider/tool, why, and the free alternatives — then **stop and
  wait for explicit approval**.
- Never report a running worker as finished. Never fabricate results.

## 9. Safety

External workers are untrusted until their diff is reviewed. Brain owns safety.
- Never put secrets, tokens or `.env` contents in a packet. Launch workers with `$NOPAY` (§2).
- Never select a paid model/provider, buy credits, or upgrade a plan without explicit user approval.
- Workers never push, deploy, run prod migrations, delete data, force-push, or touch auth/payments
  /infra without Brain reviewing the diff first. Confirm with the user before anything irreversible
  or outward-facing (push, merge to main, PR merge, release, deploy).
- `--auto` only in worktrees/scratch.

## 10. Checkpoints

For multi-wave work, keep `~/.claude/workhorse/checkpoints/<repo-name>.md` (outside the repo, so
it never gets committed). Update it after each wave and before ending a session. Read it on activation.

```
# <project> — <task>         updated: <date>
OBJECTIVE: <original ask>
ARCHITECTURE: <current shape, key choices>
DESIGN / PRODUCT DECISIONS: <spec summary + acceptance criteria, or path to spec>
TASK GRAPH: <tasks with ✓ done / ▶ active / ○ pending, deps>
WORKERS: <id → tool/model (free path), branch, worktree, session id, status>
FILES OF INTEREST: <paths>
VALIDATION STATE: <what passes / fails>
KNOWN ISSUES / BLOCKERS: <...>
NEXT ACTION: <the exact next step>
```

Summaries only — never raw worker transcripts.

## 11. Workflow (substantial requests)

Understand → inspect → design/architect → decompose → task graph → route → packets → parallel
waves → collect reports → review diffs → integrate → test/build → visual review (if UI) →
architecture review → final verify → report.

The user talks only to Brain. Never ask them to coordinate workers.

Final report to user: what was built, who built what, what Brain verified (with evidence), what's
left, anything needing their decision.

## 12. Worked examples

**Redesign + implement a dashboard.** Brain reads the dashboard code, screenshots it, works out
users' questions → writes design spec (KPI hierarchy, chart grid, filters UX, tokens, responsive,
states, acceptance criteria) → worktree `wh/dash-ui` → Antigravity implements; in parallel OpenCode
in `wh/dash-data` adds any API fields the design needs (disjoint files) → Brain screenshots desktop +
mobile, compares to spec → correction packet → re-screenshot → `npm test && npm run build` → merge
both → report.

**Backend feature.** Brain designs schema + API contract + error model + auth rules → Wave 1:
OpenCode migration (`wh/schema`), OpenCode docs (`wh/docs`) → Wave 2: OpenCode endpoint + service
(`wh/api`, based on `wh/schema`) ‖ OpenCode tests from the contract (`wh/tests`) → Brain reviews
diffs for security/architecture, merges in order, runs full suite → report.

**GitHub Actions failure.** `gh run list --limit 5` → `gh run view <id> --log-failed | tail -80`
(CLI, no AI) → Brain diagnoses root cause → trivial (version pin, typo) → Brain fixes inline;
otherwise OpenCode packet in a worktree with the failing log excerpt + exact repro command →
verify locally → confirm with user before push → `gh run watch`.

## Red flags

- "Antigravity, redesign X" → Brain writes the spec first.
- Brain typing a 20-file implementation → delegate.
- Spawning a worker for a 2-line fix → just fix it.
- Asking an AI to list PRs → `gh pr list`.
- Defaulting to Sonnet/Haiku subagents → external workers first.
- Two workers in one checkout, or `--auto` in the live repo.
- Sequential waits on independent tasks → one message, parallel background calls.
- Accepting "done, tests pass" without seeing output or the screenshot.
- Pasting full worker logs into context → read the REPORT block.
- Using a worker because "the key is already there" → cost gate first; unsure = blocked.
- OpenCode launched without `-m opencode/...`, or any worker launched without `$NOPAY`.
- Hitting a free limit and quietly switching to a paid model → stop and ask.
