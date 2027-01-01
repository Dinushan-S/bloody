<h1 align="center">Bloody</h1>

<p align="center">
  A small, native Windows terminal for running several AI coding agents at once.
  <br>
  <a href="#features">Features</a> ·
  <a href="#download">Download</a> ·
  <a href="#build-from-source">Build</a> ·
  <a href="#keyboard-and-mouse">Shortcuts</a> ·
  <a href="#configuration">Configuration</a> ·
  <a href="#contributing">Contributing</a>
</p>

<p align="center">
  <img src="docs/screenshot.png" alt="Bloody with one tab split into three panes, showing a git log, a diff summary and search results" width="800">
</p>

## About

Bloody is a terminal emulator for Windows with tabs, split panes and a view that shows
every open terminal at the same time. It is made for running command-line agents such as
Claude Code, Codex and OpenCode side by side, without WSL, `tmux` or Electron.

It is written in [Blood](https://github.com/anomalyco/blood), draws with Direct3D 12 and
DirectWrite, and runs each shell in its own Windows ConPTY session. The program is a single
file of about 3.5 MB and uses about 31 MB of RAM with one idle tab.

> [!NOTE]
> Bloody is an early version, tested on one Windows 11 PC. Blood itself is pre-alpha,
> so build with the version named below.

## Features

- **Tabs and split panes**, up to 16 terminals in one window.
- **See everything at once:** show all open terminals side by side, stacked or in a grid.
- **Image paste:** paste a screenshot, and Bloody saves it as a PNG and types the path, so an
  agent can read it.
- **Built for agents:** 24-bit colour, full-screen programs, mouse reporting, flicker-free
  redraws and multi-line paste.
- **Low memory:** 5,000 lines of scrollback per terminal, compressed while idle.
- **Themes:** dark or light, your own colours, and an optional see-through window.

## Download

**[Download bloody.exe](https://github.com/Dinushan-S/bloody/releases/latest/download/bloody.exe)**
(3.5 MB). There is no installer: put the file anywhere and open it.

You need:

- 64-bit Windows 11 and a CPU with AVX2 (most PCs since about 2015). Windows 10 is untested.
- The Microsoft Visual C++ runtime. Many PCs already have it. If Windows says
  `VCRUNTIME140.dll` was not found, install
  [vc_redist.x64.exe](https://aka.ms/vs/17/release/vc_redist.x64.exe).

The file is not code-signed, so Windows SmartScreen may warn you the first time. To check that
your download is the published file, compare this with the SHA-256 on the
[release page](https://github.com/Dinushan-S/bloody/releases/latest):

```powershell
Get-FileHash .\bloody.exe
```

If you would rather not run a downloaded program, build it yourself.

## Build from source

### Requirements

- 64-bit Windows 11
- [Git](https://git-scm.com/download/win)
- LLVM with Clang 16 or newer and `lld-link`: `winget install LLVM.LLVM`
- [Visual Studio Build Tools](https://visualstudio.microsoft.com/downloads/) with the
  **Desktop development with C++** workload and a Windows SDK
- Blood 0.0.30. Download
  [`install.ps1`](https://raw.githubusercontent.com/anomalyco/blood/v0.0.30/tools/install/install.ps1),
  read it, then run:

  ```powershell
  powershell -ExecutionPolicy Bypass -File install.ps1 -Version 0.0.30
  ```

More detail is in
[Blood's Windows guide](https://github.com/anomalyco/blood/blob/v0.0.30/docs/windows-bootstrap.md).

### Build

Open a new PowerShell window:

```powershell
git clone https://github.com/Dinushan-S/bloody.git
cd bloody
powershell -ExecutionPolicy Bypass -File build-slim.ps1
.\build\bloody.exe
```

The first build takes a few minutes. You can move `bloody.exe` anywhere.

### Which build to use

| Command | Result | RAM, one idle tab | Trade-off |
|---|---|---|---|
| `build-slim.ps1` (the download) | `build\bloody.exe` | 31 MB | Characters can go missing once 1,000 to 2,000 *different* ones are on screen, for example a full screen of Chinese. English text and code are fine. |
| `blood build` | `main.exe` | 43 MB | None |

RAM is the private working set, the number Task Manager shows, measured on one PC. It does not
include the shell: about 3 MB for `cmd` and 23 MB for PowerShell.

`build-slim.ps1` downloads a fixed version of Blood's `ui` library into
`%LOCALAPPDATA%\bloody-slim` and makes three of its buffers smaller. Your Blood install is not
changed.

## Keyboard and mouse

| Action | Shortcut |
|---|---|
| New tab (`cmd`) | `Ctrl+Shift+T` or the `+` button |
| New PowerShell tab | the `pws` button |
| Close pane | `Ctrl+Shift+W` |
| Close tab | the `x` on the tab |
| Next / previous tab | `Ctrl+Tab` / `Ctrl+Shift+Tab` |
| Go to tab 1 to 9 | `Ctrl+1` to `Ctrl+9` |
| Split right / down | `Alt+Shift+Plus` / `Alt+Shift+Minus` |
| Move between panes | `Alt+Arrow` or click |
| Show all terminals | the three layout buttons at the top right; click the lit one to go back to tabs |
| Copy | select, then `Ctrl+Shift+C` or right-click |
| Paste text or an image | `Ctrl+V`, `Ctrl+Shift+V`, or right-click with nothing selected |
| Font size up / down / reset | `Ctrl+Plus` / `Ctrl+Minus` / `Ctrl+0` |

To start an agent, open a tab and type its command, such as `claude`.

Good to know:

- Bloody uses `Ctrl+V` and right-click itself, so programs inside it do not receive them.
- A pane closes when its shell exits.
- Pasted images stay in `%TEMP%` as `bloody-<time>.png` until you delete them.

## Configuration

Bloody creates `%APPDATA%\Bloody\config.json` the first time it runs. Restart Bloody after
editing it.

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
| `transparent` | `true` or `false`; the checkbox in the window changes it too | `true` |
| `opacity` | `0.1` to `1.0`, used when `transparent` is on | `0.8` |
| `font_size` | `9` to `28` | `13` |
| `colors.background`, `foreground`, `cursor` | `"#RRGGBB"`, or `""` for the theme's colour | `""` |
| `colors.ansi` | up to 16 `"#RRGGBB"` colours, in ANSI order | `[]` |

If the file has an error, Bloody says so in the tab bar, uses the defaults and leaves your file
alone.

## Not supported yet

- Dragging the line between panes
- Choosing which terminals a layout shows
- Changing the font, shortcuts or default shell
- Pasting an image *file* copied in File Explorer
- macOS and Linux

## Development

```powershell
blood test    # run the tests
blood build   # build main.exe with the standard ui library
```

| File | What it does |
|---|---|
| `src/main.blood` | Window, tab bar, input and the main loop |
| `src/session.blood` | Tabs, panes, layouts and shortcuts |
| `src/config.blood` | Reads and writes the config file |
| `src/win.c` | See-through window and clipboard images |
| `build-slim.ps1` | The low-memory build |

[`SPEC.md`](SPEC.md) and [`PLAN.md`](PLAN.md) are the original design notes, from when the
project was called TinyTerm. Where they differ from this README, the README is right.

## Contributing

Bloody is open source but **not open to code contributions**: pull requests are limited to the
maintainer. Bug reports and ideas are welcome as
[issues](https://github.com/Dinushan-S/bloody/issues), and you are free to fork it. See
[CONTRIBUTING.md](CONTRIBUTING.md).

## License

[MIT](LICENSE). Bloody is built with [Blood](https://github.com/anomalyco/blood), also MIT. If you
share a built `bloody.exe`, include Blood's
[license](https://github.com/anomalyco/blood/blob/v0.0.30/LICENSE) and
[third-party notices](https://github.com/anomalyco/blood/blob/v0.0.30/THIRD-PARTY-NOTICES.md) with it.
