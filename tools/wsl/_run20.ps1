# Powershell script: GL_Tools deploy -> test -> collect logs
# All 3 phases run from Windows side.
# Usage: .\tools\wsl\_run20.ps1 [-SkipBuild] [-SkipRun]
param(
  [switch]$SkipBuild,
  [switch]$SkipRun
)

function Invoke-WslSh($cmd) {
  $prev = $global:ErrorActionPreference
  $global:ErrorActionPreference = "Continue"
  $out = cmd /c "wsl $cmd 2>&1"
  $global:ErrorActionPreference = $prev
  return $out
}

# -- Configurable paths --
$PROJECT   = "C:\Users\ljt03\Desktop\GL_Tools"
$WSL_FLAT  = "\\wsl$\AlmaLinux-8\share\jtliu"
$WSL_LOGS  = "$WSL_FLAT\logs_v20"

$SRC_DIR   = "$PROJECT\src"
$TB_DIR    = "$PROJECT\test\tb"
$RELEASE   = "$PROJECT\release\GL_Tools.il"
$REPORT    = "$PROJECT\report\detail"
$BUILD_PY  = "$PROJECT\tools\wsl\build.py"
$RUN_SH    = "$PROJECT\tools\wsl\_run20.sh"

# ===================================================================
# Phase 1: Deploy  Windows -> WSL
# ===================================================================
Write-Host "==============================================" -ForegroundColor Cyan
Write-Host " Phase 1/3: Deploy (Windows -> WSL)" -ForegroundColor Cyan
Write-Host "=============================================="

# 1a. Build
if (-not $SkipBuild) {
  Write-Host "[build] Running build.py ..."
  python "$BUILD_PY"
  if ($LASTEXITCODE -ne 0) { throw "build.py failed" }
}

# 1b. Ensure WSL target dir
Write-Host "[deploy] Ensuring WSL target dir ..."
Invoke-WslSh "-u root mkdir -p /share/jtliu"
Invoke-WslSh "-u root chown Gent:tonxiao /share/jtliu"

# 1c. Flat-copy src/**/*.il
Write-Host "[deploy] Copying src/*.il ..."
$n = 0
Get-ChildItem -Path $SRC_DIR -Recurse -Filter "*.il" -File | ForEach-Object {
  Copy-Item -Path $_.FullName -Destination "$WSL_FLAT\$($_.Name)" -Force
  $n++
}
Write-Host "[deploy]   $n files from src/"

# 1d. Flat-copy test/tb/**/*.il
Write-Host "[deploy] Copying test/tb/*.il ..."
$n = 0
Get-ChildItem -Path $TB_DIR -Recurse -Filter "*.il" -File | ForEach-Object {
  Copy-Item -Path $_.FullName -Destination "$WSL_FLAT\$($_.Name)" -Force
  $n++
}
Write-Host "[deploy]   $n files from test/tb/"

# 1e. Copy release/GL_Tools.il
if (Test-Path $RELEASE) {
  Copy-Item -Path $RELEASE -Destination "$WSL_FLAT\GL_Tools.il" -Force
  Write-Host "[deploy]   GL_Tools.il from release/"
} else {
  Write-Host "[deploy]   WARNING: GL_Tools.il not found (run build.py first?)" -ForegroundColor Yellow
}

# 1f. Copy _run20.sh itself
Copy-Item -Path $RUN_SH -Destination "$WSL_FLAT\_run20.sh" -Force
Write-Host "[deploy]   _run20.sh"

# 1g. Push deploy helper script, fix CRLF, rebuild GLT_env
Write-Host "[deploy] Fixing CRLF and rebuilding GLT_env ..."
$deploySh = @'
#!/usr/bin/env bash
cd /share/jtliu
for f in *.il *.sh; do
  [ -f "$f" ] && sed -i 's/\r$//' "$f" 2>/dev/null
done
bash rebuild_test_env.sh
'@
$deploySh -replace "`r`n", "`n" | Set-Content -NoNewline -Path "$WSL_FLAT\_deploy.sh" -Encoding ASCII
Invoke-WslSh "bash /share/jtliu/_deploy.sh"

Write-Host ""
Write-Host "[deploy] Phase 1 complete." -ForegroundColor Green
Write-Host ""

# ===================================================================
# Phase 2: Run test modules
# ===================================================================
if (-not $SkipRun) {
  Write-Host "==============================================" -ForegroundColor Cyan
  Write-Host " Phase 2/3: Run Tests (main TB modules)" -ForegroundColor Cyan
  Write-Host "=============================================="

  $raw = Invoke-WslSh "bash -l /share/jtliu/_run20.sh"
  Write-Host $raw
} else {
  Write-Host "==============================================" -ForegroundColor Cyan
  Write-Host " Phase 2/3: SKIPPED (-SkipRun)" -ForegroundColor Yellow
  Write-Host "=============================================="
}

# ===================================================================
# Phase 3: Collect logs  WSL -> Windows  report/detail/
# ===================================================================
Write-Host "==============================================" -ForegroundColor Cyan
Write-Host " Phase 3/3: Collect Logs (WSL -> Windows)" -ForegroundColor Cyan
Write-Host "=============================================="

if (-not (Test-Path $REPORT)) {
  New-Item -ItemType Directory -Path $REPORT -Force | Out-Null
}

$n = 0
Get-ChildItem -Path "$WSL_LOGS\*.log" -File -ErrorAction SilentlyContinue | ForEach-Object {
  Copy-Item -Path $_.FullName -Destination $REPORT -Force
  $n++
}

Write-Host "[collect] $n log files -> $REPORT" -ForegroundColor Green
Write-Host ""
Write-Host "==============================================" -ForegroundColor Cyan
Write-Host " ALL DONE" -ForegroundColor Cyan
Write-Host "=============================================="
