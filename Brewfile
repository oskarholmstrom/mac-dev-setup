# Brewfile — declarative list of everything to install via Homebrew
# Run with: brew bundle --file=./Brewfile
#
# The `mas` entries at the bottom need you signed into the Mac App Store first.

# ─── Taps ──────────────────────────────────────────────────────────
tap "hashicorp/tap"       # official Terraform builds

# ─── CLI essentials ────────────────────────────────────────────────
brew "git"
brew "gh"                 # GitHub CLI (PRs, issues, releases from terminal)
brew "mise"               # Multi-language version manager (Node, Go, Ruby, etc.)
brew "uv"                 # Python tooling (replaces pip + venv + pyenv for Python)
brew "pnpm"               # Package manager used by the emfas repos

# ─── Modern CLI replacements ───────────────────────────────────────
brew "ripgrep"            # rg — better grep
brew "fd"                 # better find
brew "bat"                # cat with syntax highlighting
brew "eza"                # better ls
brew "git-delta"          # better git diff viewer
brew "fzf"                # fuzzy finder (Ctrl+R for history, Ctrl+T for files)
brew "jq"                 # JSON processor
brew "yq"                 # YAML processor
brew "jless"              # Interactive viewer for large JSON (folding, search)

# ─── Shell ─────────────────────────────────────────────────────────
brew "starship"           # Cross-shell prompt with git/lang/etc. info
brew "zsh-autosuggestions"
brew "zsh-syntax-highlighting"
brew "fzf-tab"            # Fuzzy, previewable TAB completion (replaces zsh's menu)
brew "direnv"             # Per-project environment variables

# ─── More CLI (recommended) ────────────────────────────────────────
brew "git-lfs"            # Version large binary files (model weights, datasets)
brew "zoxide"             # Smarter cd that learns your dirs — `z proj`
brew "lazygit"            # Fast git TUI (renders diffs via delta)
brew "tealdeer"           # tldr — example-first command help (`tldr tar`)
brew "btop"               # Interactive system / resource monitor
brew "shellcheck"         # Lint shell scripts (like the ones in this repo)
brew "shfmt"              # Format shell scripts
brew "watchexec"          # Run a command when files change (`watchexec -e py pytest`)
brew "mas"                # Mac App Store CLI — declare App Store apps too
brew "croc"               # Send files/secrets between machines securely
brew "dust"               # Disk usage as a tree (du replacement)
brew "duf"                # Disk-free overview (df replacement)
brew "procs"              # Modern ps with color and tree view
brew "sd"                 # Simple find & replace (sed alternative)
brew "hyperfine"          # Benchmark how long commands take
brew "tokei"              # Count lines of code by language
brew "yazi"               # Fast TUI file manager

# ─── Cloud / infra ─────────────────────────────────────────────────
brew "awscli"                     # `aws` CLI
brew "hashicorp/tap/terraform"    # Terraform (from the tap declared above)
cask "gcloud-cli"                 # Google Cloud SDK (`gcloud`)

# ─── Databases & document tooling ──────────────────────────────────
# libpq is keg-only — its binaries (psql, pg_dump) are NOT symlinked into
# /opt/homebrew/bin. The managed ~/.zshrc block adds them to PATH.
brew "libpq"              # psql/pg_dump client without a full Postgres server
brew "pgcli"              # psql with autocomplete and syntax highlighting
brew "poppler"            # pdftotext/pdfimages — PDF extraction
brew "graphviz"           # `dot` — render graphs (used by profilers, docs tooling)
brew "ffmpeg"             # Media conversion / trimming
brew "pandoc"             # Document converter (Markdown, PDF, DOCX)
brew "create-dmg"         # Build signed .dmg installers (EmfasSaver releases)

# ─── Optional: databases (uncomment if needed) ─────────────────────
# brew "postgresql@16"
# brew "redis"
# brew "sqlite"

# ═══════════════════════════════════════════════════════════════════
# Casks (GUI apps)
# ═══════════════════════════════════════════════════════════════════

# ─── Editors ───────────────────────────────────────────────────────
cask "zed"                # Primary editor
cask "visual-studio-code" # Backup / for things that require it

# ─── Terminal & AI agent tools ─────────────────────────────────────
# Rex (Superlogical) and Antigravity (`agy`) aren't in Homebrew Cask yet —
# install Rex.app manually, then phase_9_5_rex wires up its config, terminfo,
# agent skills/hooks, and agy auto-resume.
cask "ghostty"            # Terminal emulator
cask "cmux"               # AI-agents-aware terminal (Ghostty-based) — in homebrew/cask
cask "conductor"          # Parallel AI agent runner with GUI dashboard — in homebrew/cask
cask "claude"
cask "chatgpt"
cask "codex"              # OpenAI's terminal coding agent. CLI-only cask — installs
                          # the `codex` binary + shell completions, no .app bundle.

# ─── Browsers ──────────────────────────────────────────────────────
cask "google-chrome"      # For web dev + DevTools
cask "firefox"            # Cross-browser testing

# ─── Development ───────────────────────────────────────────────────
cask "orbstack"           # Docker alternative — way faster on Apple Silicon
cask "tableplus"          # Database GUI
cask "datagrip"           # JetBrains SQL IDE — heavier sibling of TablePlus
cask "bruno"              # API client (Postman alternative, files in git)

# ─── Security & secrets ────────────────────────────────────────────
cask "1password"
cask "1password-cli"      # `op` command for scripting secrets

# ─── Productivity ──────────────────────────────────────────────────
cask "rectangle"          # Window management (keyboard shortcuts)
#cask "raycast"            # App launcher — left off; going with Tuna instead
cask "tuna"               # App launcher (tunaformac.com) — in homebrew/cask
cask "linear"             # Issue tracker (the /issue-triage skill reads from it)
cask "notion"             # Docs / wiki
cask "screen-studio"      # Screen recording with auto-zoom — for demos & bug repros

# ─── Optional ──────────────────────────────────────────────────────
cask "homerow"          # Keyboard-only clicking — install once you decide
cask "karabiner-elements" # Key remapping — used for the "hold ⌘Q to quit" rule
cask "obsidian"         # Notes — if you want it
cask "paste"            # Clipboard history — you already use this

# ─── Communication ─────────────────────────────────────────────────
cask "slack"              # Work
# cask "discord"          # Add if needed

# ─── Fonts (recommended for terminal + editor) ─────────────────────
# Nerd Fonts have icons for Starship, file-type glyphs in Zed, etc.
cask "font-jetbrains-mono-nerd-font"
# cask "font-fira-code-nerd-font"   # Alternative

# ═══════════════════════════════════════════════════════════════════
# Mac App Store (via `mas` — declared as a brew above)
# ═══════════════════════════════════════════════════════════════════
# These FAIL unless you're signed into the App Store first. Open the App Store
# app, sign in, then re-run `brew bundle`. The numbers are App Store IDs —
# find one with `mas search <name>`, or dump your own with `mas list`.

mas "Amphetamine", id: 937984704   # Keep the Mac awake — menu-bar toggle
mas "Xcode",       id: 497799835   # Full Xcode (~10 GB, slow — comment out if you
                                   # only need the CLI tools that phase 1 installs)
