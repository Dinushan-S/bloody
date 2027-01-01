# 05: SGR Mouse Forwarding, DPI/Font Zoom & Release Verification

**What to build:** Complete interactive TUI polish and final release verification: forward SGR mouse events (`?1000`, `?1002`, `?1006`) when requested by AI-agent TUIs, add per-monitor DPI scaling and font size zoom (`Ctrl++`, `Ctrl+-`, `Ctrl+0`), refine the dark theme and idle CPU behavior (0% CPU when idle), and verify the final release binary size, idle working-set RAM, and clean multi-tab agent runs on Windows.

**Blocked by:** 02: AI-Agent TUI Rendering (TrueColor, UTF-8, Alt Screen, Sync Output), 03: Bounded Scrollback, Resize & Clipboard (Bracketed Paste), 04: Multi-Tab Bar, OSC Titles & AI-Agent Quick Launcher

**Status:** ready-for-agent

- [ ] Clicking, dragging, and scrolling inside mouse-enabled TUI apps emits valid SGR mouse escape sequences (`?1006`) to the active PTY.
- [ ] Font zoom shortcuts (`Ctrl++`, `Ctrl+-`, `Ctrl+0`) and Windows DPI scaling keep text crisp and recalculate grid dimensions + ConPTY size cleanly.
- [ ] Idle CPU usage remains near 0% when no PTY output or user input occurs.
- [ ] Release build (`blood build`) succeeds, `blood test` passes 100%, and measured `.exe` size + idle working-set RAM are recorded in a walkthrough.
- [ ] Manual multi-tab verification with PowerShell and locally installed AI agents confirms clean rendering, input, paste, resize, and zero leaked child processes.
