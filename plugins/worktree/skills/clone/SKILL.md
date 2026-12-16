---
name: clone
description: Clone a git repository into a bare .git + default-branch worktree layout with wt-add.sh and .scripts/ pre-installed. Use when cloning a repo as bare worktrees.
---

# Clone Repo as Bare Worktrees

`SCRIPTS` = this skill's directory + `/../../scripts`. Execute the bundled script directly.

```bash
"$SCRIPTS/clone-bare-repo.sh" <repo-url> [target-directory]
```

Clones bare into `<target>/.git`, creates the default-branch worktree, sets relative `gitdir` pointers, and installs `wt-add.sh` + `.scripts/`.

After cloning, read [`../../references/copy-and-devcontainer.md`](../../references/copy-and-devcontainer.md) to run the copy-list interview and (if the repo has a devcontainer) create `.devcontainer/devcontainer.override.json`.
