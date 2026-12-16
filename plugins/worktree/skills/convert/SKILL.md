---
name: convert
description: Convert an existing git repository into a bare .git + sibling worktrees layout, preserving all untracked files and installing wt-add.sh. Use when migrating a normal repo to bare worktrees.
---

# Convert Repo to Bare Worktrees

`SCRIPTS` = this skill's directory + `/../../scripts`. Execute the bundled script directly — never run manual git renames.

```bash
"$SCRIPTS/convert-repo-to-worktree.sh" [repo-path]
```

- Requires a clean tracked tree (untracked files are fine).
- Preserves all untracked files (`.env`, local configs, `node_modules`) by moving the working tree into the primary worktree — nothing is deleted.
- Installs `wt-add.sh` and `.scripts/` into the wrapper root.

After conversion, read [`../../references/copy-and-devcontainer.md`](../../references/copy-and-devcontainer.md) to run the copy-list interview and (if the repo has a devcontainer) create `.devcontainer/devcontainer.override.json`.
