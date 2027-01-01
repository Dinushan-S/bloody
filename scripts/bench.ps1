# Reproducible Windows benchmark: Bloody vs installed Windows terminals.
# Measures:
#   1. App / install size (MB)
#   2. Launch-to-window time (ms, median of $Runs)
#   3. Private working set RAM at rest after $SettleSeconds s (MB, median of $Runs, Task Manager metric)
#
# Usage:
#   powershell -NoProfile -ExecutionPolicy Bypass -File scripts\bench.ps1
#   powershell -NoProfile -ExecutionPolicy Bypass -File scripts\bench.ps1 -Runs 5
param(
    [int]$Runs = 3,
    [double]$SettleSeconds = 4.0,
    [string]$BloodyExe = (Join-Path (Split-Path $PSScriptRoot -Parent) 'build\bloody.exe')
)

$ErrorActionPreference = 'Stop'

Add-Type -TypeDefinition @"
using System;
using System.Collections.Generic;
using System.Runtime.InteropServices;
public static class BenchWin32 {
    public const uint WM_CLOSE = 0x0010;

    [DllImport("user32.dll")]
    public static extern bool IsWindowVisible(IntPtr hWnd);

    [DllImport("user32.dll")]
    public static extern uint GetWindowThreadProcessId(IntPtr hWnd, out uint lpdwProcessId);

    [DllImport("user32.dll")]
    public static extern bool PostMessage(IntPtr hWnd, uint Msg, IntPtr wParam, IntPtr lParam);

    public delegate bool EnumWindowsProc(IntPtr hWnd, IntPtr lParam);

    [DllImport("user32.dll")]
    public static extern bool EnumWindows(EnumWindowsProc lpEnumFunc, IntPtr lParam);

    public static IntPtr FindVisibleWindow(int pid) {
        IntPtr found = IntPtr.Zero;
        EnumWindows((hWnd, lParam) => {
            if (!IsWindowVisible(hWnd)) return true;
            uint winPid;
            GetWindowThreadProcessId(hWnd, out winPid);
            if ((int)winPid == pid) {
                found = hWnd;
                return false;
            }
            return true;
        }, IntPtr.Zero);
        return found;
    }

    public static List<IntPtr> ListVisibleWindowsForPids(int[] pids) {
        var set = new HashSet<int>(pids);
        var list = new List<IntPtr>();
        EnumWindows((hWnd, lParam) => {
            if (!IsWindowVisible(hWnd)) return true;
            uint winPid;
            GetWindowThreadProcessId(hWnd, out winPid);
            if (set.Contains((int)winPid)) {
                list.Add(hWnd);
            }
            return true;
        }, IntPtr.Zero);
        return list;
    }
}
"@

function Get-Median([double[]]$Values) {
    $sorted = $Values | Sort-Object
    $n = $sorted.Count
    if ($n -eq 0) { return $null }
    if ($n % 2 -eq 1) { return $sorted[[int][Math]::Floor($n / 2)] }
    return ($sorted[$n / 2 - 1] + $sorted[$n / 2]) / 2.0
}

function Get-PrivateWorkingSetMB([int]$ProcessId) {
    $wmi = Get-CimInstance Win32_PerfFormattedData_PerfProc_Process -Filter "IDProcess = $ProcessId" -ErrorAction SilentlyContinue
    if ($wmi -and $wmi.WorkingSetPrivate) {
        return [Math]::Round($wmi.WorkingSetPrivate / 1MB, 1)
    }
    $p = Get-Process -Id $ProcessId -ErrorAction SilentlyContinue
    if ($p) {
        return [Math]::Round($p.WorkingSet64 / 1MB, 1)
    }
    return $null
}

function Get-FolderSizeMB([string]$Path) {
    if (-not $Path -or -not (Test-Path $Path)) { return $null }
    if ((Get-Item $Path).PSIsContainer) {
        $sum = (Get-ChildItem $Path -Recurse -File -ErrorAction SilentlyContinue | Measure-Object -Property Length -Sum).Sum
        return [Math]::Round($sum / 1MB, 1)
    }
    return [Math]::Round((Get-Item $Path).Length / 1MB, 1)
}

