#!/usr/bin/env bash
# Workhorse workforce + cost-gate audit. Read-only. Prints one row per tool.
# Verdicts: ALLOWED = verified $0 path. BLOCKED = paid / unverified / broken. MISSING = not installed.
# ponytail: free-ness is inferred from local config + model cost metadata; plan/credit settings held
# server-side (e.g. Google AI credits) are not visible here — see SKILL.md §2.
row() { printf '%-12s | %-9s | %-10s | %-48s | %s\n' "$@"; }
CFG=$HOME/.claude/workhorse/config
row TOOL INSTALLED VERSION "PROVIDER / MODEL / MODE" VERDICT

# Paid inference keys present? (names only, never values)
KEYS=$(env | cut -d= -f1 | grep -E '^(OPENAI|ANTHROPIC|GEMINI|GOOGLE|OPENROUTER|GROQ|DEEPSEEK|XAI|MISTRAL|TOGETHER|FIREWORKS|AZURE_OPENAI)[A-Z_]*(KEY|TOKEN)$' | tr '\n' ' ')

# OpenCode: allowed only if pinned model is the opencode provider with zero cost metadata
if command -v opencode >/dev/null; then
  M=${WH_OPENCODE_MODEL:-$(grep -m1 '^OPENCODE_MODEL=' "$CFG" 2>/dev/null | cut -d= -f2-)}
  M=${M:-opencode/deepseek-v4.1-flash-free}
  # v2 CLI has no --verbose cost metadata: a model counts as free only if it is listed AND carries the Zen "-free" suffix
  if opencode models 2>/dev/null | grep -qx "$M" && [[ "$M" == opencode/*-free ]]; then C=0; else C=UNKNOWN; fi
  AUTH=$(python3 -c "import json;print(len(json.load(open('$HOME/.local/share/opencode/auth.json'))))" 2>/dev/null || echo 0)
  V=$([ "$C" = 0 ] && echo "ALLOWED (cost=0; stored creds=$AUTH, ignored)" || echo "BLOCKED (cost=$C)")
  row opencode yes "$(opencode --version 2>/dev/null)" "$M (OpenCode Zen)" "$V"
else row opencode no - - "MISSING → install: curl -fsSL https://opencode.ai/install | bash"; fi

# Antigravity: consumer Google OAuth with no billing/quota project = free-quota path
if command -v agy >/dev/null; then
  A=$(grep -h 'applyAuthResult' ~/.gemini/antigravity-cli/cli.log 2>/dev/null | tail -1)
  case "$A" in
    *authMethod=consumer*quotaProject=) row agy yes "$(agy changelog 2>/dev/null | grep -m1 -oE '[0-9]+\.[0-9]+\.[0-9]+' || echo ?)" "Google consumer OAuth, no billing project" "ALLOWED (free quota; never buy credits)";;
    "") row agy yes ? "auth unknown (run one agy -p smoke test, re-audit)" "BLOCKED (not verified)";;
    *) row agy yes ? "${A##*authMethod=}" "BLOCKED (billing project / non-consumer auth)";;
  esac
else row agy no - - MISSING; fi

command -v git >/dev/null && row git yes "$(git --version | cut -d' ' -f3)" local "ALLOWED" || row git no - - MISSING
if command -v gh >/dev/null; then
  gh auth status >/dev/null 2>&1 && S="authed" || S="NOT AUTHED (run: gh auth login)"
  row gh yes "$(gh --version | head -1 | cut -d' ' -f3)" "GitHub ($S)" "ALLOWED"
else row gh no - - "MISSING → install: brew install gh"; fi

# Copilot: never free-verified automatically (needs plan check)
if command -v copilot >/dev/null || gh extension list 2>/dev/null | grep -qi copilot; then
  row copilot yes ? "GitHub Copilot" "BLOCKED (plan/billing not verified)"
else row copilot no - - MISSING; fi

# Other agents: blocked unless a $0 path is proven
if command -v gemini >/dev/null; then
  T=$(python3 -c "import json;print(json.load(open('$HOME/.gemini/settings.json'))['security']['auth']['selectedType'])" 2>/dev/null)
  case "$T" in oauth-personal) V="CANDIDATE (personal OAuth free tier; verify before use)";; *) V="BLOCKED (auth=$T: API key can bill)";; esac
  row gemini yes "$(gemini --version 2>/dev/null)" "auth=$T" "$V"
fi
if command -v codex >/dev/null; then
  row codex yes "$(codex --version 2>/dev/null | cut -d' ' -f2)" "$(codex login status 2>&1 | head -1); $(grep -m1 '^model' ~/.codex/config.toml 2>/dev/null)" "BLOCKED (subscription/credits; not verified \$0)"
fi
for t in aider cursor-agent goose crush amp qwen; do command -v $t >/dev/null && row $t yes ? ? "BLOCKED (unaudited)"; done

echo "paid-key env vars present: ${KEYS:-none}  (never authorises spending; workers launch with them unset)"
[ -f "$CFG" ] && echo "config: $CFG" || echo "config: MISSING -> run first-time setup (SKILL.md §0)"
