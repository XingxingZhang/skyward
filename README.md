# 凌空 SKYWARD II · v2.8

在碧海群岛和雪岭峡湾之间飞行。你可以从跑道起飞，也可以直接进入空中，选择自由飞行、计时穿环或单人街机对战。游戏基于 Godot 4.6.1，支持离线游玩。

**本版更新**　歼-20、歼-35A 和歼-16 换上了用 Blender 重新制作的机身、座舱和涂装。歼-16 在机库和自由飞行中都会显示翼下外挂，试玩入口与常规启动的外观一致。

[![下载 Windows 通用安装包 · v2.8](Previews/download.svg)](https://github.com/XingxingZhang/skyward/releases/download/v2.8/Skyward-Setup-v2.8.exe)

[全部版本](https://github.com/XingxingZhang/skyward/releases)　·　[飞行指南](Windows/飞行指南.md)　·　[精彩瞬间](Previews/精彩瞬间.mp4)　·　[英雄归航](Previews/英雄归航.mp4)

![游戏实拍，歼-16 带翼下外挂飞过云层](Previews/J-16-Blender.png)

## 三款 Blender 重制机型

机库前三架依次是歼-20、歼-35A 和歼-16。点击机型卡片，按 **H** 隐藏界面，拖动鼠标旋转，滚轮缩放。飞行中按 **6** 环绕观察、**1** 回到机后、**3** 进入座舱。

下方是 Blender 多角度渲染。点击图片查看大图，点击「游戏画面」对照实时效果。

| 歼-20 · 威龙 | 歼-35A · 苍鹰 | 歼-16 · 潜龙 |
| :---: | :---: | :---: |
| [![歼-20 的鸭翼、三角主翼与双垂尾](Blender/J-20-preview.jpg)](Blender/J-20-preview.jpg) | [![歼-35A 的梯形主翼、平尾和灰色涂装](Blender/J-35A/J-35A-preview.jpg)](Blender/J-35A/J-35A-preview.jpg) | [![歼-16 的双座舱盖、双垂尾和中央尾锥](Blender/J-16/J-16-preview.jpg)](Blender/J-16/J-16-preview.jpg) |
| [游戏画面](Previews/J-20.png) · [翻滚视频](Previews/J-20.mp4) | [游戏画面](Previews/J-35A.png) · [机库](Previews/J-35A-机库.png) | [游戏画面](Previews/J-16-Blender.png) · [翻滚视频](Previews/J-16-Blender.mp4) |

![歼-16 的机库选机界面](Previews/J-16-机库.png)

## 开始游戏

**推荐安装版**　双击 `Skyward-Setup-v2.8.exe`，按照中文向导安装。程序会根据系统选择 x64 或 ARM64 版本。完成后可从桌面或开始菜单启动，无需安装 Godot。更新时先退出游戏，再运行新版安装包。升级和卸载都会保留本机存档。

**免安装版**　按电脑类型下载 ZIP，完整解压后运行 `Skyward-II.exe`。

| 电脑类型 | 下载 |
| --- | --- |
| Intel 或 AMD，64 位 Windows 10 / 11 | [x64 免安装版](https://github.com/XingxingZhang/skyward/releases/download/v2.8/Skyward-Windows-x64.zip) |
| 骁龙等 ARM 电脑，Windows 11 ARM64 | [ARM64 免安装版](https://github.com/XingxingZhang/skyward/releases/download/v2.8/Skyward-Windows-ARM64.zip) |

需要支持 OpenGL 3.3 的显卡驱动。不支持 32 位 Windows。Windows 10 尚未实机验证。当前安装程序未签名，Windows 可能提示“未知发布者”。请从本仓库的 Releases 页面下载。

首次启动会根据显卡和内存选择画质。点击机库右上角的「画质」可切换流畅、均衡、精细。按 **T** 选择跑道起飞或空中开局，按 **Enter** 开始。飞行中按 **C** 切换视角，按 **Esc** 暂停或查看操作指南。

![F-14 雄猫展开机翼飞越碧海群岛](Previews/F-14.png)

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
- Tools/bake.cjs 可选，默认保留三架 Blender 机型，用于从相邻的 `Skyward/src`（旧版网页工程，未随本仓库发布）的 V1 原创模型重新生成 GLB，依赖 Node、Playwright、Chrome 和 sharp。Three.js 声明见 Tools/LICENSE-three.txt。
- Tools/runway_qa.gd 检查起飞、刹车、跑道边界、重试、起落架、延迟计时、模式衔接及空中开局。
- Tools/qa.gd 验证 8 个机型与 6 种视角、两条地图航线、特技动作和对战结算。

## Blender 模型与试玩入口

下载可编辑的 Blender 5.2 工程：[歼-20](Blender/J-20.blend) · [歼-35A](Blender/J-35A/J-35A.blend) · [歼-16](Blender/J-16/J-16.blend)。贴图与棚灯环境已打包。游戏使用单独优化的模型，玩家无需安装 Blender。

要直达指定机型，在游戏所在目录用 PowerShell 运行下面任一行。进入自由飞行后默认从机外观察。

```powershell
.\Skyward-II.exe -- --j20-preview
.\Skyward-II.exe -- --j35a-preview
.\Skyward-II.exe -- --j16-preview
```

开发者可以用 Blender 5.2 打开上述工程，修改后以原名保存，再用 [模型导出脚本](Tools/bake_weilong.py) 更新对应的游戏外观。请保留仓库中的原有游戏 GLB，脚本会沿用其中的动画节点。以歼-16 为例，以下命令在仓库根目录运行，需要将 Blender 和 Godot 加入 PATH。

```powershell
blender -b Blender/J-16/J-16.blend --python-exit-code 1 -P Tools/bake_weilong.py
godot --headless --path Game --import
godot --path Game --script "$PWD/Tools/weilong_thumb.gd" -- --test --j16-preview
```

## 本机重新导出

使用 Godot 4.6.1 Standard 及同版本的 Windows 导出模板、PowerShell 7 和 Inno Setup 6.5 或更新的 6.x 版本。在仓库根目录运行以下命令，将编辑器路径替换为本机的控制台版路径。

```powershell
./Tools/build-windows.ps1 -Editor 'C:\Godot\Godot_v4.6.1-stable_win64_console.exe'
```

脚本运行六组回归测试，再导出两种架构并生成安装包和 ZIP，输出在 `dist/`。仅需免安装版时加 `-PortableOnly`，可跳过 Inno Setup。安装编译器位于其他目录时可用 `-Compiler` 指定 `ISCC.exe`。

推送到 `main` 后，[GitHub Actions](https://github.com/XingxingZhang/skyward/actions/workflows/windows.yml) 会构建并检查安装、覆盖安装、启动、卸载和存档保留。发布新版时同步更新工程版本、两个导出预设和本文下载链接，再推送对应的 `v主版本.次版本` 标签。测试通过后自动发布到 GitHub Releases。

导出或解压后，在程序所在目录运行 `.\Skyward-II.exe -- --tour` 可依次演示机场、不同视角、天气、特技、精彩瞬间和英雄归航，不写入玩家进度，演示结束后自动关闭。

## 资源声明

[Godot 许可](Windows/GODOT-LICENSE.txt) · [第三方声明](Windows/GODOT-COPYRIGHT.txt) · [配乐、语音和天空纹理来源](Windows/飞行指南.md#来源与许可)

Blender 棚灯环境使用 Greg Zaal 在 [Poly Haven](https://polyhaven.com/a/studio_small_01) 发布的 Studio Small 01（CC0）。

安装程序使用 [Inno Setup](https://jrsoftware.org/) 制作。仓库随附其[简体中文语言文件](https://github.com/jrsoftware/issrc/blob/main/Files/Languages/ChineseSimplified.isl)和[许可](Windows/Setup/LICENSE-Inno.txt)。