function Measure-Terminal {
    param(
        [string]$Name,
        [string]$Exe,
        [string[]]$Arguments,
        [string]$ProcessName,
        [double]$SizeMB
    )

    $launchTimes = @()
    $ramSamples = @()
    $note = ''

    for ($i = 1; $i -le $Runs; $i++) {
        $beforeProcs = @(Get-Process -Name $ProcessName -ErrorAction SilentlyContinue)
        $beforePids = @($beforeProcs | Select-Object -ExpandProperty Id)
        $beforeHwnds = if ($beforePids.Count -gt 0) {
            @([BenchWin32]::ListVisibleWindowsForPids($beforePids))
        } else {
            @()
        }

        $sw = [System.Diagnostics.Stopwatch]::StartNew()
        if ($Arguments -and $Arguments.Count -gt 0) {
            $proc = Start-Process -FilePath $Exe -ArgumentList $Arguments -PassThru
        } else {
            $proc = Start-Process -FilePath $Exe -PassThru
        }

        $newPid = $null
        $newHwnd = [IntPtr]::Zero
        $deadline = [DateTime]::UtcNow.AddSeconds(15)

        while ([DateTime]::UtcNow -lt $deadline) {
            # Prefer a brand-new process matching ProcessName
            $newProcs = @(Get-Process -Name $ProcessName -ErrorAction SilentlyContinue | Where-Object { $beforePids -notcontains $_.Id })
            foreach ($p in $newProcs) {
                $h = [BenchWin32]::FindVisibleWindow($p.Id)
                if ($h -ne [IntPtr]::Zero) {
                    $newPid = $p.Id
                    $newHwnd = $h
                    break
                }
            }
            if ($newHwnd -ne [IntPtr]::Zero) { break }

            # Fallback for single-instance hosts (e.g., WindowsTerminal when already open): detect a new window owned by a pre-existing PID
            if ($beforePids.Count -gt 0) {
                $nowHwnds = @([BenchWin32]::ListVisibleWindowsForPids($beforePids))
                foreach ($h in $nowHwnds) {
                    if ($beforeHwnds -notcontains $h) {
                        $newHwnd = $h
                        $note = 'shared existing host'
                        break
                    }
                }
                if ($newHwnd -ne [IntPtr]::Zero) { break }
            }

            Start-Sleep -Milliseconds 5
        }
        $sw.Stop()

        if ($newHwnd -eq [IntPtr]::Zero) {
            Write-Warning "$Name run $i did not show a visible window within 15 s."
            if ($proc -and -not $proc.HasExited -and ($beforePids -notcontains $proc.Id)) {
                Stop-Process -Id $proc.Id -Force -ErrorAction SilentlyContinue
            }
            continue
        }

        $launchTimes += [Math]::Round($sw.Elapsed.TotalMilliseconds, 0)
        Start-Sleep -Milliseconds ([int]($SettleSeconds * 1000))

        if ($newPid) {
            $ram = Get-PrivateWorkingSetMB -ProcessId $newPid
            if ($null -ne $ram) { $ramSamples += $ram }
            # Close our spawned window politely first, then force-stop only our new PID
            [BenchWin32]::PostMessage($newHwnd, [BenchWin32]::WM_CLOSE, [IntPtr]::Zero, [IntPtr]::Zero) | Out-Null
            Start-Sleep -Milliseconds 400
            if (Get-Process -Id $newPid -ErrorAction SilentlyContinue) {
                Stop-Process -Id $newPid -Force -ErrorAction SilentlyContinue
            }
        } else {
            # Existing single-instance host: close ONLY the new window we opened; never kill the host process
            [BenchWin32]::PostMessage($newHwnd, [BenchWin32]::WM_CLOSE, [IntPtr]::Zero, [IntPtr]::Zero) | Out-Null
        }

        Start-Sleep -Milliseconds 600
    }

    [PSCustomObject]@{
        Terminal  = $Name
        LaunchMs  = if ($launchTimes.Count) { [Math]::Round((Get-Median $launchTimes), 0) } else { $null }
        RamMB     = if ($ramSamples.Count)  { [Math]::Round((Get-Median $ramSamples), 1) }  else { $null }
        InstallMB = $SizeMB
        Runs      = $launchTimes.Count
        Note      = $note
    }
}

$targets = @()

if (Test-Path $BloodyExe) {
    $targets += @{
        Name        = 'Bloody (slim)'
        Exe         = $BloodyExe
        Arguments   = @()
        ProcessName = [IO.Path]::GetFileNameWithoutExtension($BloodyExe)
        SizeMB      = Get-FolderSizeMB $BloodyExe
    }
}

$wtPkg = $null
try { $wtPkg = Get-AppxPackage Microsoft.WindowsTerminal -ErrorAction SilentlyContinue | Select-Object -First 1 } catch {}
$wtCmd = Get-Command wt.exe -ErrorAction SilentlyContinue
if ($wtCmd) {
    $wtSize = if ($wtPkg -and $wtPkg.InstallLocation) { Get-FolderSizeMB $wtPkg.InstallLocation } else { $null }
    $wtVer = if ($wtPkg) { "Windows Terminal $($wtPkg.Version)" } else { 'Windows Terminal' }
    $targets += @{
        Name        = $wtVer
        Exe         = $wtCmd.Source
        Arguments   = @('-w', 'new', 'cmd.exe')
        ProcessName = 'WindowsTerminal'
        SizeMB      = $wtSize
    }
}

$wez = Get-Command wezterm-gui.exe -ErrorAction SilentlyContinue
if ($wez) {
    $targets += @{
        Name        = 'WezTerm'
        Exe         = $wez.Source
        Arguments   = @('start', '--', 'cmd.exe')
        ProcessName = 'wezterm-gui'
        SizeMB      = Get-FolderSizeMB (Split-Path $wez.Source -Parent)
    }
}

$alac = Get-Command alacritty.exe -ErrorAction SilentlyContinue
if ($alac) {
    $targets += @{
        Name        = 'Alacritty'
        Exe         = $alac.Source
        Arguments   = @('-e', 'cmd.exe')
        ProcessName = 'alacritty'
        SizeMB      = Get-FolderSizeMB (Split-Path $alac.Source -Parent)
    }
}

$os = (Get-CimInstance Win32_OperatingSystem).Caption
$cpu = (Get-CimInstance Win32_Processor | Select-Object -First 1).Name.Trim()
Write-Host "Machine: $os | $cpu | median of $Runs runs, $SettleSeconds s settle"
Write-Host ""

$results = foreach ($t in $targets) {
    Measure-Terminal @t
}

$results | Format-Table -AutoSize
