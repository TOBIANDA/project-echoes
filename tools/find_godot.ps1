param(
    [string]$ProjectDir = ""
)

$ErrorActionPreference = "SilentlyContinue"

if ([string]::IsNullOrWhiteSpace($ProjectDir)) {
    $ProjectDir = Split-Path -Parent $PSScriptRoot
}
$cacheFile = Join-Path $ProjectDir ".godot_path.txt"

function Test-ValidGodotExe([string]$Path) {
    if ([string]::IsNullOrWhiteSpace($Path)) { return $false }
    $clean = $Path.Trim().Trim('"')
    if (-not (Test-Path -LiteralPath $clean -PathType Leaf)) { return $false }
    $name = [System.IO.Path]::GetFileName($clean).ToLowerInvariant()
    if (-not $name.EndsWith(".exe")) { return $false }
    if ($name -match "setup|install|uninstall|crash|updater") { return $false }
    return $true
}

function Resolve-NonConsoleSibling([string]$Path) {
    $clean = $Path.Trim().Trim('"')
    if ($clean -match "_console\.exe$") {
        $gui = $clean -replace "_console\.exe$", ".exe"
        if (Test-Path -LiteralPath $gui -PathType Leaf) { return $gui }
    }
    return $clean
}

# 1. Explicit GODOT_PATH environment variable
if (Test-ValidGodotExe $env:GODOT_PATH) {
    Write-Output (Resolve-NonConsoleSibling $env:GODOT_PATH)
    exit 0
}

# 2. Local cached path for this machine (.godot_path.txt, gitignored)
if (Test-Path -LiteralPath $cacheFile -PathType Leaf) {
    $cached = (Get-Content -LiteralPath $cacheFile -TotalCount 1)
    if (Test-ValidGodotExe $cached) {
        Write-Output (Resolve-NonConsoleSibling $cached)
        exit 0
    }
}

# 3. System PATH lookup (godot4, godot, Godot_v4*)
foreach ($cmdName in @("godot4", "godot", "godot-4", "Godot_v4.7.1-stable_win64.exe", "Godot")) {
    $cmd = Get-Command $cmdName -CommandType Application -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($cmd -and (Test-ValidGodotExe $cmd.Source)) {
        Write-Output (Resolve-NonConsoleSibling $cmd.Source)
        exit 0
    }
}

# 4. Scan common Windows directories (fast bounded depth, zero hardcoded usernames)
$searchRoots = @(
    (Join-Path $env:USERPROFILE "Downloads"),
    (Join-Path $env:USERPROFILE "Desktop"),
    (Join-Path $env:USERPROFILE "Documents"),
    (Join-Path $env:LOCALAPPDATA "Programs"),
    (Join-Path $env:LOCALAPPDATA "Microsoft\WinGet\Links"),
    (Join-Path $env:LOCALAPPDATA "Microsoft\WinGet\Packages"),
    (Join-Path $env:USERPROFILE "scoop\apps\godot"),
    (Join-Path $env:ProgramFiles "Godot"),
    $env:ProgramFiles,
    (Join-Path ${env:ProgramFiles(x86)} "Steam\steamapps\common"),
    "C:\Godot",
    "D:\Godot",
    "C:\Tools",
    "D:\Tools"
) | Where-Object { -not [string]::IsNullOrWhiteSpace($_) -and (Test-Path -LiteralPath $_ -PathType Container) } | Select-Object -Unique

$candidates = New-Object System.Collections.Generic.List[object]

function Add-CandidatesInDir([string]$Dir, [int]$Depth) {
    if ($Depth -lt 0) { return }
    $exes = Get-ChildItem -LiteralPath $Dir -Filter "*godot*.exe" -File -ErrorAction SilentlyContinue
    foreach ($f in $exes) {
        $n = $f.Name.ToLowerInvariant()
        if ($n -match "setup|install|uninstall|crash|updater|_console\.exe$") { continue }
        # Score candidates: prefer Godot 4.7+, then Godot 4.x, then newer write time
        $verScore = 0
        if ($f.Name -match "v?(\d+)\.(\d+)(?:\.(\d+))?") {
            $maj = [int]$Matches[1]
            $min = [int]$Matches[2]
            $pat = if ($Matches[3]) { [int]$Matches[3] } else { 0 }
            $verScore = ($maj * 10000) + ($min * 100) + $pat
        } elseif ($n -match "godot4") {
            $verScore = 40000
        } else {
            $verScore = 10000
        }
        $candidates.Add([PSCustomObject]@{
            FullName = $f.FullName
            Score    = $verScore
            Modified = $f.LastWriteTimeUtc
        })
    }
    if ($Depth -gt 0) {
        $subDirs = Get-ChildItem -LiteralPath $Dir -Directory -ErrorAction SilentlyContinue
        foreach ($sd in $subDirs) {
            $sn = $sd.Name.ToLowerInvariant()
            # Only recurse into Godot-related folders or top-level Downloads/Desktop/Documents subfolders
            if ($Depth -ge 2 -or $sn -match "godot|engine|game|bin|current") {
                Add-CandidatesInDir $sd.FullName ($Depth - 1)
            }
        }
    }
}

foreach ($root in $searchRoots) {
    $maxDepth = if ($root -eq $env:ProgramFiles) { 1 } else { 2 }
    Add-CandidatesInDir $root $maxDepth
}

if ($candidates.Count -gt 0) {
    $best = $candidates | Sort-Object -Property @{Expression = "Score"; Descending = $true}, @{Expression = "Modified"; Descending = $true} | Select-Object -First 1
    try { Set-Content -LiteralPath $cacheFile -Value $best.FullName -Encoding UTF8 } catch {}
    Write-Output $best.FullName
    exit 0
}

# 5. Interactive Windows File Picker fallback (only if Godot is in an unusual custom folder)
try {
    Add-Type -AssemblyName System.Windows.Forms
    $dlg = New-Object System.Windows.Forms.OpenFileDialog
    $dlg.Title = "Select Godot 4 Executable (Godot_v4*.exe)"
    $dlg.Filter = "Godot Executable (*.exe)|*godot*.exe;*.exe|All Files (*.*)|*.*"
    $dlg.InitialDirectory = Join-Path $env:USERPROFILE "Downloads"
    if ($dlg.ShowDialog() -eq [System.Windows.Forms.DialogResult]::OK) {
        $picked = Resolve-NonConsoleSibling $dlg.FileName
        if (Test-ValidGodotExe $picked) {
            try { Set-Content -LiteralPath $cacheFile -Value $picked -Encoding UTF8 } catch {}
            Write-Output $picked
            exit 0
        }
    }
} catch {}

exit 1
