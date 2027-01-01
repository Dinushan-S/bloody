# 03: Bounded Scrollback, Resize & Clipboard (Bracketed Paste)

**What to build:** Add bounded 5,000-line ring-buffer scrollback per tab (preventing unbounded RAM growth during long AI-agent sessions), mouse-wheel history scrolling, live window resize propagation to ConPTY (`ResizePseudoConsole`), mouse text selection with Windows clipboard copy (`Ctrl+Shift+C`), and clipboard paste (`Ctrl+Shift+V` and right-click) with Bracketed Paste (`?2004h`) framing so multi-line prompts paste safely into AI agents.

**Blocked by:** 01: Blood Windows Bootstrap & Single-Shell Tracer Bullet

**Status:** ready-for-agent

- [ ] Streaming 10,000+ lines of output caps retained scrollback at 5,000 lines with stable memory usage and no leaks.
- [ ] Mouse wheel scrolls smoothly through scrollback history on the primary screen and snaps back to live output on input.
- [ ] Resizing the window recalculates column/row dimensions, resizes the grid, and notifies ConPTY without crashing or clipping.
- [ ] Drag-selecting text and pressing `Ctrl+Shift+C` copies trimmed text to the Windows clipboard accurately.
- [ ] Pressing `Ctrl+Shift+V` (or right-clicking) pastes Windows clipboard text into the PTY, wrapped in Bracketed Paste markers whenever `?2004h` is enabled.
- [ ] Ring-buffer wraparound, resize, selection extraction, and bracketed paste framing are verified via `TerminalSession` tests in `blood test`.
