#!/usr/bin/env bash
#
# verify.sh — Check that everything from the setup is in place.
# Run after setup.sh; prints OK/missing for each thing.
#

# Don't set -e — we want to keep going even when checks fail

GREEN=$'\033[0;32m'
RED=$'\033[0;31m'
YELLOW=$'\033[1;33m'
NC=$'\033[0m'

check_cmd() {
  if command -v "$1" &>/dev/null; then
    printf "${GREEN}✓${NC} %-12s %s\n" "$1" "$(command -v "$1")"
  else
    printf "${RED}✗${NC} %-12s ${RED}missing${NC}\n" "$1"
  fi
}

check_app() {
  local name="$1"
  if [ -d "/Applications/$name.app" ] || [ -d "$HOME/Applications/$name.app" ]; then
    printf "${GREEN}✓${NC} %s.app\n" "$name"
  else
    printf "${RED}✗${NC} %s.app ${RED}missing${NC}\n" "$name"
  fi
}

echo "═══ CLI tools ═══"
check_cmd brew
check_cmd git
check_cmd gh
check_cmd mise
check_cmd uv
check_cmd rg
check_cmd fd
check_cmd bat
check_cmd eza
check_cmd fzf
check_cmd jq
check_cmd yq
check_cmd jless
check_cmd starship
check_cmd direnv
check_cmd delta
check_cmd dust
check_cmd duf
check_cmd procs
check_cmd sd
check_cmd hyperfine
check_cmd tokei
check_cmd yazi
check_cmd mas
check_cmd aws
check_cmd gcloud
check_cmd terraform
check_cmd psql          # from keg-only libpq — proves the PATH export is live
check_cmd pgcli
check_cmd pdftotext     # poppler
check_cmd dot           # graphviz
check_cmd ffmpeg
check_cmd pandoc
check_cmd create-dmg
check_cmd modal
if gh extension list 2>/dev/null | grep -q "dlvhdr/gh-dash"; then
  printf "${GREEN}✓${NC} %-12s installed\n" "gh-dash"
else
  printf "${RED}✗${NC} %-12s ${RED}missing${NC}\n" "gh-dash"
fi

echo ""
echo "═══ Languages ═══"
check_cmd node
check_cmd npm
check_cmd pnpm
check_cmd go
check_cmd golangci-lint
check_cmd python3

echo ""
echo "═══ AI agent CLIs ═══"
check_cmd claude       # Claude Code
check_cmd agy          # Antigravity CLI
check_cmd pi           # Pi coding agent (npm global under mise's Node)
check_cmd codex        # CLI-only cask — no .app to check for

echo ""
echo "═══ Apps ═══"
check_app "Rex"
check_app "Zed"
check_app "Visual Studio Code"
check_app "Ghostty"
check_app "cmux"
check_app "Conductor"
check_app "Google Chrome"
check_app "Firefox"
check_app "OrbStack"
check_app "TablePlus"
check_app "DataGrip"
check_app "Bruno"
check_app "1Password"
check_cmd op            # 1Password CLI is a binary, not an .app bundle
check_app "Rectangle"
check_app "Tuna"        # app launcher (swap to Raycast if you change your mind)
check_app "Slack"
check_app "Linear"
check_app "Notion"
check_app "Screen Studio"

echo ""
echo "═══ Mac App Store apps ═══"
check_app "Amphetamine"
check_app "Xcode"

echo ""
echo "═══ Git config ═══"
NAME="$(git config --global user.name || echo)"
EMAIL="$(git config --global user.email || echo)"
SIGNKEY="$(git config --global user.signingkey || echo)"
GPGFMT="$(git config --global gpg.format || echo)"
[ -n "$NAME" ]  && printf "${GREEN}✓${NC} name:        %s\n" "$NAME"   || printf "${RED}✗${NC} name not set\n"
[ -n "$EMAIL" ] && printf "${GREEN}✓${NC} email:       %s\n" "$EMAIL" || printf "${RED}✗${NC} email not set\n"
[ "$GPGFMT" = "ssh" ] && printf "${GREEN}✓${NC} gpg.format:  ssh\n" || printf "${YELLOW}?${NC} gpg.format not 'ssh' (signing won't work)\n"
[ -n "$SIGNKEY" ] && printf "${GREEN}✓${NC} signingkey:  %s\n" "$SIGNKEY" || printf "${YELLOW}?${NC} no signingkey set\n"

