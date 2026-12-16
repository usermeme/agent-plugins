---
name: add
description: Add a new sibling git worktree using wt-add.sh, setting relative gitdir pointers and copying configured local files (.env, devcontainer override). Use when creating a new worktree for a branch.
---

# Add Sibling Worktree

Run from the bare-worktree wrapper root (the folder containing `.git/` and `wt-add.sh`):

```bash
./wt-add.sh <branch-name> [base-branch]
```

1. Slugs slashes for the folder name (`feat/x` → `./feat-x`, branch stays `feat/x`).
2. Fetches `origin` (offline-safe), then checks out an existing local/remote branch or creates a new one off `base-branch` (`main`/`master` auto-detected).
3. Writes relative `gitdir` pointers for host/container portability.
4. Runs `.scripts/copy-worktree-files.sh` to copy everything listed in `.scripts/copy-list` from the base worktree.

Tips:
- Pull the base worktree first (`git -C main pull`) when starting fresh work.
- Run dev servers in sibling worktrees on separate ports.
- If `wt-add.sh` or `.scripts/` is missing, use the `worktree:sync` skill first.
