# 凌空 SKYWARD II · Steam 交付说明

本目录为 Windows x64 的离线候选构建，基于 v2.12.3。主程序与 PCK 分离，支持 SteamPipe 增量更新。开发工具、商店图片、用户数据和密钥均不进入游戏目录。没有附带测试 App ID、Steamworks SDK 或第三方登录器。

## 1. 启动和核对

- 解压整个交付包，直接运行 `content\Skyward-II.exe`，保留同目录 PCK、视频编码器、使用说明和授权文件。支持离线启动，不依赖 Steam 客户端。
- 在 Steamworks 创建 Windows 64 位 Depot，把它加入测试者与正式发行所使用的 Packages。设置默认启动项为 `Skyward-II.exe`，系统 Windows，架构 64 位，无参数，工作目录为游戏根目录。无需运行安装程序。
- 系统语言为简体中文。将界面和语音按实际内容勾选，游戏内含少量中文合成无线电语音。发布前在无中文系统字体的英文 Windows 上检查所有文字。
- 录像功能使用 Windows Media Foundation 和 .NET Framework 4.x。在 Windows N 版上确认 Media Feature Pack。测试机需有 OpenGL 3.3 兼容驱动。主程序和编码器未签名。

## 2. 准备 SteamPipe

先取得此游戏的 App ID 与 Windows Depot ID。从 Steamworks 下载官方 SDK，在下列操作中使用 SDK 里的 ContentBuilder 和具备该应用权限的构建账号。在本交付目录打开 PowerShell 7。若电脑禁止运行脚本，请用下文的手工模板。

```powershell
$app = Read-Host 'App ID'
$depot = Read-Host 'Windows Depot ID'
.\New-SteamPipe.ps1 -AppId $app -DepotId $depot
```

脚本验证七个运行文件及 SHA-256，生成 `scripts\app_build_<AppID>_preview.vdf`。在 SteamPipe GUI 或 SteamCMD 中运行这份 VDF 先预览，检查 output 目录清单。登录时在 SteamCMD 交互窗口完成身份验证，勿把密码或验证码写进文件。

```text
login <构建账号名>
run_app_build "<完整路径>\scripts\app_build_<AppID>_preview.vdf"
quit
```

确认文件清单后，生成真正上传用的配置，仍然不会自动连接 Steam。

```powershell
.\New-SteamPipe.ps1 -AppId $app -DepotId $depot -UploadConfig
```

用相同步骤在 SteamCMD 中运行 `app_build_<AppID>_upload.vdf` 才会上传构建。两份配置都不含 SetLive。上传后先把 Build ID 指派到私有测试分支，使用测试账号从 Steam 下载验证。只有审核前才将已验收的版本指定到 default。在构建历史里保留可回退的上一个 Build ID。更新时先删去工作目录中的旧副本或选用新目录，避免遗留不受管理的文件。

### 不运行脚本时

将 `Templates/app_build.template.vdf` 复制到交付包根目录下新建的 `scripts` 文件夹，同时在根目录新建 `output` 文件夹。用文本编辑器将两个占位符替换为真实的纯数字编号，并另存为 `app_build_<AppID>_preview.vdf`。清单只含七个运行文件，使用模板时请自行对照 SHA256SUMS.txt 校验。预览成功后，复制该文件为 `app_build_<AppID>_upload.vdf`，只在副本中把 Preview 从 1 改成 0。请勿设置 SetLive。

## 3. 可选功能及测试范围

- 游戏提供本地荣誉和通用手柄事件支持。Steam Input 可选标准 Gamepad 模板。未集成原生 Steam 成就、排行榜、Steam 身份、DRM 或联机，不要给这些功能打勾。实体手柄全流程通过前先不要宣称完全支持手柄或 Steam Deck 认证。
- 存档目前以 Windows 用户为单位。Auto-Cloud 备选配置为 `WinAppDataRoaming`，子目录 `Godot\app_userdata\凌空 SKYWARD II\steam`，模式 `progress.cfg`，关闭递归。不要同步设备设置、整个目录或录像。用两个 Steam 账号共用同一 Windows 账户会共享该目录，生产环境开启前需处理用户隔离，并测试账号切换、跨机同步、离线冲突及恢复。未通过前不要启用云存档或标注支持。
- 在真实 Steam 客户端上验证冷启动、离线模式、覆盖更新、Overlay、切换焦点、断开手柄、两张地图、三种模式、录像导出及卸载后重新安装。为用户保留进度，确认按 Esc 可返回并退出。使用 x64 真机核定最低配置和推荐配置。

## 4. 提交前

用 Store 目录内的图文建商店页。确认最终商标与素材使用权、机型与标识、第三方授权、合成语音许可和商用发行权。按实际制作过程填报内容调查、生成式 AI 辅助使用和年龄分级，检查商店内容与实装功能一致。需要时补充开发者、发行商、定价、客服、隐私、收款与税务资料。先提交商店页审核，再提交构建。遵守 Steam Direct 等待期和至少两周的「即将推出」展示期。审核通过后还需要在 Steamworks 手动发行。

## Valve 官方资料

- [SteamPipe 上传](https://partner.steamgames.com/doc/sdk/uploading)
- [Steam Auto-Cloud](https://partner.steamgames.com/doc/features/cloud)
- [图像尺寸](https://partner.steamgames.com/doc/store/assets) · [图片规则](https://partner.steamgames.com/doc/store/assets/rules) · [宣传片](https://partner.steamgames.com/doc/store/trailer)
- [发布流程](https://partner.steamgames.com/doc/store/releasing) · [接入 Steamworks](https://partner.steamgames.com/doc/gettingstarted/onboarding)
