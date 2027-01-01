# Builds build\bloody.exe against a trimmed copy of Blood's `ui` library (~11 MB less RAM).
# Trade-off: the smaller glyph atlas drops characters somewhere between 1,000 and 2,000
# different ones on screen at once (13 pt); the limit is lower at bigger zoom.
# Plain `blood build` still works and uses the stock library.
# On a Blood upgrade: change $tag and $commit (package.lock lists the new commit). The script stops if a patched line no longer matches.
$ErrorActionPreference = 'Stop'
$tag = 'v0.0.30'
$commit = 'c28f09053cb2fdabfd3bd6ee6aa8222ad3614309' # tags can be moved, commits cannot
# Blood refuses a package cache inside the project, so the work folder lives here.
$work = Join-Path $env:LOCALAPPDATA "bloody-slim\$tag"
$lib = Join-Path $work 'blood'
$app = Join-Path $work 'app'

function Invoke-Native([scriptblock]$Cmd) { & $Cmd; if ($LASTEXITCODE -ne 0) { throw "failed: $Cmd" } }

# file, stock line, trimmed line
$patches = @(
    @('pkg/ui/win/ui_win.h',     '#define UI_ATLAS_DIM         2048u', '#define UI_ATLAS_DIM         1024u'),
    @('pkg/ui/win/d3d12_win.c',  '#define RING_COUNT            3u',   '#define RING_COUNT            2u'),
    @('pkg/ui/win/d3d12_win.c',  '#define SWAPCHAIN_BUFFERS     3u',   '#define SWAPCHAIN_BUFFERS     2u')
)

if (-not (Test-Path (Join-Path $work 'patched'))) {
    if (Test-Path $work) { Remove-Item $work -Recurse -Force }
    New-Item -ItemType Directory $work | Out-Null
    Invoke-Native { git -c advice.detachedHead=false clone -q --depth 1 --no-checkout --branch $tag https://github.com/anomalyco/blood.git $lib }
    $got = git -C $lib rev-parse "$tag^{commit}"
    if ($got -ne $commit) { throw "$tag is $got, expected $commit. Not building." }
    Invoke-Native { git -C $lib sparse-checkout set pkg/ui/win }
    Invoke-Native { git -C $lib -c advice.detachedHead=false checkout -q $commit }
    foreach ($p in $patches) {
        $file = Join-Path $lib $p[0]
        $text = [IO.File]::ReadAllText($file)
        if (($text -split [regex]::Escape($p[1])).Count -ne 2) { throw "patch no longer matches in $($p[0]): $($p[1])" }
        [IO.File]::WriteAllText($file, $text.Replace($p[1], $p[2]))
    }
    Invoke-Native { git -C $lib -c user.name=slim -c user.email=slim@localhost commit -qam 'trim ui buffers' }
    Invoke-Native { git -C $lib tag -f $tag | Out-Null }
    New-Item -ItemType File (Join-Path $work 'patched') | Out-Null
}

# Separate source copy and cache, so the repo's package.lock and the shared cache stay stock.
if (Test-Path $app) { Remove-Item $app -Recurse -Force }
New-Item -ItemType Directory $app | Out-Null
Copy-Item (Join-Path $PSScriptRoot 'src'), (Join-Path $PSScriptRoot 'package.blood'), (Join-Path $PSScriptRoot 'bloody.ico') $app -Recurse
$old = $env:BLOOD_PKG_OFFICIAL_REPO, $env:BLOOD_PKG_CACHE
Push-Location $app
try {
    $env:BLOOD_PKG_OFFICIAL_REPO = $lib
    $env:BLOOD_PKG_CACHE = Join-Path $work 'cache'
    Invoke-Native { blood pkg lock }
    Invoke-Native { blood build -o (Join-Path $PSScriptRoot 'build\bloody.exe') }
} finally {
    Pop-Location
    $env:BLOOD_PKG_OFFICIAL_REPO, $env:BLOOD_PKG_CACHE = $old
}
