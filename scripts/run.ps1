# Unified code runner for Zed (Windows).
# Usage: run.ps1 <file>
#
# Picks the right toolchain from the file extension, compiles if needed and
# runs the program from the file's own directory. If a file named
# <stem>.in sits next to the source, it is piped to the program as stdin.

param([Parameter(Mandatory = $true)][string]$File)

if (-not (Test-Path -LiteralPath $File)) {
    Write-Host "[!] File not found: $File" -ForegroundColor Red
    exit 1
}

$File = (Resolve-Path -LiteralPath $File).Path
$Dir  = Split-Path -Parent $File
$Name = Split-Path -Leaf $File
$Stem = [IO.Path]::GetFileNameWithoutExtension($File)
$Ext  = [IO.Path]::GetExtension($File).ToLower()

# Compiled binaries go to %LOCALAPPDATA%\zed-run, keyed by source path, so
# source folders stay clean and same-named files in different folders don't
# clash. Not %TEMP%: antivirus (AVG, Avast) treats new unsigned exes run
# from Temp as suspicious. Add this folder to the antivirus exceptions.
$BuildDir = Join-Path $env:LOCALAPPDATA 'zed-run'
New-Item -ItemType Directory -Force -Path $BuildDir | Out-Null
$md5  = [Security.Cryptography.MD5]::Create()
$hash = -join ($md5.ComputeHash([Text.Encoding]::UTF8.GetBytes($File.ToLower()))[0..3] | ForEach-Object { $_.ToString('x2') })
$ExeBase = "$Stem-$hash"

# Newest existing build of this file, if any.
$Exe = Get-ChildItem -LiteralPath $BuildDir -File -ErrorAction SilentlyContinue |
    Where-Object { $_.Name.StartsWith("$ExeBase-") -and $_.Extension -eq '.exe' } |
    Sort-Object LastWriteTime -Descending |
    Select-Object -First 1 -ExpandProperty FullName

# Text piped to programs must not start with a BOM, or cin / Scanner read
# garbage. Windows PowerShell 5.1 prepends one when the console input
# encoding is UTF-8 with BOM (Windows' "Beta: Use Unicode UTF-8" option).
$Utf8NoBom = New-Object System.Text.UTF8Encoding $false
$OutputEncoding = $Utf8NoBom

$InputFile = Join-Path $Dir "$Stem.in"
if (-not (Test-Path -LiteralPath $InputFile)) { $InputFile = $null }

function Test-Cmd([string]$Cmd) {
    [bool](Get-Command $Cmd -ErrorAction SilentlyContinue)
}

function Find-Up([string]$Start, [string]$Target) {
    $d = $Start
    while ($d) {
        if (Test-Path -LiteralPath (Join-Path $d $Target)) { return $d }
        $parent = Split-Path -Parent $d
        if ($parent -eq $d) { break }
        $d = $parent
    }
    return $null
}

function Write-Fail([string]$Msg) {
    Write-Host "[!] $Msg" -ForegroundColor Red
    exit 1
}

# Rebuild only when the binary is missing or older than the source or any
# file it may pull in from its folder (or one level below): headers for
# C/C++, other .rs files (`mod foo;`) for Rust.
function Test-Stale {
    if (-not $Exe -or -not (Test-Path -LiteralPath $Exe)) { return $true }
    $built = (Get-Item -LiteralPath $Exe).LastWriteTime
    if ($Ext -eq '.rs') { $depExts = @('.rs') } else { $depExts = @('.h', '.hpp', '.hh') }
    $related = Get-ChildItem -LiteralPath $Dir -File -Recurse -Depth 1 -ErrorAction SilentlyContinue | Where-Object { $_.Extension -in $depExts }
    $deps = @(Get-Item -LiteralPath $File) + @($related)
    foreach ($d in $deps) { if ($d.LastWriteTime -gt $built) { return $true } }
    return $false
}

