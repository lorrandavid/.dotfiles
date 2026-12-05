---
name: worktree-dependencies
description: Link and unlink node_modules (or another dependency directory) when you create or remove a git worktree, and change dependencies safely in a worktree. Use before EnterWorktree, `git worktree add`, `git worktree remove`, or an agent run with worktree isolation.
---

# Worktree dependencies

## Share dependencies

Link `node_modules` (or the equivalent dependency directory) from the original repo only when `package.json` and the lockfile are identical in both checkouts. If the task changes dependencies, install them in the worktree instead. A shared link would change the original repo's dependencies.

Linux and macOS (Bash):

```sh
ln -s "$ORIGINAL/node_modules" "$WORKTREE/node_modules"
```

Windows (PowerShell). Use a junction. A junction does not need administrator rights; a symbolic link needs administrator rights or Developer Mode.

```powershell
New-Item -ItemType Junction -Path "$Worktree\node_modules" -Target "$Original\node_modules"
```

For a monorepo, link each package's `node_modules` separately. Link the root `node_modules` and every workspace `node_modules` that exists in the original repo.

Use the repository's own package manager for any dependency change (add, remove, update, dedupe, or lockfile change). Find it from the `packageManager` or `devEngines.packageManager` pin and the committed lockfile. If they disagree, stop and report the conflict. Run `install --frozen-lockfile` only when the manifest and lockfile already describe the desired tree, and never in a worktree whose dependency directory is a link.

## Clean up

A recursive delete can follow a link and delete the original repo's dependencies. Remove links first, then the worktree.

1. Check for work you would lose: `git -C <worktree> status --short` and `git -C <worktree> log @{upstream}..` (or compare to the base branch). Report unmerged or uncommitted work to me. Do not discard it.
2. Remove each dependency link without following it:
   - Linux and macOS: `[ -L "$WORKTREE/node_modules" ] && rm "$WORKTREE/node_modules"`. Use `rm` without `-r` and without a trailing slash.
   - Windows: `cmd /c rmdir "$Worktree\node_modules"`. `rmdir` without `/s` removes only the junction. Do not use `Remove-Item -Recurse` on a junction.
3. Confirm that the original repo's `node_modules` is intact (for example, the directory still exists and is not empty).
4. Remove the worktree: `git worktree remove <worktree>`. Do not use `--force` unless I ask.
5. Run `git worktree prune` to remove stale records.
6. Delete the branch with `git branch -d <branch>` only after it is merged, or when I ask. Do not use `-D` unless I ask.
