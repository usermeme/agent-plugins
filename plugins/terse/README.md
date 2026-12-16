# terse

Always-on style rules for Claude Code, Antigravity, and Pi:

- **Short replies.** Lead with the answer, no preamble or recap, usually under about 150
  words. Ask for an explanation or a write-up and you still get one.
- **No code comments unless you ask.** No new inline comments, docstrings or TODOs.
  Existing comments are kept, and updated when a change makes them wrong. Directives such
  as `// eslint-disable-next-line`, `# noqa` or `//go:build` are still written when needed.

The rules live in [`rules/AGENTS.md`](rules/AGENTS.md).

## Install

**Claude Code:**
```bash
claude plugin install terse --marketplace usermeme/agent-plugins
```

**Antigravity:**
```bash
agy plugin install ~/git/usermeme/agent-plugins/plugins/terse
```
Or load the whole repo via `~/.gemini/config/plugins.json`.

**Pi:**
```bash
pi install git:github.com/usermeme/agent-plugins#plugins/terse
```

## How it works per platform

- **Claude Code:** forces the output style in [`claude/output-styles/terse.md`](claude/output-styles/terse.md)
  (keeping default coding instructions via `keep-coding-instructions: true`) and injects
  [`rules/AGENTS.md`](rules/AGENTS.md) into subagents via a `SubagentStart` hook
  ([`claude/subagent-context.sh`](claude/subagent-context.sh), requires `jq`).
  Disable with `claude plugin disable terse@usermeme`.
- **Antigravity:** loads [`rules/AGENTS.md`](rules/AGENTS.md) automatically as an always-on
  plugin rule. Disable with `agy plugin disable terse`.
- **Pi:** [`pi/index.ts`](pi/index.ts) hooks `before_agent_start` and appends
  [`rules/AGENTS.md`](rules/AGENTS.md) to the system prompt.
