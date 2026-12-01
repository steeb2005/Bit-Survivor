# Bit Survivor — Agent Instructions

## Git restrictions (mandatory)

Do **NOT** run any git commands that read from, write to, or modify the repository. Specifically:

- `git push`
- `git pull`
- `git commit`
- `git add`
- `git reset`
- `git checkout` / `git switch`
- `git merge`
- `git rebase`
- `git clone`
- `git fetch`
- `git stash`
- `git branch`
- `git tag`
- `git remote`
- `git init`
- Any `git` invocation via shell tools (e.g. `git ...`, `git -c ...`)

If you need to inspect repository state, read files directly using the read tool. Do not use `git log`, `git diff`, `git status`, or `git show`.

## Why

This project is managed externally. All repository changes are applied through the harness, not by the coding agent. Running git commands can corrupt the working tree or diverge from the intended change set.

## Exceptions

None. If a task appears to require git, stop and ask the user instead.
