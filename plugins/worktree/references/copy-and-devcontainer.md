# Copy-list & Devcontainer Setup

## 1. Per-repo copy config — `.scripts/copy-list`

`wt-add.sh` copies only what `.scripts/copy-list` lists (the installed default is `.env`, `.env.*`, and `./.devcontainer/devcontainer.override.json`). One entry per line:

```text
# Name patterns match recursively by file name:
.env
.env.*
staging.json
# "./" prefix = one exact file, relative to the worktree root:
./config/prod.json
```

Blank lines and `#` comments are ignored; `node_modules/` and `.git/` are always excluded.

### Copy-list interview — run after convert or clone

1. Detect candidates (untracked-but-ignored files in the base worktree):
   ```bash
   git -C <base-worktree> ls-files --others --ignored --exclude-standard --directory | grep -v '/$'
   ```
2. Ask the user (multi-select) which detected files/patterns new worktrees should receive, with `.env` / `.env.*` as the recommended default.
3. Write the chosen patterns to `.scripts/copy-list`, keeping the format comment header. If the repo has a devcontainer, keep `./.devcontainer/devcontainer.override.json` in the list.

## 2. Devcontainer integration — `usermeme/devcontainer-features`

When a repo has a devcontainer, create `<base-worktree>/.devcontainer/devcontainer.override.json` once, and `wt-add.sh` propagates it to every new worktree via `.scripts/copy-list`.

1. Start from the repo's `devcontainer.json` settings so nothing is lost, then set `workspaceFolder` / `workspaceMount` and add `ghcr.io/usermeme/devcontainer-features/worktree:1`:

   ```json
   {
     "workspaceFolder": "/workspaces/${localWorkspaceFolderBasename}",
     "workspaceMount": "source=${localWorkspaceFolder},target=/workspaces/${localWorkspaceFolderBasename},type=bind,consistency=cached",
     "features": {
       "ghcr.io/usermeme/devcontainer-features/worktree:1": {}
     }
   }
   ```

   - Remove any manual `target=/workspaces/.git` mounts (the feature provides it).
   - If the config has no `image` / `build` / `dockerComposeFile`, add a fallback such as `"image": "mcr.microsoft.com/devcontainers/javascript-node:24"`.
2. Ensure `./.devcontainer/devcontainer.override.json` is in `.scripts/copy-list`.
3. Keep it untracked — `install-wt-scripts.sh` adds it to `.git/info/exclude`.

Feature options (`safeDirectory`, `setupNx` — both `true` by default). Other features from `usermeme/devcontainer-features` (`dotfiles`, `pnpm`, `yarn`, `antigravity`, `neovim`, `node-modules-volume`) can also be added here.

## 3. Invariants

- **Relative gitdir pointers** (`../.git/worktrees/...` / `../../../<dir>/.git`) keep worktrees portable across host, Docker, and devcontainers.
- **Local overrides stay untracked**: never commit `.devcontainer/devcontainer.override.json` or copied config files (see the `git-hygiene` skill).
- **One worktree per branch** — enforced by git.
