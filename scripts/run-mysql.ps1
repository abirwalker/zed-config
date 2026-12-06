param(
    [string]$FilePath,
    [string]$DirPath
)

# Runs a .sql file against the local MySQL install from setup-mysql.ps1.
$bin = Join-Path $env:LOCALAPPDATA 'mysql\bin'
$mysqlExe = Join-Path $bin 'mysql.exe'

# Pipe SQL without a BOM, or mysql chokes on the first statement. Windows
# PowerShell 5.1 prepends one when the console input encoding has a BOM.
$OutputEncoding = New-Object System.Text.UTF8Encoding $false

# 1. Ensure MySQL server is running
if (-not (Get-Process -Name mysqld -ErrorAction SilentlyContinue)) {
    & "$bin\mysql-start.cmd" | Out-Null
    Start-Sleep -Milliseconds 500
}

if (-not (Test-Path $FilePath)) {
    Write-Host "[!] File not found: $FilePath" -ForegroundColor Red
    exit 1
}

$rawContent = Get-Content $FilePath -Raw -ErrorAction SilentlyContinue
if ([string]::IsNullOrWhiteSpace($rawContent)) {
    Write-Host "[!] File is empty: $FilePath" -ForegroundColor Yellow
    exit 0
}

# 2. Determine target database from USE statement or .sqls.yml
$db = $null
if ($rawContent -match '(?i)\buse\s+`?([a-zA-Z0-9_]+)`?') {
    $db = $matches[1]
} else {
    $cfg = Join-Path $DirPath '.sqls.yml'
    if (Test-Path $cfg) {
        $cfgRaw = Get-Content $cfg -Raw
        if ($cfgRaw -match 'dataSourceName:[^/\n\r]*/([a-zA-Z0-9_]+)') {
            $db = $matches[1]
        }
    }
    if (-not $db) {
        $db = 'BUBT_DB1'
    }
}

# 3. Build arguments and execute SQL file
$argsList = @('-u', 'root', '-t')

# Only attach -D $db if file doesn't have USE statement and doesn't CREATE DATABASE
if ($db -and ($rawContent -notmatch '(?i)\buse\s+') -and ($rawContent -notmatch '(?i)\bcreate\s+database\b')) {
    $dbExists = & $mysqlExe -u root -e "SHOW DATABASES LIKE '$db';" 2>$null
    if ($dbExists -match $db) {
        $argsList += @('-D', $db)
    }
}

$oldInputEncoding = [Console]::InputEncoding
try {
    [Console]::InputEncoding = $OutputEncoding
    $output = $rawContent | & $mysqlExe @argsList 2>&1
    $exitCode = $LASTEXITCODE
} finally {
    [Console]::InputEncoding = $oldInputEncoding
}

# 4. Handle Execution Failure
if ($exitCode -ne 0) {
    Write-Host $output -ForegroundColor Red
    exit $exitCode
}

# 5. If query produced tabular output (e.g., SELECT / SHOW / DESCRIBE), print it
$hasTableOutput = $false
if ($output) {
    $cleanOutput = ($output | Out-String).Trim()
    if ($cleanOutput) {
        Write-Host $cleanOutput
        $hasTableOutput = $true
    }
}

# 6. Print friendly success confirmation for DDL / DML operations
$stripped = $rawContent -replace '(?m)--.*$', '' -replace '(?ms)/\*.*?\*/', ''

$dbCreated = [regex]::Matches($stripped, '(?i)\bcreate\s+database\s+(?:if\s+not\s+exists\s+)?`?([a-zA-Z0-9_]+)`?')
foreach ($m in $dbCreated) {
    Write-Host "[+] Database '$($m.Groups[1].Value)' created successfully." -ForegroundColor Green
}

$dbDropped = [regex]::Matches($stripped, '(?i)\bdrop\s+database\s+(?:if\s+exists\s+)?`?([a-zA-Z0-9_]+)`?')
foreach ($m in $dbDropped) {
    Write-Host "[-] Database '$($m.Groups[1].Value)' dropped successfully." -ForegroundColor Yellow
}

$tablesCreated = [regex]::Matches($stripped, '(?i)\bcreate\s+table\s+(?:if\s+not\s+exists\s+)?`?([a-zA-Z0-9_]+)`?')
foreach ($m in $tablesCreated) {
    Write-Host "[+] Table '$($m.Groups[1].Value)' created successfully." -ForegroundColor Green
}

$tablesDropped = [regex]::Matches($stripped, '(?i)\bdrop\s+table\s+(?:if\s+exists\s+)?`?([a-zA-Z0-9_]+)`?')
foreach ($m in $tablesDropped) {
    Write-Host "[-] Table '$($m.Groups[1].Value)' dropped successfully." -ForegroundColor Yellow
}

$tablesAltered = [regex]::Matches($stripped, '(?i)\balter\s+table\s+`?([a-zA-Z0-9_]+)`?')
foreach ($m in $tablesAltered) {
    Write-Host "[+] Table '$($m.Groups[1].Value)' altered successfully." -ForegroundColor Green
}

$dataInserted = [regex]::Matches($stripped, '(?i)\binsert\s+into\s+`?([a-zA-Z0-9_]+)`?')
foreach ($m in $dataInserted) {
    Write-Host "[+] Data inserted into '$($m.Groups[1].Value)' successfully." -ForegroundColor Green
}

$dataUpdated = [regex]::Matches($stripped, '(?i)\bupdate\s+`?([a-zA-Z0-9_]+)`?')
foreach ($m in $dataUpdated) {
    Write-Host "[+] Data updated in '$($m.Groups[1].Value)' successfully." -ForegroundColor Green
}

$dataDeleted = [regex]::Matches($stripped, '(?i)\bdelete\s+from\s+`?([a-zA-Z0-9_]+)`?')
foreach ($m in $dataDeleted) {
    Write-Host "[-] Data deleted from '$($m.Groups[1].Value)' successfully." -ForegroundColor Yellow
}

if (-not $hasTableOutput -and -not ($stripped -match '(?i)\b(create|drop|alter|insert|update|delete)\b')) {
    Write-Host "[+] SQL executed successfully." -ForegroundColor Green
}
