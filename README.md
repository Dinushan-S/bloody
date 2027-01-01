<h1 align="center">Bloody</h1>

<p align="center">
  <strong>Native Windows multi-agent terminal</strong> — run Claude Code, Codex, and OpenCode side by side without WSL, <code>tmux</code>, or Electron.
  <br>
  Single 3.4 MB portable <code>.exe</code> · ~220 ms launch · 3–7 MB RAM in use · Direct3D 12 + ConPTY
  <br><br>
  <a href="https://github.com/Dinushan-S/bloody/releases/latest/download/bloody.exe"><strong>Download bloody.exe</strong></a> ·
  <a href="#benchmarks">Benchmarks</a> ·
  <a href="#features">Features</a> ·
  <a href="#keyboard-and-mouse">Shortcuts</a> ·
  <a href="#configuration">Config</a> ·
  <a href="#build-from-source">Build</a>
</p>

<p align="center">
  <img src="docs/demo.gif" alt="Bloody native Windows terminal switching between tabs, side-by-side columns, 2x2 grid view, and pasting a clipboard screenshot directly as a PNG path" width="820">
</p>

## Why Bloody?

Running multiple CLI coding agents on Windows usually means juggling heavy Electron wrappers, WSL + `tmux`, or hunting across hidden tabs. Bloody is a small, native Windows terminal built in [Blood](https://github.com/anomalyco/blood) with Direct3D 12, DirectWrite, and Windows ConPTY:

- **Watch every agent at once:** switch between tabs, split panes, or an all-terminals view (**side by side**, **stacked**, or **grid**) for up to 16 live terminals in one window.
- **Screenshot paste for AI agents:** press `Ctrl+V` with a screenshot on your clipboard — Bloody saves it as a PNG and pastes the file path straight into the prompt so Claude Code / Codex / OpenCode can read it.
- **Fast native startup:** single portable `3.4 MB` executable that opens in **~220 ms** (nearly 5x faster than Windows Terminal on the same PC) with no installer and no Electron runtime.
- **Built for TUI agents:** 24-bit truecolor, alternate screen buffers, mouse reporting, flicker-free redraws, multi-line paste, and 5,000 lines of scrollback per pane (compressed while idle).
- **Custom themes & transparency:** built-in dark/light themes, custom ANSI palette, and optional see-through window.

## Benchmarks

Measured on Windows 11 Home (Intel Core i7-8750H), 1 idle `cmd.exe` tab, median of 3 runs, 4 s settle. Reproduce on your own machine with:

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File scripts\bench.ps1
```

| Terminal | Launch to window | App / install size | RAM (1 `cmd` tab) | Packaging |
|---|---:|---:|---:|---|
| **Bloody (slim)** | **219 ms** | **3.4 MB** | **~3 MB** after a command, **~7 MB** after heavy output | Single portable `.exe` |
| Windows Terminal 1.25 | 1,045 ms | 18.5 MB | 21.4 MB idle | MSIX package |

- **Launch to window** — process spawn to first visible window (`IsWindowVisible`, 5 ms poll).
- **RAM** — Private Working Set (`WorkingSetPrivate`, the metric Task Manager reports), excluding the child shell (~3 MB for `cmd`, ~23 MB for PowerShell).
- **How Bloody gets there** — starting up fills ~31 MB, about half of it graphics-driver memory, and hardly any of it is used again. Two seconds after launch Bloody hands it back to Windows once, and only the pages still in use return. An untouched window then shows under 1 MB, which is what `bench.ps1` prints; the table lists the higher numbers measured in use (typing, a split, 5 s of heavy output). Windows Terminal was measured as it ships, without such a step. Memory *reserved* from Windows ("Commit size" in Task Manager) is unchanged at ~54 MB.
- **Stock build (`blood build`)** uses ~3–8 MB RAM in use, with full-size glyph buffers and ~67 MB reserved (see [Which build to use](#which-build-to-use)).

## How it works

```text
Windows ConPTY ──▶ vt parser ──▶ TerminalSession ──▶ ui.Scene ──▶ Direct3D 12 + DirectWrite
     ▲                                  │
     └──── 16 ms idle poll loop ────────┘   (no repaints for hidden tabs; idle CPU ≈ 0%)
```

- Each pane runs in its own native Windows ConPTY session, drained through a 64 KiB buffer.
- Hidden tabs do not trigger UI redraws; idle scrollback is compressed automatically.
- `src/win.c` handles DWM window transparency and clipboard PNG export, with `gdiplus.dll` delay-loaded on the first image paste so normal startup stays fast.

## Download

**[Download bloody.exe](https://github.com/Dinushan-S/bloody/releases/latest/download/bloody.exe)** (`3.4 MB`, portable — no installer; put it anywhere and run it).

Requirements:
- 64-bit Windows 11 on a CPU with AVX2 (most CPUs since ~2015).
- Microsoft Visual C++ runtime (already present on most Windows PCs; if `VCRUNTIME140.dll` is missing, install [vc_redist.x64.exe](https://aka.ms/vs/17/release/vc_redist.x64.exe)).

Because the binary is not code-signed yet, Windows SmartScreen may prompt on first run. Verify the download against the SHA-256 checksum on the [latest release page](https://github.com/Dinushan-S/bloody/releases/latest):

```powershell
Get-FileHash .\bloody.exe
```

## Features

| Capability | Details |
|---|---|
| **Tabs & split panes** | Up to 16 live terminals in one window (`cmd` default, one-click PowerShell button) |
| **All-at-once layouts** | One-click **Side by Side**, **Stacked**, or **Grid** view across every open terminal |
| **Clipboard image paste** | `Ctrl+V` / right-click saves clipboard screenshots to `%TEMP%\bloody-<time>.png` and types the path |
| **Low-memory scrollback** | 5,000 lines per terminal, compressed while idle |
| **Themes & glass look** | Dark/light mode, custom hex/ANSI colors, optional window opacity |

## Keyboard and mouse

| Action | Shortcut |
|---|---|
| New tab (`cmd`) | `Ctrl+Shift+T` or `+` |
| New PowerShell tab | `pws` button |
| Close pane | `Ctrl+Shift+W` |
| Close tab | `x` on the tab |
| Next / previous tab | `Ctrl+Tab` / `Ctrl+Shift+Tab` |
| Jump to tab 1–9 | `Ctrl+1` to `Ctrl+9` |
| Split right / down | `Alt+Shift+Plus` / `Alt+Shift+Minus` |
| Move focus between panes | `Alt+Arrow` or click |
| Resize panes | Drag the border between them (also in the all-terminals views) |
| Show all terminals (columns / rows / grid) | Top-right layout buttons (click active button to return to tabs) |
| Copy | Select text, then `Ctrl+Shift+C` or right-click |
| Paste text or screenshot | `Ctrl+V`, `Ctrl+Shift+V`, or right-click (with nothing selected) |
| New line in an AI agent's prompt | `Shift+Enter` |
| Zoom font up / down / reset | `Ctrl+Plus` / `Ctrl+Minus` / `Ctrl+0` |

Notes:
- Bloody handles `Ctrl+V` and right-click directly so pasting text and screenshots always works inside TUI agents.
- Pasting never asks for confirmation. In plain `cmd` or PowerShell, several pasted command lines run straight away; only the last one waits for `Enter`.
- A pane closes automatically when its shell exits. Bloody closes with its last pane.
- Pasted screenshots are saved to `%TEMP%\bloody-<time>.png`.

## Configuration

Bloody creates `%APPDATA%\Bloody\config.json` on first run. Restart Bloody after editing.

```json
{
  "theme": "dark",
  "transparent": true,
  "opacity": 0.8,
  "font_size": 13,
  "colors": {
    "background": "#101014",
    "foreground": "",
    "cursor": "#FF5566",
    "ansi": []
  }
}
```

| Key | Values | Default |
|---|---|---|
| `theme` | `"dark"` or `"light"` | `"dark"` |
| `transparent` | `true` or `false` (also toggled via the window checkbox) | `true` |
| `opacity` | `0.1` to `1.0` (when `transparent` is `true`) | `0.8` |
| `font_size` | `9` to `28` | `13` |
| `colors.background`, `foreground`, `cursor` | `"#RRGGBB"`, or `""` to use the theme default | `""` |
| `colors.ansi` | up to 16 `"#RRGGBB"` colors in ANSI order | `[]` |

If `config.json` contains a syntax error, Bloody shows a notice in the tab bar, falls back to defaults, and leaves your file untouched.

## Build from source

### Prerequisites

- 64-bit Windows 11
- [Git](https://git-scm.com/download/win)
- LLVM (Clang 16+ and `lld-link`): `winget install LLVM.LLVM`
- [Visual Studio Build Tools](https://visualstudio.microsoft.com/downloads/) with **Desktop development with C++** and a Windows SDK
- Blood `0.0.30` (Blood is pre-alpha; pin this exact version — see [Blood's Windows guide](https://github.com/anomalyco/blood/blob/v0.0.30/docs/windows-bootstrap.md)):

```powershell
# Download and inspect install.ps1 from https://raw.githubusercontent.com/anomalyco/blood/v0.0.30/tools/install/install.ps1
powershell -ExecutionPolicy Bypass -File install.ps1 -Version 0.0.30
```

### Build & test

```powershell
git clone https://github.com/Dinushan-S/bloody.git
cd bloody
blood test
powershell -ExecutionPolicy Bypass -File build-slim.ps1
.\build\bloody.exe
```

### Which build to use

| Command | Output | RAM in use / reserved | Notes |
|---|---|---:|---|
| `build-slim.ps1` (release binary) | `build\bloody.exe` | ~3–7 / 54 MB | Trims Blood `ui` glyph atlas (`2048 -> 1024`) and swapchain rings (`3 -> 2`) in a local cache under `%LOCALAPPDATA%\bloody-slim`. English/code works normally; screens with 1,000–2,000+ distinct CJK glyphs at once may drop glyphs. |
| `blood build` | `main.exe` | ~3–8 / 67 MB | Stock Blood `ui` library, no glyph atlas trade-off. |

## Project layout

| File | Purpose |
|---|---|
| `src/main.blood` | Window, tab bar, event loop, and ConPTY polling |
| `src/session.blood` | Tabs, split panes, grid layouts, and shortcuts |
| `src/config.blood` | Config loading and saving (`%APPDATA%\Bloody\config.json`) |
| `src/win.c` | DWM window transparency and clipboard PNG export |
| `build-slim.ps1` | Low-memory release build script |
| `scripts/bench.ps1` | Reproducible Windows launch/RAM/size benchmark harness |

## Current limitations

Bloody is an early Windows 11 release (Windows 10 is untested; macOS and Linux are not targeted). Not yet implemented:
- Selecting a subset of terminals for grid/split views
- Custom font family, keybindings, or default shell in `config.json`
- Pasting an image *file* copied from File Explorer (clipboard image bitmaps/screenshots work)

## Issues & Forks

Bug reports and feature requests are welcome in [GitHub Issues](https://github.com/Dinushan-S/bloody/issues). Bloody is maintained as a small single-author project (see [CONTRIBUTING.md](CONTRIBUTING.md)), and you are free to fork or build on it under the MIT license.

## License

[MIT](LICENSE). Built with [Blood](https://github.com/anomalyco/blood) (MIT). If you redistribute a compiled `bloody.exe`, include Blood's [license](https://github.com/anomalyco/blood/blob/v0.0.30/LICENSE) and [third-party notices](https://github.com/anomalyco/blood/blob/v0.0.30/THIRD-PARTY-NOTICES.md).
