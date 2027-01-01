# 04: Multi-Tab Bar, OSC Titles & AI-Agent Quick Launcher

**What to build:** Add native multi-tab management (up to 16 concurrent ConPTY tabs in one process, no `tmux` needed) with a compact top tab bar (`+`, `×`, active tab highlight), dynamic tab titles driven by OSC `0` and OSC `2`, full keyboard navigation (`Ctrl+Shift+T`, `Ctrl+Shift+W`, `Ctrl+Tab`, `Ctrl+Shift+Tab`, `Ctrl+1` through `Ctrl+9`), and one-shortcut / menu quick launching for `claude`, `codex`, `opencode`, and `agy` (`Ctrl+Alt+1` through `Ctrl+Alt+4`) via PowerShell with `-NoExit` semantics.

**Blocked by:** 01: Blood Windows Bootstrap & Single-Shell Tracer Bullet

**Status:** ready-for-agent

- [ ] Users can create, switch between, and close up to 16 independent ConPTY tabs via keyboard shortcuts or tab-bar clicks.
- [ ] Closing a tab cleanly tears down only that tab's ConPTY and child process; closing the last remaining tab exits TinyTerm cleanly.
- [ ] Quick-launch menu items and `Ctrl+Alt+1`..`4` open dedicated tabs running `claude`, `codex`, `opencode`, and `agy` through PowerShell so Windows PATH/npm shims resolve and errors remain visible on exit.
- [ ] OSC `0` and OSC `2` escape sequences dynamically update the corresponding tab's title in the tab bar.
- [ ] Tab creation, switching, closing, OSC title updates, and resize-all propagation are verified via `TerminalSession` tests in `blood test`.
