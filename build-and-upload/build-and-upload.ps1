param(
  [Parameter(Mandatory=$true)][string]$TargetHost,
  [Parameter(Mandatory=$true)][ValidateSet("backup-mgm","backup_worker","backup_sync_worker","job_mgm")][string]$Service,
  [ValidateSet("x86","arm")][string]$Arch = "x86",
  [switch]$SkipUpload,
  [string]$IdentityFile
)

$ErrorActionPreference = "Stop"

function Write-Info([string]$msg) { Write-Host ("[INFO] " + $msg) }

function Run([string]$exe, [string[]]$argv, [string]$cwd) {
  if ($null -eq $argv) { $argv = @() }
  $argLine = ($argv -join " ")
  Write-Info ("Run: " + $exe + " " + $argLine)
  $p = Start-Process -FilePath $exe -ArgumentList $argLine -WorkingDirectory $cwd -NoNewWindow -Wait -PassThru
  if ($p.ExitCode -ne 0) {
    throw "$exe failed (exit=$($p.ExitCode))"
  }
}

function Set-GoEnv([string]$goarch) {
  Run "go" @("env","-w","GOOS=linux") $PWD.Path
  Run "go" @("env","-w",("GOARCH=" + $goarch)) $PWD.Path
  Run "go" @("env","-w","GO111MODULE=on") $PWD.Path
  Run "go" @("env","-w","GOPROXY=https://goproxy.aishu.cn,direct") $PWD.Path
  Run "go" @("env","-w","GOSUMDB=off") $PWD.Path
  Run "go" @("env","-w","GOPRIVATE=gitlab2.aishu.cn,devops.aishu.cn") $PWD.Path
}

$goarch = if ($Arch -eq "arm") { "arm64" } else { "amd64" }
Write-Info "Arch: $Arch ($goarch)"
Set-GoEnv $goarch

$svc = @{
  "backup-mgm" = @{
    root = "D:\project\Zeus\_git\service_hyperbackup_backup-mgm"
    out  = "D:\project\Zeus\_git\service_hyperbackup_backup-mgm\backup-mgm"
    pkg  = "D:\project\Zeus\_git\service_hyperbackup_backup-mgm\cmd\backup-mgm"
  }
  "backup_worker" = @{
    root = "D:\project\Zeus\_git\service_hyperbackup_backup-worker"
    out  = "D:\project\Zeus\_git\service_hyperbackup_backup-worker\backup_worker"
    pkg  = "D:\project\Zeus\_git\service_hyperbackup_backup-worker\cmd\backup_worker"
  }
  "backup_sync_worker" = @{
    root = "D:\project\Zeus\_git\service_hyperbackup_backup-sync-work"
    out  = "D:\project\Zeus\_git\service_hyperbackup_backup-sync-work\backup_sync_worker"
    pkg  = "D:\project\Zeus\_git\service_hyperbackup_backup-sync-work\cmd\backup_sync_worker"
  }
  "job_mgm" = @{
    root = "D:\project\Zeus\_git\service_hyperjobcenter_hyperjobmgm"
    out  = "D:\project\Zeus\_git\service_hyperjobcenter_hyperjobmgm\job_mgm"
    pkg  = "D:\project\Zeus\_git\service_hyperjobcenter_hyperjobmgm\cmd\job_mgm"
  }
}

$root = $svc[$Service].root
$out  = $svc[$Service].out
$pkg  = $svc[$Service].pkg

if (-not (Test-Path -LiteralPath $root)) { throw "Service root not found: $root" }
if (-not (Test-Path -LiteralPath $pkg))  { throw "Cmd package not found: $pkg" }

Write-Info "Build service: $Service"
# -p 1: 降低并行度，避免 Windows 下大型包触发 compile 栈溢出 (0xc00000fd)
Run "go" @("build","-p","1","-o",$out,$pkg) $root

Write-Info "Build output: $out"
if (-not (Test-Path -LiteralPath $out)) {
  throw "Build output missing: $out"
}

if ($SkipUpload) {
  Write-Info "Skip upload (-SkipUpload)"
  exit 0
}

$uploadScript = Join-Path $env:USERPROFILE ".cursor\skills\upload-patch\upload-patch.ps1"
if (-not (Test-Path -LiteralPath $uploadScript)) { throw "upload-patch not found: $uploadScript" }

$psArgs = @(
  "-ExecutionPolicy","Bypass",
  "-File",$uploadScript,
  "-TargetHost",$TargetHost,
  "-PatchName",$Service
)
if (-not [string]::IsNullOrWhiteSpace($IdentityFile)) {
  $psArgs += @("-IdentityFile",$IdentityFile)
}

Write-Info "Upload via upload-patch: $Service -> $TargetHost"
Run "powershell" $psArgs $PWD.Path

Write-Info "Done: build + upload"

