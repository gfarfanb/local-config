# local-config

Personal configuration files, kept in one repo. Currently only Pi configs are managed.

## Setup

Git hooks are not cloned with a repo, so enable them once per clone:

```bash
./install
```

On Windows (e.g. Git Bash/PowerShell):

```powershell
./install.ps1
```

This sets `core.hooksPath=hooks`, so every commit runs `hooks/post-commit`.

## How sync works

After each commit, `hooks/post-commit` runs:

- `sync-all` (Linux/macOS/Git Bash) or `sync-all.ps1` (Windows)
- which calls `pi/sync-pi` / `pi/sync-pi.ps1`

Sync copies files from this repo (source of truth) to their runtime locations:

| Source | Destination |
|---|---|
| `pi/agents/` | `~/.pi/agent/agents/` |
| `pi/skills/` | `~/.pi/agent/skills/` |
| `pi/extensions/` | `~/.pi/agent/extensions/` |
| `pi/prompts/` | `~/.pi/agent/prompts/` |

Rules:

- Missing source directories are skipped.
- Only changed or new files are copied; matching destination files are overwritten.
- Extra files already in the destination are left untouched.
- Override the destination root with `PI_AGENT_DIR` if needed.

You can also run `./sync-all` / `.\sync-all.ps1` manually at any time. Pass `-v`/`--verbose` to list changed and unchanged files as they sync.
