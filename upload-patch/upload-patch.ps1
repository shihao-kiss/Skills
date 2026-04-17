param(
  [Parameter(Mandatory=$true, ParameterSetName="ByPatch")][string[]]$PatchName,
  [Parameter(Mandatory=$true, ParameterSetName="ByFile")][string]$LocalFile,

  [Parameter(Mandatory=$true)][string]$TargetHost,
  [string]$User = "root",
  [int]$Port = 22,
  [string]$RemoteDir = "/patch",
  [switch]$SkipScript,
  [string]$IdentityFile
)

$ErrorActionPreference = "Stop"

function Write-Info([string]$msg) { Write-Host ("[INFO] " + $msg) }
function Write-Warn([string]$msg) { Write-Host ("[WARN] " + $msg) }
function Write-Err([string]$msg)  { Write-Host ("[ERR ] " + $msg) }

function Ensure-RemoteDir() {
  Write-Info "Ensure remote dir exists: $RemoteDir"
  $sshArgs = @("-p", "$Port")
  if (-not [string]::IsNullOrWhiteSpace($IdentityFile)) {
    $sshArgs += @("-i", "$IdentityFile")
  }
  $sshArgs += @("$User@$TargetHost", "mkdir -p $RemoteDir")
  & ssh @sshArgs | Out-Null
  if ($LASTEXITCODE -ne 0) {
    throw "ssh failed (exit=$LASTEXITCODE) while creating remote dir: $RemoteDir"
  }
}

function Run-Remote([string]$cmd) {
  $sshArgs = @("-p", "$Port")
  if (-not [string]::IsNullOrWhiteSpace($IdentityFile)) {
    $sshArgs += @("-i", "$IdentityFile")
  }
  $sshArgs += @("$User@$TargetHost", $cmd)
  & ssh @sshArgs | Out-Null
  if ($LASTEXITCODE -ne 0) {
    throw "ssh failed (exit=$LASTEXITCODE) while running remote cmd: $cmd"
  }
}

function Upload-IfExists([string]$src, [string]$dst) {
  if ([string]::IsNullOrWhiteSpace($src)) { return }

  if (Test-Path -LiteralPath $src) {
    Write-Info "Upload: $src -> $dst"
    $scpArgs = @("-P", "$Port")
    if (-not [string]::IsNullOrWhiteSpace($IdentityFile)) {
      $scpArgs += @("-i", "$IdentityFile")
    }
    $remoteTarget = ("${User}@${TargetHost}:" + ('"' + $dst + '"'))
    $scpArgs += @("$src", $remoteTarget)
    & scp @scpArgs
    if ($LASTEXITCODE -ne 0) {
      throw "scp failed (exit=$LASTEXITCODE): $src -> $remoteTarget"
    }
  } else {
    Write-Warn "Binary not found, skipped: $src"
  }
}

function Get-LeafName([string]$path) {
  return [System.IO.Path]::GetFileName($path)
}

# 统一脚本路径
$updateScript = "D:\project\apollo_zeus_patch\common_data\update.sh"

# 补丁映射表（可追加）
$map = @{
  "backup-mgm" = @{
    bin = "D:\project\Zeus\_git\service_hyperbackup_backup-mgm\backup-mgm"
    remoteBinName = "backup-mgm"
  }
  "backup_worker" = @{
    bin = "D:\project\Zeus\_git\service_hyperbackup_backup-worker\backup_worker"
    remoteBinName = "backup_worker"
  }
  "backup_sync_worker" = @{
    bin = "D:\project\Zeus\_git\service_hyperbackup_backup-sync-work\backup_sync_worker"
    remoteBinName = "backup_sync_worker"
  }
  "job_mgm" = @{
    bin = "D:\project\Zeus\_git\service_hyperjobcenter_hyperjobmgm\job_mgm"
    remoteBinName = "job_mgm"
  }
}

Ensure-RemoteDir

if ($PSCmdlet.ParameterSetName -eq "ByPatch") {
  # 兼容两种传参方式：
  # -PatchName a b c
  # -PatchName "a,b,c"
  if ($PatchName.Count -eq 1 -and $PatchName[0] -like "*,*") {
    $PatchName = $PatchName[0].Split(",") | ForEach-Object { $_.Trim() } | Where-Object { $_ -ne "" }
  }

  $unknown = @()
  foreach ($p in $PatchName) {
    if (-not $map.ContainsKey($p)) { $unknown += $p }
  }
  if ($unknown.Count -gt 0) {
    Write-Err ("Unknown patch name(s): " + ($unknown -join ", "))
    Write-Info ("Supported patch names: " + (($map.Keys | Sort-Object) -join ", "))
    exit 2
  }

  foreach ($p in $PatchName) {
    $bin = $map[$p].bin
    $remoteBinName = $map[$p].remoteBinName
    Upload-IfExists $bin ($RemoteDir.TrimEnd("/") + "/" + $remoteBinName)
  }

  if (-not $SkipScript) {
    if (Test-Path -LiteralPath $updateScript) {
      Write-Info "Upload script: $updateScript -> $RemoteDir/update.sh"
      $scpArgs = @("-P", "$Port")
      if (-not [string]::IsNullOrWhiteSpace($IdentityFile)) {
        $scpArgs += @("-i", "$IdentityFile")
      }
      $remoteTarget = ("${User}@${TargetHost}:" + ('"' + "$RemoteDir/update.sh" + '"'))
      $scpArgs += @("$updateScript", $remoteTarget)
      & scp @scpArgs
      if ($LASTEXITCODE -ne 0) {
        throw "scp failed (exit=$LASTEXITCODE): $updateScript -> $remoteTarget"
      }

      Write-Info "chmod +x: $RemoteDir/update.sh"
      Run-Remote ("chmod +x " + "$RemoteDir/update.sh")
    } else {
      Write-Warn "Script not found, skipped: $updateScript"
    }
  } else {
    Write-Info "Skip script upload (-SkipScript)"
  }

  Write-Info ("Done (patch mode): " + ($PatchName -join ", "))
  exit 0
}

# ByFile: 上传任意文件 + update.sh
$fileName = Get-LeafName $LocalFile
Upload-IfExists $LocalFile ($RemoteDir.TrimEnd("/") + "/" + $fileName)

if (Test-Path -LiteralPath $updateScript) {
  Write-Info "Upload script: $updateScript -> $RemoteDir/update.sh"
  $scpArgs = @("-P", "$Port")
  if (-not [string]::IsNullOrWhiteSpace($IdentityFile)) {
    $scpArgs += @("-i", "$IdentityFile")
  }
  $remoteTarget = ("${User}@${TargetHost}:" + ('"' + "$RemoteDir/update.sh" + '"'))
  $scpArgs += @("$updateScript", $remoteTarget)
  & scp @scpArgs
  if ($LASTEXITCODE -ne 0) {
    throw "scp failed (exit=$LASTEXITCODE): $updateScript -> $remoteTarget"
  }

  Write-Info "chmod +x: $RemoteDir/update.sh"
  Run-Remote ("chmod +x " + "$RemoteDir/update.sh")
} else {
  Write-Warn "Script not found, skipped: $updateScript"
}

Write-Info "Done (file mode): $LocalFile"

