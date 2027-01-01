# TinyTerm (Windows Native Blood Terminal) — Specification

## Problem Statement

Running multiple AI coding agents (`agy`, `claude`, `codex`, `opencode`) simultaneously on Windows requires a terminal emulator that stays fast, uses minimal RAM and disk storage, and supports multi-tab workflows cleanly. Existing options force undesirable trade-offs: Electron/web-based terminals consume hundreds of megabytes of RAM, WSL2-hosted terminals or `tmux` add 500 MB–2 GB+ of VM overhead and break native Windows tool ergonomics, and lightweight single-window terminals lack native multi-tabbing and quick agent launching.

## Solution

Build **TinyTerm**, a native x86_64 Windows multi-tab terminal emulator written in **Blood** (`anomalyco/blood`). Each tab hosts its own native Windows **ConPTY** session inside a single lightweight process rendered via Blood's native Windows UI layer (Direct3D 12 + DirectWrite). Users get instant multi-tab management, one-click/one-shortcut launching for PowerShell and AI coding agents, bounded scrollback memory so long agent streams never bloat RAM, and full modern TUI protocol fidelity without needing `tmux` or WSL.

## User Stories

1. As a Windows developer, I want to launch TinyTerm as a single native Windows executable with no Electron or WSL dependency, so that startup is instant and storage footprint stays minimal.
2. As a Windows developer, I want TinyTerm to open a default PowerShell tab (`pwsh` if available, falling back to `powershell` or `cmd`) automatically on launch, so that I can start working immediately.
3. As an AI-agent user, I want to open multiple independent shell tabs inside one window, so that I can run `claude`, `codex`, `opencode`, and `agy` side-by-side without `tmux`.
4. As an AI-agent user, I want to open a new shell tab with a keyboard shortcut (`Ctrl+Shift+T`) or by clicking a `+` button in the tab bar, so that creating workspaces takes under a second.
5. As an AI-agent user, I want quick-launch menu items and keyboard shortcuts (`Ctrl+Alt+1` through `Ctrl+Alt+4`) to open dedicated tabs for `claude`, `codex`, `opencode`, and `agy`, so that I do not have to type launch commands repeatedly.
6. As an AI-agent user, I want agent tabs launched via PowerShell with `-NoExit` semantics, so that my Windows PATH/npm shims resolve properly and I can still read error output if an agent exits.
7. As a Windows developer, I want to switch between tabs using `Ctrl+Tab`, `Ctrl+Shift+Tab`, `Ctrl+1` through `Ctrl+9`, or by clicking a tab, so that I can jump between running agents effortlessly.
8. As a Windows developer, I want to close the current tab with `Ctrl+Shift+W` or a tab's `×` close button, so that finished sessions free their memory immediately.
9. As a Windows developer, I want closing a tab (or the whole window) to cleanly terminate its ConPTY and child shell process, so that no orphaned `conhost.exe` or background agent processes remain running.
10. As a Windows developer, I want closing the last remaining tab to exit the application cleanly, so that I am not left staring at an empty window.
11. As an AI-agent user, I want each tab's title in the tab bar to update dynamically when a program sends OSC `0` or OSC `2` title sequences, so that I can tell at a glance what each agent is doing.
12. As an AI-agent user, I want full 24-bit TrueColor (`SGR 38;2;r;g;b` and `48;2;r;g;b`), 256-color, and 16-color ANSI support, so that agent diffs, syntax highlighting, and status bars render accurately.
13. As an AI-agent user, I want bold, dim, italic, underline, and inverse text attributes to render distinctly, so that TUI hierarchy and prompts are readable.
14. As an AI-agent user, I want full UTF-8 decoding including multi-byte sequences split across pipe read boundaries, so that Unicode box-drawing characters, icons, and non-ASCII text never corrupt.
15. As an AI-agent user, I want wide characters (CJK and emoji) to occupy two columns cleanly without shifting neighboring columns, so that TUI tables and borders stay aligned.
16. As an AI-agent user, I want full Alternate Screen Buffer (`?1049h` / `?1049l`) support, so that full-screen agent TUIs (`opencode`, `codex`, `vim`) restore my previous shell output cleanly when they exit.
17. As an AI-agent user, I want Synchronized Output (`?2026h` / `?2026l`) support, so that rapid token streaming and TUI redraws never flicker or tear mid-frame.
18. As an AI-agent user, I want cursor visibility (`?25h` / `?25l`), cursor positioning, scroll regions (DECSTBM), and insert/delete line/character operations to work accurately, so that interactive menus and progress spinners render in place.
19. As an AI-agent user, I want SGR mouse reporting (`?1000h`, `?1002h`, `?1006h`) forwarded to TUI apps when enabled, so that clicking and scrolling inside `opencode` or `claude` works natively.
20. As a Windows developer, I want scrollback history capped to a bounded ring buffer (default 5,000 lines per tab), so that hours of heavy AI-agent output never cause unbounded RAM growth.
21. As a Windows developer, I want to scroll up and down through scrollback history using the mouse wheel when not in an alternate-screen mouse-capturing TUI, so that I can inspect earlier agent responses.
22. As a Windows developer, I want to select text with the mouse and copy it to the Windows clipboard (`Ctrl+Shift+C`), so that I can grab code snippets or error logs from agent output.
23. As a Windows developer, I want to paste multi-line text from the Windows clipboard (`Ctrl+Shift+V` or right-click) with Bracketed Paste (`?2004h`) framing when requested by the app, so that pasting multi-line prompts into AI agents does not accidentally submit line-by-line.
24. As a Windows developer, I want resizing the window to recalculate column/row dimensions and notify every tab's ConPTY (`ResizePseudoConsole`), so that all running agents adapt to the new window size without clipping.
25. As a Windows developer, I want crisp DPI-aware font rendering with a dark default theme and font size zoom (`Ctrl++`, `Ctrl+-`, `Ctrl+0`), so that text remains sharp on 100%–200% Windows scaling.
26. As a Windows developer, I want idle CPU usage to stay near 0% when no PTY output or user input is arriving, so that TinyTerm does not drain battery or steal CPU from local builds.

