# agent-plugins

A personal multi-agent plugin & skills marketplace using each agent's native installation tools (no third-party CLI wrapper, no build step).

## Plugins

| Plugin | Claude Code | Antigravity | Pi | What it does |
|---|---|---|---|---|
| [`advising`](plugins/advising) | ✅ | ✅ | ✅ | Second-opinion protocol using an independent agent on the smartest available model. |
| [`dev`](plugins/dev) | ✅ | ✅ | ✅ | 8 engineering skills: `agentic-workflow`, `code-review`, `code-standards`, `debugging`, `git-hygiene`, `refactoring`, `sql-and-migrations`, `testing`. |
| [`worktree`](plugins/worktree) | ✅ | ✅ | ✅ | Bare git worktree management: `convert`, `clone`, `add`, `sync`, `cleanup`. |
| [`terse`](plugins/terse) | ✅ | ✅ | ✅ | Always-on concise style: short replies instead of essays, and no code comments unless you ask for them. |
| [`pr-review`](plugins/pr-review) | ✅ | ✅ | — | Automatic review loop for your own GitHub PRs: reviews each PR, sends findings to the session that opened it, and re-reviews every push until all threads are resolved. |

## Install

### Claude Code

In Claude Code:

```
/plugin marketplace add usermeme/agent-plugins
/plugin install <name>@usermeme
```

Or from a terminal:

```bash
claude plugin install dev --marketplace usermeme/agent-plugins
claude plugin install worktree --marketplace usermeme/agent-plugins
claude plugin install terse --marketplace usermeme/agent-plugins
claude plugin install pr-review --marketplace usermeme/agent-plugins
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
agy plugin install ~/git/usermeme/agent-plugins/plugins/dev
agy plugin install ~/git/usermeme/agent-plugins/plugins/worktree
agy plugin install ~/git/usermeme/agent-plugins/plugins/terse
agy plugin install ~/git/usermeme/agent-plugins/plugins/pr-review
```

Update with `git pull` in your clone (or re-run `agy plugin install`).

### Pi Agent

Install individual plugins directly from GitHub via subpath fragments:

```bash
pi install git:github.com/usermeme/agent-plugins#plugins/dev
pi install git:github.com/usermeme/agent-plugins#plugins/worktree
pi install git:github.com/usermeme/agent-plugins#plugins/terse
```

Or declare them in `~/.pi/agent/settings.json`:

```json
{
  "packages": [
    { "source": "git:github.com/usermeme/agent-plugins", "subpath": "plugins/dev" },
    { "source": "git:github.com/usermeme/agent-plugins", "subpath": "plugins/worktree" },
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
