# Mac setup

My personal macOS dev-machine bootstrap: Homebrew packages, dotfiles (zsh,
Rex, Ghostty, Starship, Zed, mise), macOS defaults, and a verifier. A sketch — meant
to be read and edited, not run blindly on someone else's machine.

## Quick start

```bash
git clone git@github.com:oskarholmstrom/mac-dev-setup.git
cd mac-dev-setup

./setup.sh        # FRESH machine: walks through phases, pauses for manual steps
./verify.sh       # confirm everything's in place
```

The scripts are committed executable — no `chmod +x` needed.

On a Mac you already use, run `./adapt-this-mac.sh` instead — see below.

## Files

| File                    | What it does                                              |
|-------------------------|-----------------------------------------------------------|
| `Brewfile`              | Declarative list of all Homebrew packages, casks, and App Store apps |
| `setup.sh`              | Orchestrator — runs phases, pauses for manual steps       |
| `macos-defaults.sh`     | macOS preferences (Finder, Dock, keyboard, etc.)          |
| `verify.sh`             | Post-install check — prints ✓/✗ for each thing            |
| `adapt-this-mac.sh`     | Safely bring your *current* (already-configured) Mac to parity |
| `vscode-extensions.txt` | VS Code extension list — replayed by `setup.sh` phase 2.5 |
| `config/`               | Starter dotfiles (rex, ghostty, starship, mise, zed) — copied in |
| `config/rex/`           | Rex `init.lua` (`resume.trust.agy`) + OSC 7577 Antigravity resume hook |
| `config/gemini/`        | Antigravity `rex-resume` hook snippet merged into `~/.gemini/config/hooks.json` |
| `config/cli-tools.tsv`  | CLI cheat-sheet behind the `tools` command (name/what/example) |
| `config/claude/`        | Claude Code transcript-backup script (scheduled via launchd) |
| `config/git/ignore`     | Global gitignore wired via `core.excludesfile`            |
| `karabiner/`            | "Hold ⌘Q to quit" rule — copied in, enabled in the app    |

`setup.sh` is **idempotent** — safe to re-run if a phase fails. Fix the issue and run it again from the top; phases that already completed will skip.

## Adapting your current (already-configured) Mac

`setup.sh` is meant for a *fresh* machine. Do **not** run it top-to-bottom on a Mac
you already use — phase 4 (git/SSH) would repoint `~/.ssh/config` at the 1Password
agent and break working auth, and phase 7 rewrites system prefs.

Use `adapt-this-mac.sh` instead:

```bash
./adapt-this-mac.sh   # backs up your dotfiles + defaults, adopts hand-installed
                      # apps into brew, then runs only the additive phases
```

It reuses `setup.sh`'s phase functions, snapshots everything it touches into
`~/mac-setup-backup-<timestamp>/` first (zshrc, gitconfig, ssh config, mise, Zed,
Rex, Antigravity hooks, Claude settings, Ghostty, login shell, a `brew bundle dump`,
and the macOS defaults domains), then:

- **adopts** apps you installed by hand — anything in `/Applications` that matches
  a Brewfile cask is handed to Homebrew with `brew install --cask --adopt`, so it's
  managed from then on without a redownload. `--adopt` is *not* atomic: brew moves
  the app into the Caskroom before linking the cask's other artifacts, so a failure
  partway through can delete the app. The script detects that and reinstalls the
  cask to restore it, shouting at the end about anything it couldn't bring back
  (app data lives in `~/Library` and survives regardless);
- installs the missing apps/CLI, VS Code extensions, shell + configs, `gh-dash`,
  languages, agent CLIs, and Rex config/terminfo/hooks (`phase_9_5_rex`);
- **never clobbers a config you already have** — `deploy_config` skips existing
  files, and the script prints `diff` commands so you can review the drift yourself;
- deliberately **skips** git/SSH and macOS defaults (it prints how to run those by hand).

Everything is reversible from the backup dir.

## Mac App Store apps

The Brewfile declares App Store apps via `mas`:

```ruby
mas "Amphetamine", id: 937984704
mas "Xcode",       id: 497799835
```

These **fail unless you're signed into the App Store first**, and that sign-in
doesn't happen until phase 6. On a fresh machine, expect them to error in phase 2
and re-run `brew bundle --file=./Brewfile` after signing in. Find an app's ID with
`mas search <name>`; dump everything you have with `mas list`.

Xcode is ~10 GB and slow to install — comment it out if the CLI tools from phase 1
are all you need.

## Before you run it

A few things to verify or customize:

1. **Cask names** — `conductor`, `cmux`, `tuna`, `codex`, `datagrip`, `linear`,
   `notion`, and `screen-studio` are all in central `homebrew/cask` (checked against
   the live API), so no custom tap is needed beyond `hashicorp/tap` for Terraform.
   If a `brew bundle` run ever fails on one cask, run `brew update` first (a stale
   Homebrew can crash on the cask API), then re-run.
2. **Editor extensions** — VS Code's are captured in `vscode-extensions.txt` and replayed automatically. For Zed, prefer `auto_install_extensions` in `~/.config/zed/settings.json` plus account sign-in for settings sync.
3. **Dotfiles** — the managed block in `~/.zshrc` (between the `# >>> mac-setup managed >>>`
   markers) is the only part of your shell config this repo owns. It's written once
   and never rewritten, so edits there need to go into `phase_3_shell` in `setup.sh`
   to survive a fresh machine.
4. **`~/pkm`** — the managed block defines `j`/`jw`/`jm`/`t`/`tl` aliases pointing at
   `~/pkm/bin`. That repo isn't installed here; clone it separately or the aliases
   are inert.
5. **Slack workspace, 1Password account, license keys** — manual sign-ins after install.

## Pattern

Every phase is shaped like:

```bash
phase_N_name() {
  if <thing already done>; then
    success "already done"
  else
    <do the thing>
  fi
}
```

So you can comment out phases, reorder them, or run individual phases by editing `main()`. It's a starting point, not a fixed recipe.

## What's deliberately not automated

- Accessibility permissions (Apple makes these manual on purpose)
- App license keys (paste them yourself; store in 1Password)
- App preferences/themes (use each app's own sync feature)
- iCloud sign-in (personal decision per machine)
- Claude Code's own settings beyond a couple of defaults — model, theme, effort,
  and plugins are per-machine choices that Claude writes itself
- `~/.claude/skills/` — personal skills live with the projects they serve

## Adding things over time

When you set up something new and want to keep it for next time, add it to the relevant file:

- New CLI tool → `Brewfile` (and a row in `config/cli-tools.tsv`)
- New GUI app → `Brewfile` as a `cask`, or `mas` if it's App Store–only
- New global toolchain version → `config/mise/config.toml`
- New shell config → the heredoc block in `phase_3_shell` of `setup.sh`
- New npm-global agent CLI → the `npm_globals` list in `phase_9_ai_agents`
- New macOS tweak → `macos-defaults.sh`
- New check → `verify.sh`

Commit to git after each change. Future-you will be grateful.
