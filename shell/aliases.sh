#!/usr/bin/env bash
# ============================================================================
# Claude Desktop RTL — shell helpers
#
# Sourced from your shell rc (~/.zshrc or ~/.bashrc) by install.sh. Provides
# small commands to re-patch / inspect / remove the RTL build. Works in both
# zsh and bash.
#
# The repo location is resolved relative to this file, so moving the repo and
# re-running install.sh just updates the single `source` line in your rc.
# ============================================================================

# Absolute path to the repo that contains this file (zsh and bash safe).
if [ -n "${ZSH_VERSION:-}" ]; then
  CLAUDE_RTL_DIR="${0:A:h:h}"            # zsh: dir of this file, then parent
elif [ -n "${BASH_SOURCE:-}" ]; then
  CLAUDE_RTL_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
fi
export CLAUDE_RTL_DIR

# Re-apply the RTL patch. Run this AFTER Claude Desktop auto-updates itself:
# Claude only updates the original /Applications/Claude.app, so the patched
# copy must be rebuilt from the fresh original. This does NOT pull the repo —
# it only re-runs the local patch against the now-updated Claude.app.
claude-rtl-update() {
  [ -d "$CLAUDE_RTL_DIR" ] || { echo "claude-rtl: repo not found at $CLAUDE_RTL_DIR"; return 1; }
  ( cd "$CLAUDE_RTL_DIR" && ./patch.sh --install )
}

# Show whether the patched copy is current with the original Claude.app.
claude-rtl-status() {
  [ -d "$CLAUDE_RTL_DIR" ] || { echo "claude-rtl: repo not found at $CLAUDE_RTL_DIR"; return 1; }
  ( cd "$CLAUDE_RTL_DIR" && ./patch.sh --status )
}

# Remove the patched ~/Applications/Claude-RTL.app (original is untouched).
claude-rtl-uninstall() {
  [ -d "$CLAUDE_RTL_DIR" ] || { echo "claude-rtl: repo not found at $CLAUDE_RTL_DIR"; return 1; }
  ( cd "$CLAUDE_RTL_DIR" && ./patch.sh --uninstall )
}
