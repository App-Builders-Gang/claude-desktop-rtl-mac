#!/usr/bin/env bash
# ============================================================================
# make-icon.sh — generate icon.icns: Claude's icon + a clean bottom "RTL" badge
#
# Keeps Claude's squircle FULLY visible (all four corners intact) and adds a
# centered white pill ribbon at the bottom edge so the variant reads as an
# intentional badge rather than a corner sticker.
#
# Usage:
#   tools/make-icon.sh [SOURCE.icns] [OUT.icns]
# Defaults:
#   SOURCE = /Applications/Claude.app/Contents/Resources/electron.icns
#   OUT    = <repo>/icon.icns
#
# Requires: magick (ImageMagick), iconutil, sips  (all stock on macOS + brew).
# ============================================================================
set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
SOURCE_ICNS="${1:-/Applications/Claude.app/Contents/Resources/electron.icns}"
OUT_ICNS="${2:-$REPO_DIR/icon.icns}"
LABEL="${RTL_BADGE_LABEL:-RTL}"

# ImageMagick on macOS has no fontconfig, so pass a font FILE path. Prefer a
# bold standalone face; fall back across common locations.
BADGE_FONT="${RTL_BADGE_FONT:-}"
if [ -z "$BADGE_FONT" ]; then
    for f in \
        "/System/Library/Fonts/Supplemental/Arial Bold.ttf" \
        "/System/Library/Fonts/HelveticaNeue.ttc" \
        "/System/Library/Fonts/SFNSRounded.ttf" \
        "/System/Library/Fonts/SFNS.ttf"; do
        [ -f "$f" ] && { BADGE_FONT="$f"; break; }
    done
fi
[ -n "$BADGE_FONT" ] || { echo "make-icon: no usable font found; set RTL_BADGE_FONT" >&2; exit 1; }

command -v iconutil >/dev/null || { echo "make-icon: iconutil required (macOS)" >&2; exit 1; }
command -v sips     >/dev/null || { echo "make-icon: sips required (macOS)" >&2; exit 1; }
command -v python3  >/dev/null || { echo "make-icon: python3 required" >&2; exit 1; }
python3 -c "import PIL" 2>/dev/null || { echo "make-icon: Pillow required: python3 -m pip install Pillow" >&2; exit 1; }
[ -f "$SOURCE_ICNS" ] || { echo "make-icon: source icns not found: $SOURCE_ICNS" >&2; exit 1; }

WORK="$(mktemp -d)"
trap 'rm -rf "$WORK"' EXIT

# 1) Render the source icon to a high-res master (1024px).
sips -s format png "$SOURCE_ICNS" --resampleHeightWidth 1024 1024 --out "$WORK/base.png" >/dev/null 2>&1

# 2) Compose the badged master at 1024px (Pillow does shadow/pill/label).
python3 "$REPO_DIR/tools/compose_icon.py" "$WORK/base.png" "$WORK/master.png" "$LABEL" "$BADGE_FONT"

# 3) Build a full .iconset at every required size, then pack the .icns.
ISET="$WORK/icon.iconset"; mkdir -p "$ISET"
gen() { sips -z "$2" "$2" "$WORK/master.png" --out "$ISET/$1" >/dev/null 2>&1; }
gen icon_16x16.png 16;        gen icon_16x16@2x.png 32
gen icon_32x32.png 32;        gen icon_32x32@2x.png 64
gen icon_128x128.png 128;     gen icon_128x128@2x.png 256
gen icon_256x256.png 256;     gen icon_256x256@2x.png 512
gen icon_512x512.png 512;     gen icon_512x512@2x.png 1024

iconutil -c icns "$ISET" -o "$OUT_ICNS"
echo "make-icon: wrote $OUT_ICNS"
