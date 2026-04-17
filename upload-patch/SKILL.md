# 上传补丁到 Linux（覆盖写）

## 你提供的信息（不需要给我密码）
- **主机 IP**：例如 `10.0.0.10`
- **root 密码**：已完成免密登录后不再需要
- **需要上传的二进制/补丁名**：例如 `backup-mgm`，也支持一次多个
  - 可选：**IdentityFile**（私钥路径），例如 `C:\Users\<你>\.ssh\id_ed25519`

## 功能
将指定补丁的 **二进制文件** 和统一脚本 **`update.sh`** 上传到目标 Linux 服务器的 **`/patch`** 目录。

- **覆盖写**：目标端已存在同名文件则覆盖
- **源端二进制不存在则跳过**：打印日志 `此二进制文件不存在：<path>`
- **补丁映射可扩展**：后续新增补丁，只需在脚本映射表里加一项

## 源端路径映射（可追加）
- **backup-mgm**
  - bin: `D:\project\Zeus\_git\service_hyperbackup_backup-mgm\backup-mgm`
  - script: `D:\project\apollo_zeus_patch\common_data\update.sh`
- **backup_worker**
  - bin: `D:\project\Zeus\_git\service_hyperbackup_backup-worker\backup_worker`
  - script: `D:\project\apollo_zeus_patch\common_data\update.sh`
- **backup_sync_worker**
  - bin: `D:\project\Zeus\_git\service_hyperbackup_backup-sync-work\backup_sync_worker`
  - script: `D:\project\apollo_zeus_patch\common_data\update.sh`
- **job_mgm**
  - bin: `D:\project\Zeus\_git\service_hyperjobcenter_hyperjobmgm\job_mgm`
  - script: `D:\project\apollo_zeus_patch\common_data\update.sh`

> 如果你们的二进制文件名不是上面这些，把映射中的 `bin` 改为真实文件名即可。

## 使用方式

### 方式一：按补丁名上传（二进制 + update.sh）
在 PowerShell 执行（无需在某个仓库目录内）：

```powershell
& "$env:USERPROFILE\.cursor\skills\upload-patch\upload-patch.ps1" -PatchName backup-mgm -TargetHost 10.0.0.10 -User root -Port 22
```

已完成免密登录后，执行过程中**不需要输入密码**。

#### 一次上传多个二进制，但只上传一个 update.sh
```powershell
& "$env:USERPROFILE\.cursor\skills\upload-patch\upload-patch.ps1" -PatchName backup-mgm,backup_worker,backup_sync_worker -TargetHost 10.0.0.10 -User root -Port 22
```

#### 只上传二进制（跳过 update.sh）
```powershell
& "$env:USERPROFILE\.cursor\skills\upload-patch\upload-patch.ps1" -PatchName backup-mgm,backup_worker -TargetHost 10.0.0.10 -SkipScript
```

#### 指定私钥文件（可选）
```powershell
& "$env:USERPROFILE\.cursor\skills\upload-patch\upload-patch.ps1" -PatchName backup-mgm,backup_worker -TargetHost 10.0.0.10 -IdentityFile "$env:USERPROFILE\.ssh\id_ed25519"
```

### 方式二：按本地文件路径上传（文件 + update.sh）
如果你想上传任意本地文件（不走映射表）：

```powershell
& "$env:USERPROFILE\.cursor\skills\upload-patch\upload-patch.ps1" -LocalFile "D:\tmp\mybin" -TargetHost 10.0.0.10 -User root -Port 22
```

### 目标端目录
默认上传到 `/patch`，可改：

```powershell
& "$env:USERPROFILE\.cursor\skills\upload-patch\upload-patch.ps1" -PatchName backup-mgm -TargetHost 10.0.0.10 -RemoteDir "/patch"
```

## 常见问题
- **传不上去/Permission denied**：目标端 `/patch` 可能不可写。建议让目标端先执行一次：
  - `sudo mkdir -p /patch && sudo chmod 777 /patch`
- **网络不稳**：可在脚本里把 `scp` 换成 `rsync`（前提远端有 rsync）。

## update.sh 权限
脚本上传完成后会自动在目标端执行：
- `chmod +x /patch/update.sh`（若你自定义 `-RemoteDir`，则对应目录生效）

