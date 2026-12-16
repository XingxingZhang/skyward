# SkywardGodot

**凌空 SKYWARD II · v2.4** 是一款使用 Godot 4.6.1 开发的离线 3D 飞行游戏。可以在机库环绕查看飞机，从跑道起飞，进入立体座舱，在海岛与雪岭之间自由飞行、挑战计时穿环，或参加单人街机对战。

[下载 Windows ARM64 版](https://github.com/XingxingZhang/SkywardGodot/raw/refs/heads/main/Skyward-II-Windows-ARM64.zip) · [飞行指南](Windows/飞行指南.md) · [精彩瞬间](Previews/精彩瞬间.mp4) · [英雄归航](Previews/英雄归航.mp4)

![凌空机库](Previews/机库.png)

## 开始游戏

- **Windows ARM64** 用户可下载 ZIP，解压后双击 `Skyward-II.exe`，无需安装 Godot。请保留随附的许可与版权声明。
- **其他平台** 可安装对应平台的 [Godot 4.6.1 Standard](https://godotengine.org/download/archive/4.6.1-stable/)，导入 [Game/project.godot](Game/project.godot) 后按 F5 运行。预编译包仅在 Windows ARM64 上验证过。
- 在机库按 **T** 切换跑道起飞和空中开局，按 **Enter** 开始。飞行中按 **C** 切换视角，按 **Esc** 暂停或查看操作指南。

![第一人称座舱](Previews/座舱.png)

## 游戏特色

八款基础机型和一款可解锁的原创机型，六种视角，四种天气与时间组合。对战结束后会自动剪辑本局的慢动作精彩瞬间，胜利后还有编队归航表演。按 **U** 在机库查看本地荣誉进度。

飞机外形、运动参数和座舱为游戏化设计。存档保存在本机，不随源码分发。

## 工程

使用 Godot 4.6.1 Standard 导入 [Game/project.godot](Game/project.godot)，运行 Main.tscn。主场景在运行时构造机场、飞行世界、飞机实例和 UI。工程包含所需全部美术资源，正常编辑和运行无需 V1、Node.js、Unity 或网络。首次打开要等待 Godot 导入 GLB 和纹理。

- highlights.gd 采样本局姿态和动作，剪辑片段并用独立镜头回放。Tools/reel_qa.gd 验证胜负回放及结算衔接。Tools/replay_score.py 用 NumPy 合成原创配乐。实机视频见 [精彩瞬间](Previews/精彩瞬间.mp4)。
- homecoming.gd 管理英雄归航、动态编队、彩烟、夜航演出、胜利记录及本地奖励。Tools/home_qa.gd 和 Tools/film_home.gd 分别用于回归检验与实机预览录制。Tools/anthem.py 使用 NumPy 合成配乐和无线电音效。
- Tools/firebird.js 是原创隐藏机型的美术脚本，使用下方可选的旧版素材工具链时，运行 `node Tools/bake.cjs --bonus` 可单独重建。
- departure.gd 与 strip.gdshader 实现跑道、滑跑、抬头、收轮和辅助爬升。默认选择跑道起飞，机库按 T 切换到空中开局。
- main.gd 管理输入、飞行、相机、收展翼和机动。
- world.gd、land.gdshader、sky.gdshader、apron.gdshader 构建天空、海面、地形与机场。
- cockpit.gd、instruments.gd 创建立体座舱和三块 SubViewport 仪表。
- interface.gd、arcade.gd 和 vapor.gd 分别实现 HUD、街机模式及特效。
- Tools/bake.cjs 可选，用于从相邻的 `Skyward/src`（旧版网页工程，未随本仓库发布）的 V1 原创模型重新生成 GLB，依赖 Node、Playwright、Chrome 和 sharp。Three.js 声明见 Tools/LICENSE-three.txt。
- Tools/runway_qa.gd 检查起飞、刹车、跑道边界、重试、起落架、延迟计时、模式衔接及空中开局。
- Tools/qa.gd 验证 8 个机型与 6 种视角、两条地图航线、特技动作和对战结算。

## 本机重新导出

在 Godot 编辑器的「管理导出模板」中安装 4.6.1 对应模板。以下 PowerShell 示例从仓库根目录运行，需先将编辑器可执行文件加入 PATH，或将 `$editor` 改为本机路径。

```powershell
$editor = 'godot'
& $editor --headless --path Game --import
& $editor --headless --path Game --script "$PWD\Tools\qa.gd" -- --test
& $editor --headless --path Game --export-release 'Windows ARM64'
```

导出或解压后，在程序所在目录运行 `.\Skyward-II.exe -- --tour` 可依次演示机场、不同视角、天气、特技、精彩瞬间和英雄归航，不写入玩家进度，演示结束后自动关闭。

## 资源声明

[Godot 许可](Windows/GODOT-LICENSE.txt) · [第三方声明](Windows/GODOT-COPYRIGHT.txt) · [配乐、语音和天空纹理来源](Windows/飞行指南.md#来源与许可)