## Implementation Decisions

- **Language & Target:** Built in **Blood** (`anomalyco/blood`) targeting native Windows (`x86_64-pc-windows-msvc`), avoiding WSL2 VM memory overhead.
- **No `tmux` Dependency:** Multi-tabbing is handled natively inside TinyTerm by managing up to 16 concurrent tab sessions in a single process rather than embedding a POSIX multiplexer.
- **Modular Architecture:** Five focused modules with clear boundaries:
  - **ConPTY Transport Module:** Uses Blood FFI (`allow_ffi = true`, `Ffi.links` against Windows system libraries) to wrap `CreatePipe`, `CreatePseudoConsole`, `ResizePseudoConsole`, `ClosePseudoConsole`, `CreateProcessW` with `PROC_THREAD_ATTRIBUTE_PSEUDOCONSOLE`, and async byte-stream reading/writing.
  - **Terminal Grid Module:** Fixed-size compact cell representation (codepoint, foreground color, background color, style flags) stored in a bounded 5,000-line ring buffer plus a separate alternate screen buffer.
  - **VT Parser Module:** Streaming UTF-8 decoder + ANSI/VT100/xterm state machine handling C0 controls, CSI sequences, SGR (16/256/TrueColor), DEC private modes (`?1`, `?25`, `?1049`, `?1000`, `?1002`, `?1006`, `?2004`, `?2026`), and OSC `0`/`2` titles.
  - **Tab Manager Module:** Owns the active tab list, lifecycle (create, switch, close, resize-all), default shell detection (`pwsh` → `powershell` → `cmd`), and AI-agent quick-launch presets (`claude`, `codex`, `opencode`, `agy`).
  - **UI & Input Module:** Built on Blood's native Windows UI layer (`pkg/ui` via Direct3D 12 + DirectWrite) rendering the top tab bar, launcher menu, and active terminal viewport, and translating Win32 keyboard/mouse/clipboard events into VT sequences or tab actions.
- **Effect-Driven Service Boundary:** OS dependencies (ConPTY pipe I/O, process spawning, clipboard) are declared through Blood service capabilities (`needs { ... }`) so the entire terminal engine can be tested deterministically without spawning live OS processes in unit tests.
- **Synchronized Output Coalescing:** While `?2026h` is active on a tab, incoming VT updates mutate the grid without triggering intermediate UI repaints; repaint fires immediately upon `?2026l`.

## Testing Decisions

- **What Makes a Good Test:** Tests assert external observable behavior only (visible viewport text, resolved cell colors/attributes, cursor coordinates, tab titles, scrollback line retention, active tab state, and VT bytes emitted to the PTY)—never private parser states or internal ring-buffer indices.
- **Primary Testing Seam (Single High-Level Seam):** `TerminalSession` (combining Tab Manager + VT Parser + Terminal Grid behind an injected in-memory PTY service).
  - Driving raw byte streams into `TerminalSession` and asserting rendered viewport cells/titles/scrollback verifies UTF-8 splitting, TrueColor, alternate screen switching, synchronized output coalescing, resize behavior, and bounded 5,000-line memory caps in one place.
  - Driving keyboard, paste, mouse, and tab-shortcut events into `TerminalSession` and asserting emitted PTY bytes and active tab index verifies input encoding, bracketed paste framing, and tab switching.
- **Secondary Integration Seam (Windows OS Smoke Test):** A thin live-ConPTY integration test spawning a real Windows shell command to confirm `CreatePseudoConsole` pipe round-trip and clean process teardown on close.
- **Prior Art:** Greenfield repository (no existing tests yet); tests will use Blood's built-in `blood test` runner.

## Out of Scope

- Split panes within a single tab (deferred to Phase 2).
- Clipboard image paste (pasting screenshots/images from the Windows clipboard directly into AI agents — deferred to Phase 2).
- Persistent user configuration file (`toml`/`json`) and custom theme editor (deferred to Phase 2).
- Session detachment/reattachment across process restarts (daemon mode).
- Terminal image protocols (Sixel, Kitty graphics protocol) and ligature shaping.
- macOS or Linux windowing targets (Windows-only for Phase 1).
- Pure C implementation (removed from Phase 1 scope; may be revisited later for comparison).

## Further Notes

- Blood's Windows support (`x86_64-pc-windows-msvc`) is currently in preview/pre-alpha and requires installing the Blood CLI (`install.ps1`) and LLVM (`clang` 16+ / `lld-link`) alongside the already-installed MSVC Build Tools (`Visual Studio 18` + WinSDK `10.0.26100.0`).
- If any `pkg/ui` Windows preview gap blocks custom cell-grid rendering or keyboard capture during implementation, Blood's FFI layer allows falling back to direct Win32 windowing while keeping the rest of the Blood codebase intact.
