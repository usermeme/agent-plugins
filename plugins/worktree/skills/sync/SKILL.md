---
name: sync
description: Refresh installed wt-add.sh and .scripts/ in a bare-worktree wrapper, update .scripts/copy-list patterns, or configure devcontainer.override.json. Use when updating worktree scripts or changing which files new worktrees copy.
---

# Sync Worktree Scripts & Copy Config

`SCRIPTS` = this skill's directory + `/../../scripts`.

## Refresh installed scripts

Updates `wt-add.sh` and `.scripts/copy-worktree-files.sh` in a wrapper root while preserving the existing `.scripts/copy-list`:

```bash
"$SCRIPTS/install-wt-scripts.sh" <wrapper-root>
```

## Edit `.scripts/copy-list` or devcontainer override

Read [`../../references/copy-and-devcontainer.md`](../../references/copy-and-devcontainer.md) for the `.scripts/copy-list` format, candidate-detection interview, and `usermeme/devcontainer-features` setup.
