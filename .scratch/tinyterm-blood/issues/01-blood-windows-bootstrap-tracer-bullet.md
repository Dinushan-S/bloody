# 01: Blood Windows Bootstrap & Single-Shell Tracer Bullet

**What to build:** Set up the Blood toolchain and LLVM on Windows (`x86_64-pc-windows-msvc`), initialize the TinyTerm Blood package, and deliver a working native Windows window hosting a single live PowerShell ConPTY session (`pwsh` with fallback to `powershell` and `cmd`). Users can type commands, see plain output rendered in the window, and close the window cleanly without leaving orphaned child processes. Establish the `TerminalSession` test seam (injectable in-memory PTY service) and a live Windows ConPTY smoke test.

**Blocked by:** None (can start immediately)

**Status:** ready-for-agent

- [ ] Blood CLI (`blood --version`) and Windows linker toolchain (`clang` / `lld-link`) are installed and `blood build` succeeds natively on Windows.
- [ ] Launching TinyTerm opens a native dark-themed Windows window running a live default shell over Windows ConPTY.
- [ ] Typing commands and pressing Enter sends bytes to ConPTY and renders returned plain text + newlines in the window.
- [ ] Closing the window cleanly terminates the ConPTY and child shell with zero orphaned `conhost.exe` or shell processes.
- [ ] `blood test` passes both an in-memory `TerminalSession` seam test and a live ConPTY echo/teardown smoke test.