# allowed_signers — GitHub shows commits Verified without it, but local
# `git log --show-signature` says "No principal matched" until it's set.
SIGNERS="$(git config --global gpg.ssh.allowedsignersfile || echo)"
if [ -n "$SIGNERS" ] && [ -f "${SIGNERS/#\~/$HOME}" ]; then
  printf "${GREEN}✓${NC} allowedsigners: %s\n" "$SIGNERS"
else
  printf "${YELLOW}?${NC} gpg.ssh.allowedsignersfile unset or missing — local signature verification will fail\n"
fi

echo ""
echo "═══ SSH (1Password agent) ═══"
# Check 1Password agent socket is configured in ~/.ssh/config
if grep -q "1password" ~/.ssh/config 2>/dev/null; then
  printf "${GREEN}✓${NC} ~/.ssh/config points at 1Password agent\n"
else
  printf "${RED}✗${NC} ~/.ssh/config doesn't reference 1Password\n"
fi

# Check the agent socket actually exists (1Password is running and SSH agent is enabled)
SOCK="$HOME/Library/Group Containers/2BUA8C4S2C.com.1password/t/agent.sock"
if [ -S "$SOCK" ]; then
  printf "${GREEN}✓${NC} 1Password agent socket exists\n"
else
  printf "${RED}✗${NC} 1Password agent socket missing — is 1Password running with SSH agent enabled?\n"
fi

# Check ssh-add can see keys via the agent
if SSH_AUTH_SOCK="$SOCK" ssh-add -l &>/dev/null; then
  KEY_COUNT="$(SSH_AUTH_SOCK="$SOCK" ssh-add -l | wc -l | tr -d ' ')"
  printf "${GREEN}✓${NC} %s SSH key(s) loaded in 1Password agent\n" "$KEY_COUNT"
else
  printf "${YELLOW}?${NC} no SSH keys visible via agent (create one in 1Password)\n"
fi

# Warn if a stale on-disk key exists
if [ -f ~/.ssh/id_ed25519 ]; then
  printf "${YELLOW}!${NC} ~/.ssh/id_ed25519 exists on disk — delete it if you've switched to 1Password\n"
fi

# Actually test GitHub auth
if ssh -o BatchMode=yes -o ConnectTimeout=5 -T git@github.com 2>&1 | grep -q "successfully authenticated"; then
  printf "${GREEN}✓${NC} GitHub SSH works\n"
else
  printf "${YELLOW}?${NC} GitHub SSH not working — make sure 1Password is unlocked and the key is added to your GitHub account\n"
fi

echo ""
echo "═══ Configs ═══"
check_file() {
  if [ -e "$1" ]; then printf "${GREEN}✓${NC} %s\n" "$1"; else printf "${YELLOW}?${NC} %s ${YELLOW}not deployed${NC}\n" "$1"; fi
}
# Ghostty on macOS reads Application Support LAST (it wins over XDG), which is
# where phase 3 deploys it — NOT ~/.config/ghostty.
check_file "$HOME/Library/Application Support/com.mitchellh.ghostty/config"
check_file "$HOME/.config/starship.toml"
check_file "$HOME/.config/mise/config.toml"
check_file "$HOME/.config/zed/settings.json"
check_file "$HOME/.config/zed/keymap.json"
check_file "$HOME/.config/cli-tools.tsv"
check_file "$HOME/.config/git/ignore"
check_file "$HOME/.config/karabiner/assets/complex_modifications/cmd-q-hold.json"
check_file "$HOME/.claude/CLAUDE.md"
check_file "$HOME/.claude/settings.json"
check_file "$HOME/.claude/fix-transcript-mtimes.py"
check_file "$HOME/.claude/backup-transcripts.sh"
check_file "$HOME/.codex/config.toml"
check_file "$HOME/.config/rex/init.lua"
check_file "$HOME/.config/rex/agy-resume.py"
check_file "$HOME/Library/Application Support/com.superlogical.rex/Shortcuts/shortcuts.json"
check_file "$HOME/.gemini/config/hooks.json"
check_file "$HOME/.gemini/config/mcp_config.json"

