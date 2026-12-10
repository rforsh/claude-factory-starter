# CC-5 hand-off, what a platform team locks

This factory is built for one team in one repository. Each stage profile is a settings file the repository owns, so the person who owns the repository can loosen it. CC-5 starts where that stops. A platform team puts the rules that must hold for everyone in a layer above the repository, and no stage profile can loosen it.

The layer is managed settings. The keys below are the ones this factory depends on. Confirm each name against the current settings reference at code.claude.com before you roll them out, because key names change between releases.

## Keys to lock

| Key | Value to lock | Why the factory needs it |
|---|---|---|
| `sandbox.enabled` | `true` | Every stage profile sets it, and a managed value means no profile can turn it off. |
| `sandbox.allowUnsandboxedCommands` | `false` | Removes the retry outside the sandbox that a model could use after a command is blocked. |
| `sandbox.network.allowedDomains` | the hosts every stage may reach, as a ceiling | A stage profile can narrow it. None can widen it. The builder's package hosts sit inside it. |
| `sandbox.filesystem.denyRead` | `~/.ssh`, `~/.aws`, `~/.config/gh` | Credentials stay out of reach of any stage, whatever the profile says. |
| `permissions.deny` | `Bash(git push *)`, `Bash(git * push *)`, `Bash(gh pr merge *)`, `Read(./.env)`, `Read(./.env.*)` | The hard rules from step 2.5, held for every session on the machine. |
| `allowManagedPermissionRulesOnly` | `true` | Stops a repository's own settings from adding allow rules that the platform team did not approve. |
| `allowManagedHooksOnly` | `true` | Only managed hooks run, so the orchestrator's guard hook cannot be swapped for a weaker one. |

## What stays in the repository

- The per-stage profiles, `stages/*.json`. They are narrower than the managed layer and differ by stage.
- The routing table, `stages/routing.json`, and the protected paths, `stages/protected-paths.txt`.
- The scripts. A platform team does not own `factory/bin`. It owns the ceiling the scripts run under.

## Keys for the API key

`ANTHROPIC_API_KEY` stays in the environment of whoever runs the factory. At platform scale the key moves out of a person's shell. The platform team issues a key per run or per team and rotates it, so a leaked key has a short life and a known owner. CC-5 covers how. This repository never stores a key, and nothing here changes when the key moves.

## What CC-5 adds that this repository does not have

- Disposable machines for each run, so a stage that escapes its sandbox still lands in a box that is thrown away.
- A key minted and revoked for each run.
- A third command tier for the factory itself, when the scripts also run inside a sandbox.
- Scoring and replay of runs, so cost per job becomes a trend and not a number you read once.
