# Claude Desktop RTL for macOS

Adds automatic **right-to-left (RTL)** support to [Claude Desktop](https://claude.ai/download) on
macOS — for **Arabic, Hebrew, and Persian**. It detects RTL text and aligns it correctly in both the
chat input and Claude's responses, keeps code blocks and math left-to-right, and ships the beautiful
[**Vazirmatn**](https://github.com/rastikerdar/vazirmatn) font for crisp Persian/Arabic rendering.

The patch is **non-destructive**: your original `/Applications/Claude.app` is never touched. A
separate, RTL-badged copy is created at `~/Applications/Claude-RTL.app`. Keep both, side by side.

---

## Install (one line)

```bash
curl -fsSL https://raw.githubusercontent.com/abd3lraouf-studios/claude-desktop-rtl-mac/main/install.sh | bash
```

That's it. The installer clones the repo, builds `~/Applications/Claude-RTL.app`, and adds three
convenience commands to your shell. The original Claude app is left alone.

> **First launch:** because the patched app is ad-hoc signed (not Anthropic-signed), macOS may warn
> the first time. Right-click the app → **Open**, or allow it under **System Settings → Privacy &
> Security**.

### Prerequisites

- macOS (tested on Sequoia / Tahoe)
- [Claude Desktop](https://claude.ai/download) installed at `/Applications/Claude.app`
- **Node.js 16+** — `brew install node` (provides `npx`, used for `asar` and Electron `fuses`)
- Xcode Command Line Tools — `xcode-select --install` (provides `codesign`)

---

## Shell commands

The installer wires these into your `~/.zshrc` (or `~/.bashrc`). Open a new terminal first.

| Command | What it does |
|---|---|
| `claude-rtl-update` | Re-applies the patch. **Run this after Claude Desktop updates itself.** |
| `claude-rtl-status` | Shows the original vs. patched version (tells you if a re-patch is due). |
| `claude-rtl-uninstall` | Removes the patched copy. The original stays untouched. |

### Handling Claude updates

Claude Desktop auto-updates **only** the original `/Applications/Claude.app` — it doesn't know the
patched copy exists, so the copy stays frozen at its last-patched version. After an update, just run:

```bash
claude-rtl-update   # rebuilds Claude-RTL.app from the freshly-updated original
```

Not sure if you're behind? `claude-rtl-status` prints both versions; if they differ, re-patch.

---

## Manual install

If you'd rather not pipe to `bash`:

```bash
git clone https://github.com/abd3lraouf-studios/claude-desktop-rtl-mac.git
cd claude-desktop-rtl-mac
./patch.sh --install      # build the patched app
./patch.sh --status       # check status
./patch.sh --uninstall    # remove the patched copy
./patch.sh                # interactive menu
```

### Choosing a different font

Vazirmatn is the bundled default, embedded so it works without being installed system-wide.

```bash
# Swap in your own files: drop .woff2/.woff/.ttf/.otf into fonts/ then re-run install.

# Use an already-installed font by family name (no files needed):
RTL_FONT_FAMILY="B Nazanin" ./patch.sh --install

# Keep Claude's default font (disable font replacement):
RTL_FONT_FAMILY="" ./patch.sh --install
```

---

## How it works

The patcher:

1. **Copies** `Claude.app` → `~/Applications/Claude-RTL.app` (original untouched).
2. **Extracts** the Electron `app.asar` archive.
3. **Injects** the RTL detection JS (`rtl-payload.js`) + an embedded `@font-face` into the renderer
   build files — **skipping the Electron main-process entry**, which must not receive renderer code.
4. **Repacks** the archive.
5. **Disables** the Electron ASAR integrity fuse (required to load a modified archive).
6. **Re-signs** the app ad-hoc, preserving the original entitlements (incl. virtualization for Cowork).

The RTL logic uses a 3-layer detection strategy (first-strong character → strip leading LTR tokens →
any-RTL fallback), forces code blocks and KaTeX/MathJax/MathML math to stay LTR, and reacts to
streaming responses via a `MutationObserver`. The font is embedded as a base64 `data:` URI because
Claude's CSP (`font-src 'self' data:`) blocks external font hosts.

### Regenerating the app icon

`icon.icns` (Claude's mark + a full-width "RTL" bottom bar) is generated from the installed Claude
icon. To rebuild it (requires Pillow — `python3 -m pip install Pillow`):

```bash
tools/make-icon.sh
```

---

## License

MIT — see [`LICENSE`](LICENSE).
