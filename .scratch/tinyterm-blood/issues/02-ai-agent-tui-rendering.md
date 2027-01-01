# 02: AI-Agent TUI Rendering (TrueColor, UTF-8, Alt Screen, Sync Output)

**What to build:** Upgrade TinyTerm's VT parser, cell grid, and renderer so modern AI coding agent TUIs (`claude`, `codex`, `opencode`, `agy`) render accurately and without flicker: 16/256/24-bit TrueColor, bold/dim/italic/underline/inverse text styles, streaming UTF-8 decoding across split pipe chunks, double-width CJK and emoji cell alignment, cursor positioning/visibility, scroll regions, insert/delete lines and characters, Alternate Screen Buffer (`?1049`), and Synchronized Output (`?2026`) paint coalescing.

**Blocked by:** 01: Blood Windows Bootstrap & Single-Shell Tracer Bullet

**Status:** ready-for-agent

- [ ] 16-color, 256-color, and 24-bit TrueColor foreground and background SGR sequences render with accurate colors.
- [ ] Bold, dim, italic, underline, and inverse cell attributes render distinctly.
- [ ] Multi-byte UTF-8 sequences split across consecutive PTY read chunks decode cleanly without replacement characters or corruption, and wide characters occupy two columns properly.
- [ ] Entering and leaving the Alternate Screen Buffer (`?1049h` / `?1049l`) isolates full-screen TUIs and restores prior primary screen contents and cursor position on exit.
- [ ] Synchronized Output (`?2026h` / `?2026l`) suppresses intermediate repaints until the frame closes, preventing streaming flicker.
- [ ] All behaviors above are covered by `TerminalSession` seam tests in `blood test`.
