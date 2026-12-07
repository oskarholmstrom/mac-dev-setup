#!/usr/bin/env bash
#
# adapt-this-mac.sh — bring a Mac you ALREADY use up to parity with this repo.
# It reuses setup.sh's phase functions and:
#
#   • backs up everything it touches first (timestamped, fully reversible)
#   • ADOPTS apps you installed by hand (drag-to-Applications, JetBrains Toolbox,
#     direct download) into Homebrew instead of redownloading them
#   • installs the missing apps/CLI, VS Code extensions, shell + configs, languages
#   • SKIPS the two intrusive phases:
#       - git/SSH        → would repoint ~/.ssh/config at the 1Password agent and
#                          could break working GitHub auth
#       - macOS defaults → rewrites Finder/Dock/keyboard prefs and restarts the UI
#
# Usage:
#   ./adapt-this-mac.sh                     # conservative: never overwrites existing configs
#   ./adapt-this-mac.sh --sync              # exact parity: syncs all repo-managed dotfiles,
#                                           # zshrc block, and Claude/Codex/Antigravity/Rex configs
#                                           # (full backup taken first in ~/mac-setup-backup-*)
#   ./adapt-this-mac.sh --sync --with-defaults  # also applies macos-defaults.sh
# Re-run:  safe — already-done steps skip.
#

set -uo pipefail
HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"

SYNC_CONFIGS=0
APPLY_DEFAULTS=0
for arg in "$@"; do
  case "$arg" in
    --sync)          SYNC_CONFIGS=1 ;;
    --with-defaults) APPLY_DEFAULTS=1 ;;
    -h|--help)
      sed -n '3,22p' "$0" | sed 's/^# \{0,1\}//'
      exit 0
      ;;
    *)
      echo "Unknown option: $arg (use --sync, --with-defaults, or --help)" >&2
      exit 1
      ;;
  esac
done
export SYNC_CONFIGS

# Load helpers + phase functions from setup.sh WITHOUT running its main().
# (setup.sh enables `set -euo pipefail`; relax -e afterward so a single failed
#  cask — e.g. an app you already installed outside brew — won't abort the adapt.)
source "$HERE/setup.sh"
set +e

if [ "$SYNC_CONFIGS" = "1" ]; then
  echo "${BOLD}Sync this Mac to exact parity with mac-dev-setup${NC}"
else
  echo "${BOLD}Adapt this Mac to the setup repo${NC}"
fi
echo "================================="
echo ""

# ─── Backups (so everything here is reversible) ────────────────────
BK="$HOME/mac-setup-backup-$(date +%Y%m%d-%H%M%S)"
mkdir -p "$BK"
info "Backing up current state to: $BK"
cp ~/.zshrc      "$BK/zshrc"      2>/dev/null && success "saved ~/.zshrc"
cp ~/.gitconfig  "$BK/gitconfig"  2>/dev/null
cp ~/.ssh/config "$BK/ssh_config" 2>/dev/null
git config --global --list > "$BK/gitconfig.list" 2>/dev/null
if brew bundle dump --describe --force --file="$BK/Brewfile.before" 2>/dev/null; then
  success "snapshotted current Homebrew state -> $BK/Brewfile.before"
fi
for d in com.apple.finder com.apple.dock NSGlobalDomain com.apple.screencapture com.superlogical.rex; do
  defaults export "$d" "$BK/defaults.$d.plist" 2>/dev/null
done
cp -R ~/.config/mise "$BK/mise" 2>/dev/null
cp -R ~/.config/zed  "$BK/zed"  2>/dev/null
cp -R ~/.config/rex  "$BK/rex"  2>/dev/null && success "saved Rex config"
cp ~/.config/starship.toml "$BK/starship.toml" 2>/dev/null
cp ~/.config/cli-tools.tsv "$BK/cli-tools.tsv" 2>/dev/null
cp ~/.config/git/ignore    "$BK/git.ignore"    2>/dev/null
cp "$HOME/Library/Application Support/com.superlogical.rex/Shortcuts/shortcuts.json" \
   "$BK/rex.shortcuts.json" 2>/dev/null
