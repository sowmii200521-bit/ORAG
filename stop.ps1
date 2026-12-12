$Root = Split-Path -Parent $MyInvocation.MyCommand.Path

Write-Host "==========================================" -ForegroundColor Yellow
Write-Host "       Stopping Causway V2 Services       " -ForegroundColor Yellow
Write-Host "==========================================" -ForegroundColor Yellow

# 1. Stop Web Frontend (Port 3000)
Write-Host "Stopping Web Frontend (port 3000)..." -ForegroundColor Gray
Get-NetTCPConnection -LocalPort 3000 -State Listen -ErrorAction SilentlyContinue | ForEach-Object {
    Stop-Process -Id $_.OwningProcess -Force -ErrorAction SilentlyContinue
}

# 2. Stop Backend API (Port 8001)
Write-Host "Stopping Backend API (port 8001)..." -ForegroundColor Gray
Get-NetTCPConnection -LocalPort 8001 -State Listen -ErrorAction SilentlyContinue | ForEach-Object {
    Stop-Process -Id $_.OwningProcess -Force -ErrorAction SilentlyContinue
}

# 3. Stop Ingestion Worker
Write-Host "Stopping Ingestion Worker..." -ForegroundColor Gray
Get-CimInstance Win32_Process -ErrorAction SilentlyContinue | Where-Object { $_.CommandLine -like "*app.worker*" } | ForEach-Object {
    Stop-Process -Id $_.ProcessId -Force -ErrorAction SilentlyContinue
}

# 4. Stop PostgreSQL 16 (Port 5432)
Write-Host "Stopping PostgreSQL (port 5432)..." -ForegroundColor Gray
# Shut down cleanly first so the database never needs crash recovery; force-kill only as a fallback
$pgCtl = Join-Path $Root ".pgsql16\pgsql\bin\pg_ctl.exe"
& $pgCtl stop -D (Join-Path $Root ".pgsql16\data") -m fast -w -t 30 2>$null | Out-Null
Get-NetTCPConnection -LocalPort 5432 -State Listen -ErrorAction SilentlyContinue | ForEach-Object {
    Stop-Process -Id $_.OwningProcess -Force -ErrorAction SilentlyContinue
}

# Clean stale pid
if (-not (Get-NetTCPConnection -LocalPort 5432 -State Listen -ErrorAction SilentlyContinue)) {
    Remove-Item -Force (Join-Path $Root ".pgsql16\data\postmaster.pid") -ErrorAction SilentlyContinue
}

Write-Host "==========================================" -ForegroundColor Green
Write-Host "   All Causway V2 services have stopped.  " -ForegroundColor Green
Write-Host "==========================================" -ForegroundColor Green
