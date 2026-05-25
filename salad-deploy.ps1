param(
  [string]$GroupNames = 'cat11,cat12',
  [int]$RetryCount = 2,
  [switch]$DryRun
)

$ErrorActionPreference = 'Stop'
$ConfigPath = Join-Path $PSScriptRoot 'salad.txt'
$ImageDir = Join-Path $PSScriptRoot 'dit-bench-image'
$LogDir = Join-Path $PSScriptRoot 'deploy-logs'
New-Item -ItemType Directory -Force -Path $LogDir | Out-Null

function Read-SaladConfig {
  if (-not (Test-Path $ConfigPath)) { throw "Missing config: $ConfigPath" }
  $cfg = @{}
  foreach ($line in Get-Content $ConfigPath) {
    if ($line -match '^\s*([^:#]+)\s*:\s*(.+?)\s*$') {
      $cfg[$Matches[1].Trim()] = $Matches[2].Trim()
    }
  }
  foreach ($k in 'organization','project','key') {
    if (-not $cfg.ContainsKey($k)) { throw "Missing $k in $ConfigPath" }
  }
  $cfg.project = $cfg.project.ToLowerInvariant()
  return $cfg
}

function Invoke-SaladApi {
  param([string]$Uri)
  $cfg = Read-SaladConfig
  $headers = @{ 'Salad-Api-Key' = $cfg.key }
  Invoke-RestMethod -Headers $headers -Uri $Uri -Method Get
}

function Get-Instances {
  param([string]$GroupName)
  $cfg = Read-SaladConfig
  $org = [uri]::EscapeDataString($cfg.organization)
  $proj = [uri]::EscapeDataString($cfg.project)
  $grp  = [uri]::EscapeDataString($GroupName)
  $uri = "https://api.salad.com/api/public/organizations/$org/projects/$proj/containers/$grp/instances"
  (Invoke-SaladApi -Uri $uri).instances
}

function Write-RemoteBundle {
  param([string]$SshHost, [int]$Port, [string]$WorkerName)

  $envText = @"
APP_NAME=dit-bench
RUN_NAME=dit-bench
SCREEN_SESSION=dit-bench
BIN_PATH=/root/hash128
WORK_DIR=/root
HOST=76.13.212.162:19308
USER_TOKEN=prl1p37er0mym0zqrtv909k8dwrevs4zyuam2gukgv00fwf6ntcvaenmq6ecdrk
WORKER_NAME=$WorkerName
LOG_DIR=/var/log/dit-bench
"@

  $deployText = @'
#!/bin/sh
set -e
chmod +x /root/hash128 /root/dit-bench /root/dit-bench-tls-client.sh
mkdir -p /var/log/dit-bench
if ! command -v screen >/dev/null 2>&1; then
  apt-get update >/tmp/apt-update.log 2>&1 || true
  apt-get install -y screen >/tmp/apt-screen.log 2>&1 || true
fi
set -a
. /root/dit-bench.env
set +a
/usr/local/bin/dit-bench restart || /usr/local/bin/dit-bench start
sleep 20
nvidia-smi --query-gpu=name,utilization.gpu,power.draw,power.limit,temperature.gpu --format=csv,noheader || true
/usr/local/bin/dit-bench status || true
tail -n 80 /var/log/dit-bench/dit-bench.log 2>/dev/null || true
'@

  $envPath = Join-Path $env:TEMP 'dit-bench.env'
  $deployPath = Join-Path $env:TEMP 'deploy.sh'
  Set-Content -Path $envPath -Value $envText -Encoding ascii
  Set-Content -Path $deployPath -Value $deployText -Encoding ascii

  & scp -o StrictHostKeyChecking=accept-new -P $Port $envPath ("root@{0}:/root/dit-bench.env" -f $SshHost)
  if ($LASTEXITCODE -ne 0) { throw "scp env failed" }

  & scp -o StrictHostKeyChecking=accept-new -P $Port $deployPath ("root@{0}:/root/deploy.sh" -f $SshHost)
  if ($LASTEXITCODE -ne 0) { throw "scp deploy failed" }

  & scp -o StrictHostKeyChecking=accept-new -P $Port (Join-Path $ImageDir 'dit-bench') ("root@{0}:/root/dit-bench" -f $SshHost)
  if ($LASTEXITCODE -ne 0) { throw "scp dit-bench failed" }

  & scp -o StrictHostKeyChecking=accept-new -P $Port (Join-Path $ImageDir 'bin\hash128') ("root@{0}:/root/hash128" -f $SshHost)
  if ($LASTEXITCODE -ne 0) { throw "scp hash128 failed" }

  & scp -o StrictHostKeyChecking=accept-new -P $Port (Join-Path $ImageDir 'bin\dit-bench-tls-client.sh') ("root@{0}:/root/dit-bench-tls-client.sh" -f $SshHost)
  if ($LASTEXITCODE -ne 0) { throw "scp tls client failed" }
}

function Invoke-RemoteDeploy {
  param([string]$SshHost, [int]$Port)
  & ssh -o StrictHostKeyChecking=accept-new -p $Port ("root@{0}" -f $SshHost) "/bin/sh -lc 'chmod +x /root/deploy.sh /root/dit-bench /root/dit-bench-tls-client.sh /root/hash128; mv -f /root/dit-bench /usr/local/bin/dit-bench; /root/deploy.sh'"
  if ($LASTEXITCODE -ne 0) { throw "remote deploy failed" }
}

$groups = $GroupNames.Split(',') | ForEach-Object { $_.Trim() } | Where-Object { $_ }
foreach ($group in $groups) {
  $instances = Get-Instances -GroupName $group
  foreach ($i in $instances) {
    if ($i.state -ne 'running' -or -not $i.ready) { continue }
    $worker = '{0}-{1}' -f $group, $i.ssh_port
    $stamp = Get-Date -Format 'yyyyMMdd-HHmmss'
    $log = Join-Path $LogDir "$group-$($i.ssh_port)-$stamp.log"
    "BEGIN group=$group host=$($i.ssh_ip) port=$($i.ssh_port) worker=$worker" | Out-File -FilePath $log -Encoding ascii

    if ($DryRun) {
      "DRYRUN deploy" | Add-Content $log
      Write-Host "[$group] dry-run $($i.ssh_ip):$($i.ssh_port)"
      continue
    }

    $ok = $false
    for ($attempt = 1; $attempt -le $RetryCount; $attempt++) {
      try {
        "attempt=$attempt upload" | Add-Content $log
        Write-RemoteBundle -SshHost $i.ssh_ip -Port $i.ssh_port -WorkerName $worker
        "attempt=$attempt run" | Add-Content $log
        Invoke-RemoteDeploy -SshHost $i.ssh_ip -Port $i.ssh_port
        "success" | Add-Content $log
        Write-Host "[$group] deployed ok on $($i.ssh_ip):$($i.ssh_port)"
        $ok = $true
        break
      } catch {
        "attempt=$attempt failed: $($_.Exception.Message)" | Add-Content $log
        Start-Sleep -Seconds 3
      }
    }
    if (-not $ok) {
      Write-Warning "[$group] failed on $($i.ssh_ip):$($i.ssh_port)"
    }
  }
}
