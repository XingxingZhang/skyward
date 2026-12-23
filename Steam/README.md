# Steam 版构建

v2.12.2 保留两张地图、三种玩法和本地回放。专用的 Steam Windows x64 导出预设使用 steam_pc 功能标记，应用数据与普通 PC 版本的 pilot.cfg 分离。商店后端、真实编号以及 Steamworks SDK 均不参与游戏启动。除 Steam 预设外，原导出预设保留单文件 PCK 嵌入方式。

## 构建

从项目根目录用 PowerShell 7 运行。需要 Godot 4.6.1 Standard 控制台版及匹配的 Windows x64 导出模板、.NET Framework 4.x 编译器。

```powershell
./Steam/Build-Steam.ps1 -Editor 'C:\Godot\Godot_v4.6.1-stable_win64_console.exe' -Destination 'dist/Steam-Next'
```

选未使用过的目标目录，避免覆盖前一份构建。脚本会执行导入和十一组测试，生成游戏内容、SHA-256 清单、配置生成工具、手工 VDF 模板及说明。游戏内容仅位于 content。发行流程见 [Release.md](Release.md)。Steam 预设与普通版共用界面和输入代码。

## 手柄与素材验证

Tools/steam_qa.gd 使用合成手柄事件验证模拟轴、失联、暂停、菜单、回放和设备设置分离。以带图形窗口的编辑器运行并传入 -- --test --steam-qa 可覆盖焦点切换。实体手柄和 Steam 客户端仍需实测。

商店美术与实机截图只需按更新批次重录。使用 Godot 4.6.1 控制台版，设定环境变量 SKY_CAPTURE 为仓库内 dist/SteamQA/keyart 或 dist/SteamQA/store-captures 的绝对路径。先创建这两个目录和 store-captures/frames。前者运行 Tools/steam_art.gd，后者在 1920 × 1080 下运行 Tools/steam_capture.gd，均使用 --path Game --script 加脚本绝对路径以及 -- --test --steam-qa。再从仓库根目录用安装了 Pillow 与 NumPy 的 Python 运行 Steam/Artwork.py，输出到 dist/Steam/Store。重新构建到其他目录时，请单独复制并复核商店素材。宣传片需要结合对应的实机帧与有权使用的音乐另行剪辑。