# Builds to a fresh file name every time ('{out}' in the arguments):
# overwriting an exe fails while antivirus is still scanning it after its
# last run. Older builds of the same source are removed when not locked.
function Invoke-Build([string]$Tool, [string[]]$ToolArgs) {
    if (-not (Test-Cmd $Tool)) { Write-Fail "$Tool is not installed or not on PATH." }
    if (-not (Test-Stale)) { return }
    $out = Join-Path $BuildDir ("$ExeBase-{0}.exe" -f (Get-Date -Format 'yyyyMMddHHmmssfff'))
    $ToolArgs = @($ToolArgs | ForEach-Object { if ($_ -eq '{out}') { $out } else { $_ } })
    Write-Host "[build] $Tool $($ToolArgs -join ' ')" -ForegroundColor DarkGray
    & $Tool @ToolArgs
    if ($LASTEXITCODE -ne 0) {
        Remove-Item -LiteralPath $out -Force -ErrorAction SilentlyContinue
        Write-Host ""
        Write-Host "[x] Build failed" -ForegroundColor Red
        exit $LASTEXITCODE
    }
    Get-ChildItem -LiteralPath $BuildDir -File -ErrorAction SilentlyContinue |
        Where-Object { $_.Name.StartsWith($ExeBase) -and $_.FullName -ne $out } |
        Remove-Item -Force -ErrorAction SilentlyContinue
    $script:Exe = $out
}

# Sets $script:Cmd / $script:CmdArgs to what should be run.
$Cmd = $null
$CmdArgs = @()
$WorkDir = $Dir
$Lang = $null

