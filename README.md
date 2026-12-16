# agent-plugins

A personal multi-agent plugin & skills marketplace using each agent's native installation tools (no third-party CLI wrapper, no build step).

## Plugins

| Plugin | Claude Code | Antigravity | Pi | What it does |
|---|---|---|---|---|
| [`advising`](plugins/advising) | ✅ | ✅ | ✅ | Second-opinion protocol using an independent agent on the smartest available model. |
| [`agentic-workflow`](plugins/agentic-workflow) | ✅ | ✅ | ✅ | Operating discipline for autonomous coding agents (clarify, plan, track, verify, report). |
| [`code-review`](plugins/code-review) | ✅ | ✅ | ✅ | Code review methodology with verified failure scenarios, severity ranking, and security checks. |
| [`code-standards`](plugins/code-standards) | ✅ | ✅ | ✅ | Foundational coding standards (SOLID, clean code, naming, modularity, error handling) plus TypeScript, React, and layout references. |
| [`debugging`](plugins/debugging) | ✅ | ✅ | ✅ | Systematic root-cause debugging (reproduce, observe, hypothesize, falsify). |
| [`git-hygiene`](plugins/git-hygiene) | ✅ | ✅ | ✅ | Commit, branch, pull-request, and history-safety discipline. |
| [`pr-review`](plugins/pr-review) | ✅ | ✅ | — | Automatic review loop for your own GitHub PRs: reviews each PR, sends findings to the session that opened it, and re-reviews every push until all threads are resolved. |
| [`refactoring`](plugins/refactoring) | ✅ | ✅ | ✅ | Behavior-preserving code restructuring with characterization tests and small, reversible steps. |
| [`sql-and-migrations`](plugins/sql-and-migrations) | ✅ | ✅ | ✅ | Database discipline for zero-downtime migrations, DDL locks, schema constraints, and production queries. |
| [`terse`](plugins/terse) | ✅ | ✅ | ✅ | Always-on concise style: short replies instead of essays, and no code comments unless you ask for them. |
| [`testing`](plugins/testing) | ✅ | ✅ | ✅ | Test design, boundary mocking, level selection, and flakiness prevention. |
| [`worktree`](plugins/worktree) | ✅ | ✅ | ✅ | Automated management of bare git worktrees, `.env`/config file syncing, and devcontainer overrides. |

## Install

### Claude Code

In Claude Code:

```
/plugin marketplace add usermeme/agent-plugins
/plugin install <name>@usermeme
```

Or from a terminal:

```bash
claude plugin install code-review --marketplace usermeme/agent-plugins
claude plugin install terse --marketplace usermeme/agent-plugins
```

Update:

```bash
claude plugin marketplace update usermeme
```

### Antigravity

Clone this repo locally and register it once in `~/.gemini/config/plugins.json` (loads every plugin automatically; use `exclude` to skip any):

```json
{
  "entries": [
    {
      "path": "~/git/usermeme/agent-plugins/plugins"
    }
  ]
}
```

Or install individual plugins directly:

```bash
agy plugin install ~/git/usermeme/agent-plugins/plugins/code-review
agy plugin install ~/git/usermeme/agent-plugins/plugins/terse
agy plugin install ~/git/usermeme/agent-plugins/plugins/pr-review
```

Update with `git pull` in your clone (or re-run `agy plugin install`).

### Pi Agent

Install individual plugins directly from GitHub via subpath fragments:

```bash
pi install git:github.com/usermeme/agent-plugins#plugins/code-review
pi install git:github.com/usermeme/agent-plugins#plugins/terse
```

Or declare them in `~/.pi/agent/settings.json`:

```json
{
  "packages": [
    { "source": "git:github.com/usermeme/agent-plugins", "subpath": "plugins/code-review" },
    { "source": "git:github.com/usermeme/agent-plugins", "subpath": "plugins/terse" }
  ]
}
```

## Layout

Each plugin under `plugins/<name>/` is a self-contained root that all platforms can load natively:

```text
plugins/<name>/
├── .claude-plugin/plugin.json        # Claude manifest (auto-discovers ./skills; points to ./claude/)
├── .antigravity-plugin/plugin.json   # Antigravity manifest (auto-discovers ./skills & ./rules)
├── package.json                      # Pi manifest (points to ./skills & ./pi/)
├── skills/                           # Portable Agent Skills (SKILL.md)
├── scripts/                          # Shared scripts
├── rules/                            # Always-on rules (Antigravity convention; shared with Pi/Claude)
├── claude/                           # Claude-only hooks, output-styles, scripts
└── pi/                               # Pi-only TypeScript extensions
```

## Develop & Validate

```bash
./scripts/validate.sh
```

Runs JSON checks, `terse` rule parity + hook smoke test, Pi manifest path checks, `agy plugin validate --strict`, `claude plugin validate`, and all plugin test suites.
