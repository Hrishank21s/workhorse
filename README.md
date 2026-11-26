# workhorse

A [Claude Code](https://claude.com/claude-code) skill: **Claude designs and reviews, free external CLI agents do the implementation.**

- Plans, splits work into waves, and runs workers in parallel, each in its own git worktree.
- Workers run only on execution paths checked to cost $0; paid API keys are unset before launch.
- Reviews every diff, test run and screenshot before merging.

## Install

**Option A: one command** (macOS / Linux / WSL), installs the skill and OpenCode:

```bash
curl -fsSL https://raw.githubusercontent.com/Hrishank21s/workhorse/main/install.sh | bash
```

**Option B: Claude Code plugin** (run inside Claude Code):

```
/plugin marketplace add Hrishank21s/workhorse
/plugin install workhorse@workhorse
```

With the plugin, the command is `/workhorse:workhorse`, and first-time setup helps you install missing tools.

## First run

Type `/workhorse`. Before any work it asks you to choose:

| Setting | Meaning |
|---|---|
| Brain model | Claude model that plans, designs and reviews |
| Code worker | free OpenCode model |
| Frontend worker | Antigravity model, or none |
| Fallback model | Claude subagent used when free workers fail |

Choices are saved in `~/.claude/workhorse/config`. Say `workhorse setup` to change them. A skill cannot switch your session model, so use `/model` if asked.

## Requirements

| Tool | Needed | Notes |
|---|---|---|
| Claude Code | yes | |
| git, curl, tar, bash | yes | |
| [OpenCode](https://opencode.ai) | yes | installed by option A |
| [GitHub CLI](https://cli.github.com) | optional | for GitHub work |
| Antigravity CLI (`agy`) | optional | second free worker |
| Chrome / Chromium / Brave | optional | UI screenshots |

## Read before using

- Workers send your code to third-party model providers. Free tiers may log it or train on it. Check their terms and do not use this on confidential code.
- Workers run with auto-approve flags. The skill restricts that to throwaway git worktrees, but this is an instruction to the model, not a sandbox.
- The cost check is best effort: it cannot see billing settings held on a provider's servers. Free models and limits change.

## Uninstall

```bash
rm -rf ~/.claude/skills/workhorse   # plugin install: /plugin uninstall workhorse@workhorse
rm -rf ~/.claude/workhorse          # settings, logs, checkpoints, worktrees
```

## License

MIT