cp ~/.gemini/config/hooks.json      "$BK/gemini.hooks.json" 2>/dev/null
cp ~/.gemini/config/mcp_config.json "$BK/gemini.mcp_config.json" 2>/dev/null
cp ~/.claude/settings.json          "$BK/claude.settings.json" 2>/dev/null
cp ~/.claude/CLAUDE.md              "$BK/claude.CLAUDE.md" 2>/dev/null
cp ~/.codex/config.toml             "$BK/codex.config.toml" 2>/dev/null
cp "$HOME/Library/Application Support/com.mitchellh.ghostty/config" \
   "$BK/ghostty.appsupport.config" 2>/dev/null && success "saved Ghostty config"
dscl . -read "/Users/$USER" UserShell > "$BK/login-shell.txt" 2>/dev/null
success "Backups complete in $BK"
warn  "To revert the shell config:  cp $BK/zshrc ~/.zshrc"
echo ""

# ─── Adopt hand-installed apps into Homebrew ───────────────────────
# An app you dragged into /Applications isn't brew-managed, so `brew bundle`
# treats it as missing and redownloads it (or fails on the existing bundle).
# `--adopt` hands the existing app to brew instead — no download, no duplicate.
adopt_unmanaged_casks() {
  info "Checking for hand-installed apps that Homebrew could manage…"
  local managed cask apps app found=0
  local lost=()   # apps a failed adopt deleted and we could not restore

  managed="$(brew list --cask -1 2>/dev/null)"

  # Cask tokens declared in the Brewfile, e.g.  cask "datagrip"
  while IFS= read -r cask; do
    [ -z "$cask" ] && continue
    grep -qx "$cask" <<<"$managed" && continue      # already brew-managed

    # The .app names this cask installs (a cask can ship more than one).
    apps="$(brew info --cask --json=v2 "$cask" 2>/dev/null \
            | jq -r '.casks[0].artifacts[]? | .app[]? | select(type == "string")')"
    [ -z "$apps" ] && continue

    while IFS= read -r app; do
      [ -z "$app" ] && continue
      if [ -d "/Applications/$app" ]; then
        info "adopting $app -> cask '$cask'"
        if brew install --cask --adopt "$cask"; then
          success "adopted $cask"
          found=$((found + 1))
        elif [ -d "/Applications/$app" ]; then
          warn "could not adopt $cask — app left untouched"
        else
          # `--adopt` is not atomic: brew moves the app into the Caskroom before
          # it links the cask's other artifacts, and if a later artifact fails it
          # purges that staging dir — taking your only copy with it. (Hit with
          # obsidian, whose shipped build lacked the 'obsidian-cli' symlink target
          # the cask expected: /Applications/Obsidian.app was already gone by then.)
          # A plain install re-downloads and restores the app; user data lives in
          # ~/Library and is untouched either way.
          err "adopt of '$cask' DELETED /Applications/$app — restoring…"
          if brew install --cask --force "$cask"; then
            success "restored $app via a clean install of $cask"
            found=$((found + 1))
          else
            err "could NOT restore $app — reinstall it manually:"
            err "    brew install --cask $cask"
            lost+=("$app (cask: $cask)")
          fi
        fi
        break
      fi
    done <<<"$apps"
  done < <(grep -E '^[[:space:]]*cask "' "$HERE/Brewfile" | sed -E 's/^[[:space:]]*cask "([^"]+)".*/\1/')

  if [ "$found" -eq 0 ]; then
    success "nothing to adopt — every Brewfile cask is either managed or absent"
  else
    success "adopted $found app(s) into Homebrew"
  fi

  # Loud, repeated at the end — a deleted app scrolls off screen fast when the
  # Brewfile phase dumps a few hundred lines right after it.
  if [ ${#lost[@]} -gt 0 ]; then
    echo ""
    err "${BOLD}ATTENTION: ${#lost[@]} app(s) were removed and could not be restored:${NC}"
    for app in "${lost[@]}"; do err "  • $app"; done
    err "Their data in ~/Library is intact — reinstalling brings them back."
    echo ""
  fi
}

if command -v jq &>/dev/null; then
  adopt_unmanaged_casks
else
  warn "jq not installed yet — skipping adoption. Re-run this script after the"
  warn "Brewfile phase (which installs jq) to adopt hand-installed apps."
fi
echo ""

# ─── Additive phases (reused from setup.sh, in dependency order) ───

# Casks to leave out on THIS machine. Adoption above already handles "I have it
# but brew doesn't know" — this knob is only for "don't want it here at all".
# The repo Brewfile is left untouched; a fresh machine still gets everything.
ADAPT_SKIP_CASKS=()

ADAPT_BREWFILE="$BK/Brewfile.adapt"
if [ ${#ADAPT_SKIP_CASKS[@]} -gt 0 ]; then
  skip_re="$(IFS='|'; echo "${ADAPT_SKIP_CASKS[*]}")"
  grep -Ev "^[[:space:]]*cask \"(${skip_re})\"" "$HERE/Brewfile" > "$ADAPT_BREWFILE"
  info "Trimmed Brewfile (skipping ${#ADAPT_SKIP_CASKS[@]} cask(s)): $ADAPT_BREWFILE"
else
  cp "$HERE/Brewfile" "$ADAPT_BREWFILE"
fi

phase_2_apps "$ADAPT_BREWFILE"  # CLI tools, casks, and the `mas` App Store apps
                                # (those need an App Store login — see below)
phase_2_5_vscode_extensions  # extensions from vscode-extensions.txt
phase_3_shell                # appends the managed ~/.zshrc block + deploys configs
                             # (deploy_config never clobbers a config you already have)
install_gh_extensions        # gh-dash (safe even though phase_4_git_ssh is skipped)
phase_5_languages            # mise install (node, go, golangci-lint) + Python/tools via uv
phase_9_ai_agents            # Claude, Codex, Antigravity configs, plugins, MCPs, transcript backup
phase_9_5_rex                # Rex init.lua, shortcuts, look & feel, agy-resume hook, terminfo, skill setup

if [ "$APPLY_DEFAULTS" = "1" ]; then
  phase_7_macos_defaults
fi

# ─── Config drift notice / skipped phases ──────────────────────────
echo ""
if [ "$SYNC_CONFIGS" = "1" ]; then
  success "All repo-managed dotfiles, shell block, and Rex/Claude/Codex/Antigravity configs synced (backup in $BK)."
else
  info "Configs already on this machine were left as-is (pass --sync to overwrite with repo copies). Check drift with:"
  echo "    diff -u $HERE/config/rex/init.lua         ~/.config/rex/init.lua"
  echo "    diff -u $HERE/config/rex/shortcuts.json   \"\$HOME/Library/Application Support/com.superlogical.rex/Shortcuts/shortcuts.json\""
  echo "    diff -u $HERE/config/claude/CLAUDE.md     ~/.claude/CLAUDE.md"
  echo "    diff -u $HERE/config/codex/config.toml    ~/.codex/config.toml"
  echo "    diff -u $HERE/config/gemini/mcp_config.json ~/.gemini/config/mcp_config.json"
  echo "    diff -u $HERE/config/zed/settings.json    ~/.config/zed/settings.json"
  echo "    diff -u $HERE/config/mise/config.toml     ~/.config/mise/config.toml"
  echo "    diff -u $HERE/config/git/ignore           ~/.config/git/ignore"
  echo "    diff -u $HERE/config/cli-tools.tsv        ~/.config/cli-tools.tsv"
  echo "    diff -u $HERE/config/ghostty/config       \"\$HOME/Library/Application Support/com.mitchellh.ghostty/config\""
fi

# ─── Deliberately NOT run here ─────────────────────────────────────
echo ""
warn "Skipped on purpose — run manually only if you want them on THIS machine:"
warn "  • git/SSH     : setup.sh phase_4 — set up the 1Password SSH agent FIRST,"
warn "                  or it will break your current GitHub SSH."
if [ "$APPLY_DEFAULTS" != "1" ]; then
  warn "  • macOS prefs : preview ->  sed 's/^defaults write/echo &/' macos-defaults.sh | bash"
  warn "                  apply   ->  bash macos-defaults.sh   (or pass --with-defaults)"
fi
echo ""
warn "If the 'mas' (App Store) entries failed: sign into the App Store app, then"
warn "  brew bundle --file=\"$HERE/Brewfile\""
echo ""
success "Done. Open a NEW terminal, then run ./verify.sh."
