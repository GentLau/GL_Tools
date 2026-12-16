# _run20_ssh.ps1 — GL_Tools 构建 + 经 SSH 部署到 WSL + 运行 20 个主测试 + 回收日志
#
# 与 _run20.ps1 的区别：不依赖 wsl.exe / \\wsl$ 共享，改用 `ssh wsl-gent`
# （SSH 配置见 ~/.ssh/config；远端需能执行 virtuoso 且有可用 X display）。
#
# 用法：
#   .\tools\wsl\_run20_ssh.ps1                    # 构建 + 同步 + 跑测 + 回收
#   .\tools\wsl\_run20_ssh.ps1 -SkipBuild         # 跳过装配
#   .\tools\wsl\_run20_ssh.ps1 -SkipSync          # 跳过同步（远端环境已是新版）
#   .\tools\wsl\_run20_ssh.ps1 -SkipRun           # 只构建 + 同步
#   .\tools\wsl\_run20_ssh.ps1 -Parallel 3        # 降低并发
param(
  [string]$Remote = "wsl-gent",
  [switch]$SkipBuild,
  [switch]$SkipSync,
  [switch]$SkipRun,
  [switch]$SkipCollect,
  [int]$Parallel = 5
)

$ErrorActionPreference = "Stop"

$PROJECT = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
$SRC_DIR = Join-Path $PROJECT "src"
$TB_DIR  = Join-Path $PROJECT "test\tb"
$RELEASE = Join-Path $PROJECT "release\GL_Tools.il"
$REPORT  = Join-Path $PROJECT "report\detail"
$BUILD_PY = Join-Path $PROJECT "tools\wsl\build.py"
$RUN_SH   = Join-Path $PROJECT "tools\wsl\_run20_ssh.sh"

$RWSL_ENV  = "/share/jtliu/GLT_env"
$RWSL_FLAT = "/share/jtliu"
$RWSL_LOGS = "/share/jtliu/logs_v20"

# ===================================================================
# Phase 1: Build + Sync  Windows -> WSL (rsync over ssh)
# ===================================================================
if (-not $SkipBuild) {
  Write-Host "[build] python build.py ..." -ForegroundColor Cyan
  python $BUILD_PY
  if ($LASTEXITCODE -ne 0) { throw "build.py failed" }
}
if (-not (Test-Path $RELEASE)) { throw "release not found: $RELEASE (run build.py first)" }

if (-not $SkipSync) {
  Write-Host "[sync] Packing src/ + test/tb/ + release ..." -ForegroundColor Cyan
  $stage = Join-Path $env:TEMP ("glt_sync_" + (Get-Random))
  New-Item -ItemType Directory -Path (Join-Path $stage "test") -Force | Out-Null
  New-Item -ItemType Directory -Path (Join-Path $stage "release") -Force | Out-Null
  Copy-Item -Recurse $SRC_DIR (Join-Path $stage "src")
  Copy-Item -Recurse $TB_DIR (Join-Path $stage "test\tb")
  Copy-Item $RELEASE (Join-Path $stage "release\GL_Tools.il")
  Copy-Item $RUN_SH  (Join-Path $stage "_run20_ssh.sh")
  $tgz = "$stage.tar.gz"
  tar -czf $tgz -C $stage .
  scp -o BatchMode=yes $tgz "${Remote}:/tmp/glt_sync.tar.gz"
  if ($LASTEXITCODE -ne 0) { throw "scp upload failed" }
  Remove-Item -Recurse -Force $stage
  Remove-Item -Force $tgz

  $remoteSync = @"
set -e
rm -rf /tmp/glt_sync && mkdir -p /tmp/glt_sync
tar -xzf /tmp/glt_sync.tar.gz -C /tmp/glt_sync
find /tmp/glt_sync -type f \( -name '*.il' -o -name '*.sh' \) -exec sed -i 's/\r\$//' {} +
rsync -a --delete /tmp/glt_sync/src/ $RWSL_ENV/src/
rsync -a --delete /tmp/glt_sync/test/tb/ $RWSL_ENV/tb/
cp -f /tmp/glt_sync/release/GL_Tools.il $RWSL_ENV/release/GL_Tools.il
cp -f /tmp/glt_sync/_run20_ssh.sh $RWSL_FLAT/_run20_ssh.sh
chmod +x $RWSL_FLAT/_run20_ssh.sh
echo SYNC_DONE
"@
  ssh -o BatchMode=yes $Remote $remoteSync
  if ($LASTEXITCODE -ne 0) { throw "remote sync failed" }
}

# ===================================================================
# Phase 2: Run 20 test modules
# ===================================================================
if (-not $SkipRun) {
  Write-Host "[run] 20 test modules via ssh ($Remote, parallel=$Parallel) ..." -ForegroundColor Cyan
  $raw = ssh -o BatchMode=yes $Remote "GLT_PARALLEL=$Parallel bash -l $RWSL_FLAT/_run20_ssh.sh" 2>&1
  $raw | Write-Host
  if ($LASTEXITCODE -ne 0) { Write-Host "[run] WARNING: ssh exit $LASTEXITCODE" -ForegroundColor Yellow }
  $stats = $raw | Where-Object { $_ -match '^STAT ' }
  Write-Host ""
  Write-Host "[run] summary:" -ForegroundColor Cyan
  $stats | ForEach-Object {
    $p = $_ -split '\s+'
    Write-Host ("  {0,-9} PASS={1,-4} FAIL={2,-3} ERR={3}" -f $p[4], $p[1], $p[2], $p[3])
  }
}

# ===================================================================
# Phase 3: Collect logs  WSL -> Windows report/detail/
# ===================================================================
if (-not $SkipCollect) {
  Write-Host "[collect] WSL logs -> $REPORT ..." -ForegroundColor Cyan
  New-Item -ItemType Directory -Path $REPORT -Force | Out-Null
  scp -o BatchMode=yes -r "${Remote}:${RWSL_LOGS}/*.log" $REPORT
  if ($LASTEXITCODE -ne 0) { throw "log collection failed" }
  Write-Host "[collect] done" -ForegroundColor Green
}

Write-Host "`nALL DONE" -ForegroundColor Cyan