echo ""
echo "═══ Rex & Agent Integrations ═══"
REX_BIN=""
if command -v rex &>/dev/null; then
  REX_BIN="$(command -v rex)"
elif [ -x "/Applications/Rex.app/Contents/Helpers/Rex Server.rex/Contents/MacOS/rex" ]; then
  REX_BIN="/Applications/Rex.app/Contents/Helpers/Rex Server.rex/Contents/MacOS/rex"
fi
if [ -n "$REX_BIN" ]; then
  if "$REX_BIN" terminfo status 2>/dev/null | grep -q "^Ready:"; then
    printf "${GREEN}✓${NC} xterm-rex terminfo + SSH guard ready\n"
  else
    printf "${YELLOW}?${NC} xterm-rex terminfo not ready — run: %s terminfo setup\n" "$REX_BIN"
  fi
  if "$REX_BIN" config check 2>/dev/null | grep -q "agy ("; then
    printf "${GREEN}✓${NC} Rex config valid (resume.trust.agy loaded)\n"
  else
    printf "${YELLOW}?${NC} Rex config missing resume.trust.agy or has errors — run: %s config check\n" "$REX_BIN"
  fi
else
  printf "${YELLOW}?${NC} rex CLI not found — install Rex.app first\n"
fi
REX_DARK="$(defaults read com.superlogical.rex Workspace.darkThemeID 2>/dev/null || echo)"
REX_LIGHT="$(defaults read com.superlogical.rex Workspace.lightThemeID 2>/dev/null || echo)"
if [ "$REX_DARK" = "static-noir" ] && [ "$REX_LIGHT" = "merino-light" ]; then
  printf "${GREEN}✓${NC} Rex themes configured (%s / %s)\n" "$REX_DARK" "$REX_LIGHT"
else
  printf "${YELLOW}?${NC} Rex themes differ or unset (dark=%s light=%s)\n" "${REX_DARK:-unset}" "${REX_LIGHT:-unset}"
fi
if [ -f "$HOME/.gemini/config/hooks.json" ] && grep -q '"rex-resume"' "$HOME/.gemini/config/hooks.json"; then
  printf "${GREEN}✓${NC} Antigravity rex-resume hook registered\n"
else
  printf "${YELLOW}?${NC} Antigravity rex-resume hook not found in ~/.gemini/config/hooks.json\n"
fi
if [ -f "$HOME/.gemini/config/mcp_config.json" ] && command -v jq &>/dev/null; then
  AGY_MCPS="$(jq -r '.mcpServers | length' "$HOME/.gemini/config/mcp_config.json" 2>/dev/null || echo 0)"
  printf "${GREEN}✓${NC} Antigravity MCP servers configured (%s)\n" "$AGY_MCPS"
fi
if [ -f "$HOME/.codex/config.toml" ]; then
  CODEX_MCPS="$(grep -cE '^\[mcp_servers\.[^.]+\]$' "$HOME/.codex/config.toml" 2>/dev/null || echo 0)"
  printf "${GREEN}✓${NC} Codex MCP servers configured (%s)\n" "$CODEX_MCPS"
fi
if [ -f "$HOME/.claude/settings.json" ] && command -v jq &>/dev/null; then
  CLAUDE_PLUGINS="$(jq -r '[.enabledPlugins // {} | to_entries[] | select(.value == true)] | length' "$HOME/.claude/settings.json" 2>/dev/null || echo 0)"
  printf "${GREEN}✓${NC} Claude Code plugins enabled (%s)\n" "$CLAUDE_PLUGINS"
fi

# A competing XDG Ghostty config would be silently ignored — flag it.
if [ -f "$HOME/.config/ghostty/config" ]; then
  printf "${YELLOW}!${NC} ~/.config/ghostty/config also exists — Application Support wins; delete one\n"
fi

echo ""
echo "═══ Scheduled jobs ═══"
if launchctl print "gui/$(id -u)/com.claude.transcripts-backup" &>/dev/null; then
  printf "${GREEN}✓${NC} Claude transcript backup scheduled (daily 09:00)\n"
else
  printf "${YELLOW}?${NC} transcript backup launchd job not loaded — re-run setup.sh phase 9\n"
fi

echo ""
echo "Done."
