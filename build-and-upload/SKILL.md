# 编译并上传二进制（x86/arm）

## 功能
在本地编译指定服务的 Go 二进制（默认 **x86=amd64**，可选 **arm=arm64**），编译产物输出到对应仓库根目录，然后自动调用用户级 `upload-patch` SKILL 上传到目标服务器的 `/patch`。

## 支持的服务与目录
- **backup-mgm**：`D:\project\Zeus\_git\service_hyperbackup_backup-mgm`
- **backup_worker**：`D:\project\Zeus\_git\service_hyperbackup_backup-worker`
- **backup_sync_worker**：`D:\project\Zeus\_git\service_hyperbackup_backup-sync-work`
- **job_mgm**：`D:\project\Zeus\_git\service_hyperjobcenter_hyperjobmgm`

## 使用方式（PowerShell）
无需进入某个仓库目录，直接执行：

### 默认 x86（amd64）编译 + 上传
```powershell
& "$env:USERPROFILE\.cursor\skills\build-and-upload\build-and-upload.ps1" -TargetHost 10.4.109.52 -Service backup-mgm
```

### 指定 x86（amd64）编译 + 上传
```powershell
& "$env:USERPROFILE\.cursor\skills\build-and-upload\build-and-upload.ps1" -TargetHost 10.4.109.52 -Service backup-mgm -Arch x86
```

### 指定 arm（arm64）编译 + 上传
```powershell
& "$env:USERPROFILE\.cursor\skills\build-and-upload\build-and-upload.ps1" -TargetHost 10.4.109.52 -Service backup-mgm -Arch arm
```

### 只编译不上传（可选）
```powershell
& "$env:USERPROFILE\.cursor\skills\build-and-upload\build-and-upload.ps1" -TargetHost 10.4.109.52 -Service backup-mgm -SkipUpload
```

### 指定私钥文件（可选）
```powershell
& "$env:USERPROFILE\.cursor\skills\build-and-upload\build-and-upload.ps1" -TargetHost 10.4.109.52 -Service backup-mgm -IdentityFile "$env:USERPROFILE\.ssh\id_ed25519"
```

## 编译环境设置（脚本内会执行）
脚本会按要求执行以下设置（`go env -w`）：
- `GOOS=linux`
- `GOARCH=amd64`（x86）或 `arm64`（arm）
- `GO111MODULE=on`
- `GOPROXY=https://goproxy.aishu.cn,direct`
- `GOSUMDB=off`
- `GOPRIVATE=gitlab2.aishu.cn,devops.aishu.cn`

## 上传行为
编译完成后会调用用户级：
- `$env:USERPROFILE\.cursor\skills\upload-patch\upload-patch.ps1`

并按服务名上传对应二进制；`update.sh` 仍由 `upload-patch` 负责上传与 `chmod +x`。

