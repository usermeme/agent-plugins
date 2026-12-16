---
name: cleanup
description: Safely remove a sibling git worktree, prune stale git worktree references, and delete its merged local branch. Use when cleaning up or deleting a git worktree.
---

# Cleanup Git Worktree

1. Confirm the worktree has no un-pushed or uncommitted work before deleting:
   ```bash
   git -C <dir-name> status
   git -C <dir-name> log @{u}..HEAD --oneline 2>/dev/null || true
   ```
   If anything is uncommitted or un-pushed, stop and confirm with the user first.
2. Remove the worktree, prune stale metadata, and delete the local branch if merged (run from the wrapper root):
   ```bash
   git worktree remove --force <dir-name>   # --force needed: copied .env files count as untracked
   git worktree prune
   git branch -d <branch-name>
   ```
