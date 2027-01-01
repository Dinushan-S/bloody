# Lightweight Multi-Tab Windows Terminal in Blood — Implementation Plan

## Goal Description
Build a native, lightweight, multi-tab Windows terminal emulator in **Blood** (`anomalyco/blood`) for running AI coding agents (`agy`, `claude`, `codex`, `opencode`), with:
- Native x86_64 Windows execution (no VM, no GC, no Electron/WebView2)
- Native multi-tab support (one Windows **ConPTY** session per tab—no `tmux` needed)
- Quick-launch tabs for PowerShell (`pwsh`/`powershell`) and AI agents (`claude`, `codex`, `opencode`, `agy`)
- Bounded 5,000-line scrollback ring buffer to keep RAM flat during long agent runs
- Full AI-agent TUI support (24-bit TrueColor, Alternate Screen `?1049`, Synchronized Output `?2026`, UTF-8, Bracketed Paste `?2004`, Mouse reporting)

---

## Prerequisites & Setup

`blood`, `clang`, and `lld-link` are not yet installed on this machine. Blood requires:
1. **Blood CLI:** `irm https://raw.githubusercontent.com/anomalyco/blood/HEAD/tools/install/install.ps1 | iex`
2. **LLVM (`clang` 16+ & `lld-link`):** Needed by Blood's Windows MSVC backend (`winget install LLVM.LLVM` if not bundled by the installer).
3. **MSVC Build Tools + WinSDK:** Already installed (`Visual Studio 18` + `10.0.26100.0`).

---

## Architecture

```mermaid
flowchart TD
    subgraph App["tinyterm.exe (Blood Native x86_64)"]
        UI["Blood pkg/ui (ui.app.run -> D3D12 + DirectWrite)"]
        TabBar["Tab Bar + AI Agent Quick Launcher"]
        Tabs["Tab Manager (PowerShell, claude, codex, opencode, agy)"]
        VT["VT100/ANSI/UTF-8 Parser + Bounded 5000-Line Ring Grid"]
        FFI["Win32 ConPTY FFI (kernel32.dll)"]
    end

    UI --> TabBar --> Tabs
    Tabs <--> VT
    Tabs <--> FFI
    FFI <-->|"CreatePseudoConsole + Pipes"| Shell["pwsh.exe / claude / codex / opencode / agy"]
```

---

## Proposed Files

### 1. Package Manifest
- **`package.blood`** — Declares `package "tinyterm"` with `allow_ffi = true`, `caps = [std.sys.Stdio, std.sys.Process, std.sys.Clock]`, and Windows `Ffi.links` targeting `kernel32`, `user32`.

### 2. ConPTY & Win32 FFI Layer
- **`src/pty.blood`** — `extern "C"` Win32 bindings (`CreatePipe`, `CreatePseudoConsole`, `ResizePseudoConsole`, `ClosePseudoConsole`, `InitializeProcThreadAttributeList`, `UpdateProcThreadAttribute`, `CreateProcessW`, `ReadFile`, `WriteFile`, `CloseHandle`). Spawns PowerShell or an AI agent attached to ConPTY and streams stdout via a background worker task.

### 3. Compact Grid & VT100/ANSI Parser
- **`src/grid.blood`** — Compact `Cell` struct (`ch: u32`, `fg: u32`, `bg: u32`, `flags: u8`), bounded 5,000-line ring buffer, Alternate Screen (`?1049h`/`?1049l`), scroll regions, insert/delete lines & chars, selection text extraction.
- **`src/vt.blood`** — Streaming UTF-8 decoder + ANSI/VT state machine:
  - C0 controls (`\r`, `\n`, `\t`, `\b`)
  - CSI cursor movement, erase, scroll regions, SGR 16/256/24-bit TrueColor
  - DEC private modes (`?1`, `?25`, `?1049`, `?1000/?1002/?1006`, `?2004`, `?2026`)
  - OSC `0`/`2` dynamic tab titles

### 4. Multi-Tab Manager & Agent Launcher
- **`src/tabs.blood`** — Manages up to 16 concurrent tabs (`Tab` = `PtySession` + `TermGrid` + `VtParser`). Helpers: `new_shell_tab()` (`pwsh.exe` -> `powershell.exe` -> `cmd.exe`), `new_agent_tab(name)` for `claude`, `codex`, `opencode`, `agy`.

### 5. Native UI & Input
- **`src/main.blood`** — Entry point using Blood's `pkg/ui` (`ui.app.run`) with custom dark theme, top tab bar (`+`, `×`, quick-launch menu), terminal viewport grid, keyboard-to-VT encoding, clipboard copy/paste (`Ctrl+Shift+C`/`V`), and tab shortcuts (`Ctrl+Shift+T`, `Ctrl+Shift+W`, `Ctrl+Tab`, `Ctrl+1..9`, `Ctrl+Alt+1..4` for agents).

---

## Verification Plan

### Automated Tests
1. `blood test` — Unit tests for `src/vt.blood` (TrueColor, alt screen, OSC titles, `?2026` sync output) and `src/grid.blood` (5,000-line bounded ring buffer wraparound & resize).
2. `blood build` — Native Windows x86_64 release build + measure final `.exe` size.

### Manual Verification
1. Launch `tinyterm.exe` and check RAM: `Get-Process tinyterm | Select WorkingSet64`.
2. Open multiple tabs (`Ctrl+Shift+T`), run PowerShell and an AI agent (`claude`/`codex`/`opencode`/`agy`), verify colors, typing, scrolling, resize, and paste.
3. Close tabs (`Ctrl+Shift+W`) and confirm zero leftover shell/`conhost.exe` processes.

---

## Phase 2 Roadmap
- **Clipboard Image Paste (done):** `Ctrl+V`, `Ctrl+Shift+V`, right-click or Win+V with an image on the clipboard saves it as `%TEMP%\bloody-<time>.png` and types the path. Text on the clipboard wins when both are there.
- **Split Panes (done):** `Alt+Shift+Plus` splits right, `Alt+Shift+Minus` splits down, `Alt+Arrow` or a click moves between panes, `Ctrl+Shift+W` closes one. Dragging a border resizes the panes on both sides; sizes are not remembered after a restart.
- **Layouts (done):** three tab-bar buttons show every open terminal at once: side by side, stacked, or as a grid. The lit button goes back to tabs. A row or column too narrow to read becomes a grid. Not done: picking only some of the terminals.
- **Config File (done for themes):** `%APPDATA%\Bloody\config.json` has `theme` (`dark`/`light`), `transparent`, `opacity`, `font_size` and `colors` (`#RRGGBB`; empty keeps the theme's colour). Read at start. Not done: font family, shell presets, keybindings.
- **Idle Memory Optimization (done by compression):** every pane is ticked, which compresses idle scrollback. `WorkspaceManager` detach is not used: a detached local shell cannot receive output, so text would be lost.
