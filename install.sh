#!/usr/bin/env bash
# Installs the workhorse skill into ~/.claude/skills and the required tools.
# WH_SKIP_OPENCODE=1 skips the OpenCode install; WH_SRC=<dir> installs from a local checkout.
set -euo pipefail

main() { # wrapped so a truncated download never half-runs
  for c in curl tar git; do command -v "$c" >/dev/null || { echo "missing required tool: $c" >&2; exit 1; }; done

  tmp=$(mktemp -d); trap 'rm -rf "$tmp"' EXIT
  src=${WH_SRC:-}
  if [ -z "$src" ]; then
    curl -fsSL https://github.com/Hrishank21s/workhorse/archive/refs/heads/main.tar.gz | tar -xzf - -C "$tmp"
    src=$tmp/workhorse-main
  fi
  [ -f "$src/skills/workhorse/SKILL.md" ] || { echo "skill files not found in $src" >&2; exit 1; }

  dest=$HOME/.claude/skills/workhorse
  if [ -e "$dest" ]; then # back up outside skills/ so Claude doesn't load it as a second skill
    bak=$HOME/.claude/workhorse/backup-$(date +%Y%m%d%H%M%S)
    mkdir -p "$(dirname "$bak")"; mv "$dest" "$bak"; echo "previous version moved to $bak"
  fi
  mkdir -p "$dest"; cp -R "$src/skills/workhorse/." "$dest/"; chmod +x "$dest/audit.sh"
  echo "skill installed: $dest"

  if command -v opencode >/dev/null; then echo "opencode: found"
  elif [ "${WH_SKIP_OPENCODE:-0}" = 1 ]; then echo "opencode: skipped"
  else echo "installing OpenCode (free worker)..."; curl -fsSL https://opencode.ai/install | bash
  fi
  command -v gh >/dev/null || echo "optional: install GitHub CLI (https://cli.github.com), then: gh auth login"
  command -v agy >/dev/null || echo "optional: install Antigravity CLI (agy) for a second free worker"
  command -v claude >/dev/null || echo "required: install Claude Code (https://claude.com/claude-code)"

  echo
  echo "Done. Open a new terminal, start claude, type /workhorse"
  echo "First run asks which models to use before doing any work."
}
main "$@"
