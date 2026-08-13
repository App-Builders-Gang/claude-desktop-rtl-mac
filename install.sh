#!/usr/bin/env bash
# ============================================================================
# Claude Desktop RTL — one-line installer
#
#   curl -fsSL https://raw.githubusercontent.com/abd3lraouf-studios/claude-desktop-rtl-mac/main/install.sh | bash
#
# What it does:
#   1. Clones (or updates) this repo to ~/.local/share/claude-desktop-rtl-mac
#   2. Runs patch.sh --install   → builds ~/Applications/Claude-RTL.app
#   3. Wires `claude-rtl-update` / `-status` / `-uninstall` into your shell rc
#
# Safe to re-run: it's idempotent. The original /Applications/Claude.app is
# never modified — only a patched copy is created.
#
# Environment overrides:
#   CLAUDE_RTL_DIR=/custom/path   install location (default ~/.local/share/...)
#   RTL_FONT_FAMILY="B Nazanin"   use a different RTL font (default Vazirmatn)
#   CLAUDE_RTL_NO_ALIASES=1       skip editing your shell rc
# ============================================================================
set -euo pipefail

REPO_URL="https://github.com/abd3lraouf-studios/claude-desktop-rtl-mac.git"
INSTALL_DIR="${CLAUDE_RTL_DIR:-$HOME/.local/share/claude-desktop-rtl-mac}"
BRANCH="${CLAUDE_RTL_BRANCH:-main}"

GREEN='\033[0;32m'; CYAN='\033[0;36m'; YELLOW='\033[0;33m'; RED='\033[0;31m'; BOLD='\033[1m'; NC='\033[0m'
say()  { printf "  ${CYAN}[*]${NC} %s\n" "$1"; }
ok()   { printf "  ${GREEN}[+]${NC} %s\n" "$1"; }
warn() { printf "  ${YELLOW}[!]${NC} %s\n" "$1"; }
die()  { printf "  ${RED}[X]${NC} %s\n" "$1" >&2; exit 1; }

printf "\n${BOLD}${CYAN}Claude Desktop RTL — installer${NC}\n\n"

# --- Preflight -------------------------------------------------------------
[ "$(uname -s)" = "Darwin" ] || die "This installer is macOS-only."
command -v git >/dev/null  || die "git is required. Install Xcode CLI tools: xcode-select --install"
command -v node >/dev/null || die "Node.js is required (provides npx/asar). Install: brew install node"
[ -d "/Applications/Claude.app" ] || die "Claude Desktop not found at /Applications/Claude.app. Install it first."

# --- Clone or update -------------------------------------------------------
if [ -d "$INSTALL_DIR/.git" ]; then
  say "Updating existing checkout at $INSTALL_DIR"
  git -C "$INSTALL_DIR" fetch --quiet origin "$BRANCH"
  git -C "$INSTALL_DIR" checkout --quiet "$BRANCH"
  git -C "$INSTALL_DIR" reset --hard --quiet "origin/$BRANCH"
else
  say "Cloning into $INSTALL_DIR"
  mkdir -p "$(dirname "$INSTALL_DIR")"
  git clone --quiet --branch "$BRANCH" "$REPO_URL" "$INSTALL_DIR"
fi
ok "Source ready."

# --- Run the patcher -------------------------------------------------------
printf "\n${BOLD}${CYAN}Building Claude-RTL.app...${NC}\n"
( cd "$INSTALL_DIR" && ./patch.sh --install )

# --- Wire up shell aliases -------------------------------------------------
if [ "${CLAUDE_RTL_NO_ALIASES:-0}" != "1" ]; then
  # Pick the rc file for the user's login shell.
  case "${SHELL:-}" in
    */zsh)  RC="$HOME/.zshrc" ;;
    */bash) RC="$HOME/.bashrc" ;;
    *)      RC="$HOME/.zshrc" ;;   # macOS default
  esac
  SOURCE_LINE="[ -f \"$INSTALL_DIR/shell/aliases.sh\" ] && source \"$INSTALL_DIR/shell/aliases.sh\"  # claude-desktop-rtl"

  if [ -f "$RC" ] && grep -q "claude-desktop-rtl" "$RC" 2>/dev/null; then
    # Replace any prior line so a moved INSTALL_DIR stays correct.
    tmp="$(mktemp)"
    grep -v "claude-desktop-rtl" "$RC" > "$tmp" && printf '%s\n' "$SOURCE_LINE" >> "$tmp" && mv "$tmp" "$RC"
    ok "Updated shell helpers in $RC"
  else
    printf '\n# Claude Desktop RTL helpers (claude-rtl-update / -status / -uninstall)\n%s\n' "$SOURCE_LINE" >> "$RC"
    ok "Added shell helpers to $RC"
  fi
  say "Run 'exec $(basename "${SHELL:-zsh}")' or open a new terminal to load: claude-rtl-update, claude-rtl-status, claude-rtl-uninstall"
fi

printf "\n${BOLD}${GREEN}Done.${NC} Patched app: ${BOLD}~/Applications/Claude-RTL.app${NC}\n"
printf "  After Claude Desktop auto-updates, run ${BOLD}claude-rtl-update${NC} to re-patch.\n\n"
