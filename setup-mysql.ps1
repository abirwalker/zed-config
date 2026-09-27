# Minimal MySQL 8.4 Automated Setup for Windows
# Run with: powershell -ExecutionPolicy Bypass -File .\setup-mysql.ps1

$ErrorActionPreference = 'Stop'
$InstallDir = "$env:LOCALAPPDATA\mysql"
$BinDir = Join-Path $InstallDir "bin"
$ZipUrl = "https://cdn.mysql.com//archives/mysql-8.4/mysql-8.4.4-winx64.zip"
$ZipPath = "$env:TEMP\mysql-8.4.4-winx64.zip"

Write-Host "============================================" -ForegroundColor Cyan
Write-Host "   Automated Minimal MySQL Setup (No Bloat) " -ForegroundColor Cyan
Write-Host "============================================" -ForegroundColor Cyan

# 1. Check if already installed
if (Test-Path "$BinDir\mysqld.exe") {
    Write-Host "[+] MySQL is already installed at: $InstallDir" -ForegroundColor Yellow
} else {
    # 2. Download
    Write-Host "[1/5] Downloading minimal MySQL 8.4 (~259 MB)..." -ForegroundColor Yellow
    if (-not (Test-Path $ZipPath) -or ((Get-Item $ZipPath).Length -lt 200000000)) {
        curl.exe -L -o $ZipPath $ZipUrl
    }

    # 3. Extract using Windows built-in tar
    Write-Host "[2/5] Extracting archive..." -ForegroundColor Yellow
    $tempExtract = "$env:TEMP\mysql_extract_temp"
    if (Test-Path $tempExtract) { Remove-Item $tempExtract -Recurse -Force }
    New-Item -ItemType Directory -Path $tempExtract | Out-Null

    tar.exe -xf $ZipPath -C $tempExtract
    $unpacked = Get-ChildItem -Path $tempExtract -Directory | Select-Object -First 1
    Move-Item -Path $unpacked.FullName -Destination $InstallDir
    Remove-Item $tempExtract -Recurse -Force
    Remove-Item $ZipPath -Force -ErrorAction SilentlyContinue

    # 4. Strip debug and compiler bloat (frees ~770 MB)
    Write-Host "[3/5] Stripping debug symbols and dev libraries..." -ForegroundColor Yellow
    Get-ChildItem -Path $InstallDir -Recurse -Include *.pdb, *.lib -ErrorAction SilentlyContinue | Remove-Item -Force
    Remove-Item "$InstallDir\include" -Recurse -Force -ErrorAction SilentlyContinue
    Remove-Item "$InstallDir\docs" -Recurse -Force -ErrorAction SilentlyContinue
    Remove-Item "$InstallDir\lib\mecab" -Recurse -Force -ErrorAction SilentlyContinue
    Remove-Item "$InstallDir\lib\plugin\debug" -Recurse -Force -ErrorAction SilentlyContinue

    # 5. Initialize MySQL data directory
    Write-Host "[4/5] Initializing local database..." -ForegroundColor Yellow
    & "$BinDir\mysqld.exe" --initialize-insecure --console
}

# 6. Create Start / Stop helper scripts
Write-Host "[5/5] Creating helper scripts and configuring PATH..." -ForegroundColor Yellow
$startScript = @'
@echo off
powershell.exe -NoProfile -ExecutionPolicy Bypass -Command "$p = Get-Process -Name mysqld -ErrorAction SilentlyContinue; if ($p) { Write-Host 'MySQL is already running.' } else { ([wmiclass]'win32_process').Create('C:\Users\shahm\AppData\Local\mysql\bin\mysqld.exe') | Out-Null; for ($i=0; $i -lt 15; $i++) { if (& 'C:\Users\shahm\AppData\Local\mysql\bin\mysqladmin.exe' -u root ping 2>$null) { break }; Start-Sleep -Milliseconds 300 }; Write-Host 'MySQL server started in the background on port 3306.' }"
'@
Set-Content -Path "$BinDir\mysql-start.cmd" -Value $startScript -Encoding ASCII
Set-Content -Path "$BinDir\start-mysql.cmd" -Value $startScript -Encoding ASCII

$stopScript = @'
@echo off
"%~dp0mysqladmin.exe" -u root shutdown >nul 2>&1
if %errorlevel% equ 0 (
    echo MySQL server stopped cleanly.
) else (
    echo MySQL is not running.
)
'@
Set-Content -Path "$BinDir\mysql-stop.cmd" -Value $stopScript -Encoding ASCII
Set-Content -Path "$BinDir\stop-mysql.cmd" -Value $stopScript -Encoding ASCII

# 7. Add to User PATH
$userPath = [Environment]::GetEnvironmentVariable("Path", "User")
if ($userPath -split ';' -notcontains $BinDir) {
    [Environment]::SetEnvironmentVariable("Path", "$BinDir;$userPath", "User")
    Write-Host "[+] Added $BinDir to User PATH" -ForegroundColor Green
}

# 8. Start server and ensure lab_demo database exists
& "$BinDir\mysql-start.cmd"
Start-Sleep -Seconds 2
& "$BinDir\mysql.exe" -u root -e "CREATE DATABASE IF NOT EXISTS lab_demo;"

Write-Host "============================================" -ForegroundColor Cyan
Write-Host "   MySQL Minimal Setup Complete!            " -ForegroundColor Green
Write-Host "============================================" -ForegroundColor Cyan
