# Set root directory
$Root = Split-Path -Parent $MyInvocation.MyCommand.Path
Set-Location $Root

Write-Host "==========================================" -ForegroundColor Cyan
Write-Host "       Starting Causway V2 Services       " -ForegroundColor Cyan
Write-Host "==========================================" -ForegroundColor Cyan

# 1. Clean stale postmaster.pid if postgres is not running
$pidFile = Join-Path $Root ".pgsql16\data\postmaster.pid"
if (Test-Path $pidFile) {
    $lines = Get-Content $pidFile -ErrorAction SilentlyContinue
    if ($lines -and $lines.Count -gt 0) {
        $pgPid = [int]$lines[0]
        $proc = Get-Process -Id $pgPid -ErrorAction SilentlyContinue
        if (-not $proc) {
            Write-Host "Cleaning stale PostgreSQL pid file..." -ForegroundColor Yellow
            Remove-Item -Force $pidFile -ErrorAction SilentlyContinue
        }
    }
}

# 2. Check and start PostgreSQL
$pgRunning = $false
$checkConn = Test-NetConnection -ComputerName 127.0.0.1 -Port 5432 -InformationLevel Quiet -WarningAction SilentlyContinue
if (-not $checkConn) {
    Write-Host "[1/4] Starting PostgreSQL 16..." -ForegroundColor Green
    Start-Process -FilePath (Join-Path $Root ".pgsql16\pgsql\bin\postgres.exe") -ArgumentList "-D", (Join-Path $Root ".pgsql16\data") -WindowStyle Hidden
    
    $ready = $false
    for ($i = 0; $i -lt 30; $i++) {
        Start-Sleep -Seconds 1
        $null = & (Join-Path $Root ".pgsql16\pgsql\bin\pg_isready.exe") -h 127.0.0.1 -p 5432
        if ($LASTEXITCODE -eq 0) {
            $ready = $true
            break
        }
    }
    if ($ready) {
        Write-Host "  -> PostgreSQL ready on 127.0.0.1:5432" -ForegroundColor Gray
    } else {
        Write-Host "  -> Warning: PostgreSQL took too long to respond" -ForegroundColor Yellow
    }
} else {
    Write-Host "[1/4] PostgreSQL is already running on port 5432." -ForegroundColor Gray
}

# 3. Check and start FastAPI Backend
$backendConn = Test-NetConnection -ComputerName 127.0.0.1 -Port 8001 -InformationLevel Quiet -WarningAction SilentlyContinue
if (-not $backendConn) {
    Write-Host "[2/4] Starting FastAPI Backend..." -ForegroundColor Green
    $pythonExe = Join-Path $Root "backend\.venv\Scripts\python.exe"
    Start-Process -FilePath $pythonExe -ArgumentList "-m", "uvicorn", "app.main:app", "--port", "8001", "--host", "127.0.0.1" -WorkingDirectory (Join-Path $Root "backend") -WindowStyle Hidden
    
    for ($i = 0; $i -lt 15; $i++) {
        Start-Sleep -Seconds 1
        $t = Test-NetConnection -ComputerName 127.0.0.1 -Port 8001 -InformationLevel Quiet -WarningAction SilentlyContinue
        if ($t) { break }
    }
    Write-Host "  -> Backend API ready on http://127.0.0.1:8001" -ForegroundColor Gray
} else {
    Write-Host "[2/4] Backend is already running on port 8001." -ForegroundColor Gray
}

# 4. Check and start Ingestion Worker
$workerProc = Get-CimInstance Win32_Process -ErrorAction SilentlyContinue | Where-Object { $_.CommandLine -like "*app.worker*" }
if (-not $workerProc) {
    Write-Host "[3/4] Starting Ingestion Worker..." -ForegroundColor Green
    $pythonExe = Join-Path $Root "backend\.venv\Scripts\python.exe"
    Start-Process -FilePath $pythonExe -ArgumentList "-m", "app.worker" -WorkingDirectory (Join-Path $Root "backend") -WindowStyle Hidden
    Write-Host "  -> Worker running in background" -ForegroundColor Gray
} else {
    Write-Host "[3/4] Ingestion Worker is already running." -ForegroundColor Gray
}

# 5. Check and start Next.js Web Frontend
$frontendConn = Test-NetConnection -ComputerName 127.0.0.1 -Port 3000 -InformationLevel Quiet -WarningAction SilentlyContinue
if (-not $frontendConn) {
    Write-Host "[4/4] Starting Web Frontend (Causway V2)..." -ForegroundColor Green
    $standaloneDir = Join-Path $Root "web\.next\standalone"
    if ((Test-Path (Join-Path $Root "web\public")) -and -not (Test-Path (Join-Path $standaloneDir "public"))) {
        Copy-Item -Recurse -Force (Join-Path $Root "web\public") (Join-Path $standaloneDir "public") -ErrorAction SilentlyContinue
    }
    if ((Test-Path (Join-Path $Root "web\.next\static")) -and -not (Test-Path (Join-Path $standaloneDir ".next\static"))) {
        Copy-Item -Recurse -Force (Join-Path $Root "web\.next\static") (Join-Path $standaloneDir ".next\static") -ErrorAction SilentlyContinue
    }
    $env:PORT = "3000"
    $env:HOSTNAME = "127.0.0.1"
    $nodeCmd = Get-Command node -ErrorAction SilentlyContinue
    $nodeExe = if ($nodeCmd) { $nodeCmd.Source } else { "node.exe" }
    Start-Process -FilePath $nodeExe -ArgumentList "server.js" -WorkingDirectory $standaloneDir -WindowStyle Hidden
    
    for ($i = 0; $i -lt 15; $i++) {
        Start-Sleep -Seconds 1
        $t = Test-NetConnection -ComputerName 127.0.0.1 -Port 3000 -InformationLevel Quiet -WarningAction SilentlyContinue
        if ($t) { break }
    }
    Write-Host "  -> Web Frontend ready on http://localhost:3000" -ForegroundColor Gray
} else {
    Write-Host "[4/4] Web Frontend is already running on port 3000." -ForegroundColor Gray
}

Write-Host "==========================================" -ForegroundColor Cyan
Write-Host "  Causway V2 is LIVE: http://localhost:3000" -ForegroundColor Green
Write-Host "==========================================" -ForegroundColor Cyan
Start-Process "http://localhost:3000"
