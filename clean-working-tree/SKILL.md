---
name: clean-working-tree
description: Clean all local git modifications in the current repository by using a temporary stash and optionally dropping the stash record immediately. Use when the user asks to clear current changes, reset dirty branches, discard local edits, or quickly return to a clean working tree.
---

# Clean Working Tree

## Purpose

Provide a fast, repeatable workflow to clear all local modifications in the current repository.

This skill supports two modes:

1. **Safe stash mode (default):** save current changes to stash and keep it.
2. **Hard clean mode:** save to stash, then immediately drop that stash record (changes are unrecoverable).

It also supports optional stash hygiene:

3. **Invalid stash cleanup:** remove stash entries whose message is exactly `.` or `del`.

## Preconditions

- Run only inside a git repository.
- Never run destructive commands without explicit user confirmation.
- Do not modify git config.

## Workflow

### 1) Inspect current repo state

Run:

```bash
git rev-parse --is-inside-work-tree
git status --short
git stash list
```

If not a git repo, stop and explain.

### 2) Confirm the user intent

Ask which mode to use:

- `safe-stash`: keep a recovery point in stash.
- `hard-clean`: stash then drop immediately (equivalent to "clear all edits permanently").

If user did not explicitly ask for permanent deletion, default to `safe-stash`.

Ask whether to clean invalid stash entries (`.` and `del`) in the same run.

- Default: do not delete old stashes unless explicitly requested.

### 3) Execute

Create a unique message:

```bash
cleanup-<branch>-<yyyyMMdd-HHmmss>
```

#### Mode A: safe-stash

```bash
git stash push -u -m "<message>"
git status --short
git stash list
```

#### Mode B: hard-clean

```bash
git stash push -u -m "<message>"
git stash drop stash@{0}
git status --short
git stash list
```

Notes:
- Use `-u` to include untracked files.
- If `git stash push` returns "No local changes to save", report no-op and stop.

### 4) Report result

Return:
- branch name
- mode used
- whether changes were fully cleared
- stash entry kept or deleted

### 5) Optional: remove invalid stash entries

This step is destructive. Only run when user explicitly requests it.

Definition of invalid stash message:

- stash subject ends with `: .`
- stash subject ends with `: del`

#### 5.1 Preview candidates

```bash
git stash list --format="%gd|%gs"
```

Filter entries where `%gs` matches `:\s*(\.|del)$`.

#### 5.2 Delete safely by original index order

Delete from larger index to smaller index to avoid index shift issues.

PowerShell example:

```powershell
$targets = git stash list --format="%gd|%gs" |
  ForEach-Object {
    $parts = $_ -split "\|", 2
    if ($parts.Count -eq 2 -and ($parts[1].Trim() -match ':\s*(\.|del)$')) { $parts[0] }
  } |
  ForEach-Object {
    if ($_ -match 'stash@\{(\d+)\}') {
      [pscustomobject]@{ Ref = $_; Idx = [int]$matches[1] }
    }
  } |
  Sort-Object Idx -Descending

foreach ($t in $targets) {
  git stash drop $t.Ref
}

git stash list
```

If no targets found, report no-op.

## Quick command reference

- Keep stash:

```bash
git stash push -u -m "cleanup-<branch>-<timestamp>"
```

- Permanent clear (stash then delete latest stash):

```bash
git stash push -u -m "cleanup-<branch>-<timestamp>" && git stash drop stash@{0}
```

- Remove invalid old stashes (`.` / `del`, PowerShell):

```powershell
$targets = git stash list --format="%gd|%gs" |
  ForEach-Object {
    $parts = $_ -split "\|", 2
    if ($parts.Count -eq 2 -and ($parts[1].Trim() -match ':\s*(\.|del)$')) { $parts[0] }
  } |
  ForEach-Object {
    if ($_ -match 'stash@\{(\d+)\}') {
      [pscustomobject]@{ Ref = $_; Idx = [int]$matches[1] }
    }
  } |
  Sort-Object Idx -Descending
foreach ($t in $targets) { git stash drop $t.Ref }
```