switch ($Ext) {
    { $_ -in '.cpp', '.cc', '.cxx', '.c++' } {
        $Lang = 'C++'
        Invoke-Build 'g++' @('-std=c++23', '-O2', '-Wall', $File, '-o', '{out}')
        $Cmd = $Exe
    }
    '.c' {
        $Lang = 'C'
        Invoke-Build 'gcc' @('-std=c17', '-O2', '-Wall', $File, '-o', '{out}', '-lm')
        $Cmd = $Exe
    }
    '.java' {
        $Lang = 'Java'
        # JDK 11+ runs a source file directly; JDK 22+ also compiles other
        # classes it references from the same folder.
        $Cmd = 'java'; $CmdArgs = @($File)
    }
    '.py' {
        $Lang = 'Python'
        $venvRoot = $null
        foreach ($v in '.venv', 'venv') {
            $r = Find-Up $Dir "$v\Scripts\python.exe"
            if ($r) { $venvRoot = Join-Path $r $v; break }
        }
        if ($venvRoot) {
            $Cmd = Join-Path $venvRoot 'Scripts\python.exe'
            Write-Host "[venv] $venvRoot" -ForegroundColor DarkGray
        } else {
            $Cmd = 'python'
        }
        $CmdArgs = @('-u', $File)
    }
    '.rs' {
        $Lang = 'Rust'
        $crate = Find-Up $Dir 'Cargo.toml'
        $rel = $null
        if ($crate) { $rel = $File.Substring($crate.Length).TrimStart('\').Replace('\', '/') }

        if ($crate -and $rel -match '^src/bin/([^/]+)\.rs$') {
            $WorkDir = $crate; $Cmd = 'cargo'; $CmdArgs = @('run', '-q', '--bin', $Matches[1])
        } elseif ($crate -and $rel -match '^src/bin/([^/]+)/main\.rs$') {
            $WorkDir = $crate; $Cmd = 'cargo'; $CmdArgs = @('run', '-q', '--bin', $Matches[1])
        } elseif ($crate -and $rel -match '^examples/([^/]+)\.rs$') {
            $WorkDir = $crate; $Cmd = 'cargo'; $CmdArgs = @('run', '-q', '--example', $Matches[1])
        } elseif ($crate -and $rel -eq 'src/main.rs') {
            # Name the package's own binary so crates that also have
            # src/bin/* don't make cargo ask which one to run.
            $WorkDir = $crate; $Cmd = 'cargo'; $CmdArgs = @('run', '-q')
            $toml = Get-Content -LiteralPath (Join-Path $crate 'Cargo.toml') -Raw
            if ($toml -match '(?ms)^\[package\][^\[]*?^\s*name\s*=\s*"([^"]+)"') { $CmdArgs += @('--bin', $Matches[1]) }
        } elseif ($crate -and $rel -match '^src/') {
            $WorkDir = $crate; $Cmd = 'cargo'; $CmdArgs = @('run', '-q')
        } else {
            Invoke-Build 'rustc' @('--edition', '2021', $File, '-o', '{out}')
            $Cmd = $Exe
        }
    }
    '.go' {
        $Lang = 'Go'
        $Cmd = 'go'; $CmdArgs = @('run', $File)
    }
    { $_ -in '.js', '.mjs', '.cjs' } {
        $Lang = 'JavaScript'
        $Cmd = 'node'; $CmdArgs = @($File)
    }
    { $_ -in '.ts', '.mts' } {
        $Lang = 'TypeScript'
        if (Test-Cmd 'bun') { $Cmd = 'bun'; $CmdArgs = @('run', $File) }
        elseif (Test-Cmd 'deno') { $Cmd = 'deno'; $CmdArgs = @('run', '-A', $File) }
        else { $Cmd = 'node'; $CmdArgs = @($File) }   # Node 23.6+ strips types natively
    }
    { $_ -in '.sh', '.bash' } {
        $Lang = 'Bash'
        # Prefer Git Bash over the WSL launcher in System32.
        $gitBash = Join-Path $env:ProgramFiles 'Git\bin\bash.exe'
        if (Test-Path -LiteralPath $gitBash) { $Cmd = $gitBash } else { $Cmd = 'bash' }
        $CmdArgs = @($File)
    }
    '.ps1' {
        $Lang = 'PowerShell'
        $Cmd = 'powershell'; $CmdArgs = @('-NoProfile', '-File', $File)
    }
    '.sql' {
        $Lang = 'MySQL'
        $Cmd = Join-Path $PSScriptRoot 'run-mysql.ps1'
        $CmdArgs = @($File, $Dir)
        $InputFile = $null
    }
    { $_ -in '.html', '.htm', '.pdf', '.svg' } {
        Start-Process -FilePath $File
        Write-Host "[open] $Name" -ForegroundColor DarkGray
        exit 0
    }
    default {
        Write-Fail "Don't know how to run '$Ext' files ($Name)."
    }
}

if (-not ($Cmd -like '*\*') -and -not (Test-Cmd $Cmd)) {
    Write-Fail "$Cmd is not installed or not on PATH."
}

$note = ''
if ($InputFile) { $note = "  < $Stem.in" }
Write-Host "[run] $Lang  $Name$note" -ForegroundColor Cyan
Write-Host ""

$oldInputEncoding = [Console]::InputEncoding
Push-Location -LiteralPath $WorkDir
$sw = [Diagnostics.Stopwatch]::StartNew()
try {
    [Console]::InputEncoding = $Utf8NoBom
    if ($InputFile) {
        Get-Content -LiteralPath $InputFile | & $Cmd @CmdArgs
    } else {
        & $Cmd @CmdArgs
    }
    $code = $LASTEXITCODE
} finally {
    $sw.Stop()
    [Console]::InputEncoding = $oldInputEncoding
    Pop-Location
}

if ($null -eq $code) { $code = 0 }
$secs = '{0:N2}s' -f $sw.Elapsed.TotalSeconds
Write-Host ""
if ($code -eq 0) {
    Write-Host "[ok] exit 0  $secs" -ForegroundColor Green
} else {
    Write-Host "[x] exit $code  $secs" -ForegroundColor Red
}
exit $code
