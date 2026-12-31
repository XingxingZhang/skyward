# 凌空 SKYWARD II · v2.14.0

在碧海群岛和雪岭峡湾之间飞行。从跑道起飞，或直接进入空中，体验自由飞行、计时穿环、空中对战或一对一狗斗。游戏基于 Godot 4.6.1，支持离线游玩。

[![下载 Windows 通用安装包 · v2.14.0](Previews/download.svg)](https://github.com/XingxingZhang/skyward/releases/download/v2.14.0/Skyward-Setup-v2.14.0.exe)

[免安装版](#开始游戏)　·　[全部版本](https://github.com/XingxingZhang/skyward/releases)　·　[飞行指南](Windows/飞行指南.md)　·　[精彩瞬间](Previews/精彩瞬间.mp4)　·　[英雄归航](Previews/英雄归航.mp4)

## v2.14.0 · 狗斗升级与沉浸式驾驶舱

在机库选择「狗斗」，按 **T** 切换新手、中级或高手，按 **Enter** 开始。新手从侧后方开始，中级迎头交汇，高手在随机方位接敌。新手和中级可在机库按 **G** 开关转向辅助。游戏会记住你的选择。

| 歼-20 · 稳定咬尾与导弹锁定 | 歼-16 · 三屏仪表与双手操纵 |
| :---: | :---: |
| [![狗斗追击状态与锁定提示](Previews/v2.14-Dogfight.png)](Previews/v2.14-Dogfight.png) | [![驾驶舱内的操纵杆、油门和手套](Previews/v2.14-Cockpit.png)](Previews/v2.14-Cockpit.png) |

- **狗斗**　左侧显示追击状态和咬尾时间，右侧显示导弹锁定。稳定跟住敌机后锁定更快。搜索音会逐渐加快，锁定后转为持续音。急转时可以看到翼尖凝结尾迹，听到风声和呼吸声。
- **驾驶舱**　按 **V** 在狗斗中切换到立体座舱，其他模式按 **3**。左手推动油门，右手食指扣动机炮扳机，拇指操作导弹按钮和目标选择开关。完整录像可从原视角回看这些动作。
- **外观**　歼-16 和歼-35A 的原厂涂装采用 F-18 风格的自然灰，保留原机编号和标识。修复了转向时天空中出现的虚线。

[查看狗斗难度、操作与回放说明](Windows/飞行指南.md#狗斗实验模式)

## v2.13.1 · F-18 重制与歼-16「远海蓝」

| 第 6 架 · F-18 大黄蜂 | 第 3 架 · 歼-16 潜龙 |
| :---: | :---: |
| [![F-18 飞行中的双喷口与翼下挂载](Previews/F-18.png)](Previews/F-18.png) | [![歼-16 远海蓝涂装](Previews/J-16-Ocean.png)](Previews/J-16-Ocean.png) |

- **F-18** 以双座 F/A-18F 超级大黄蜂为原型，用 Blender 重建了机身、座舱、进气口和双垂尾。双发尾焰和翼尖航迹已对齐新模型。[查看四视图](Blender/F-18/F-18-preview.jpg) · [下载 Blender 工程](Blender/F-18/F-18.blend)
- **歼-16** 新增专属涂装「远海蓝」，无需解锁。选择歼-16，从原厂涂装点一次涂装按钮或按手柄 **X** 即可切换。换到其他机型时仍保留之前的通用涂装。

## v2.13.0 · 一对一狗斗与双机回放

在机库选择**狗斗（实验模式）**，按 **Enter** 驾驶歼-20 与 F-35 迎头接敌。敌机会掉头追击、绕后和规避。双方都能使用机炮、导弹和干扰弹。原有的**空中对战**保留三波敌机和护盾，适合新手。

- 移动鼠标操纵飞机，左键发射机炮，锁定后按右键发射导弹，**X** 释放干扰弹。
- 按住**空格**跟踪敌机，松开恢复原视角。按 **1～5** 依次执行急转弯、桶滚、英麦曼、破 S 和剪刀机动。
- 胜负结算页按 **H** 回看精彩瞬间，按 **F** 查看整局录像。返回机库或再战前可以导出 MP4。[查看狗斗操作指南](Windows/飞行指南.md#狗斗实验模式)

## v2.12.3 · 起飞转入对战更流畅

修复空中对战模式下从跑道起飞、结束辅助爬升时的短暂停顿。游戏会在开局时提前准备敌机和特效，第一波敌机仍在爬升结束后出现。

## v2.12.2 · 重制 F-35 闪电 II

在机库选择第 **7** 架 **F-35**，按 **Enter** 开始飞行。新版重做了机身轮廓和涂装，让尾焰对准单发喷口，修复了弹舱关闭时舱盖凸出机腹的问题。原有五种涂装和六个飞行视角都可以继续使用。

[查看新版 F-35](Previews/F-35.png)　·　[Blender 工程](Blender/F-35/F-35.blend)

## v2.12.1 · 手柄操控与机库设置

支持标准手柄选机、飞行、空战和回放。机库按 **F10** 调整帧率上限、音量、手柄死区和俯仰方向。普通 Windows 版沿用原存档。详见[手柄操作](Windows/飞行指南.md#手柄)。

[Steam x64 离线测试包](https://github.com/XingxingZhang/skyward/releases/download/v2.14.0/Skyward-Steam-x64.zip) 使用独立本地存档，完整解压后运行 Skyward-II.exe。无需 Steam 客户端，尚未在 Steam 上架。[构建说明](Steam/README.md)

## v2.12 · 双地图升级与原视角回放

在**碧海群岛**掠过珊瑚浅滩、货港和海上风机，或沿**雪岭峡湾**的积雪岩壁、针叶林和浮冰低飞。两张地图保留了原有的机场和穿环航线。

[![碧海群岛与雪岭峡湾同机位对比，左侧为原版，右侧为新版极致画质](Previews/v2.12-maps.jpg)](Previews/v2.12-maps.jpg)

[查看海岸、峭壁和雨天跑道细节](Previews/v2.12-details.jpg)　·　[地图与画质设置](Windows/飞行指南.md#地图与画质)

在机库右上角选择 **极致** 可以穿越体积云。按 **O** 开关高速飞行时的边缘模糊，默认关闭。旧存档会保留原来的画质设置。

- **完整录像**按实战视角播放，保留座舱仪表、准星、目标标记和警报。按 **C** 可切到机后跟拍，再按一次回到原视角。
- **精彩瞬间**保留电影分镜，用双机同框、飞行尾迹和命中慢放呈现关键时刻。导出时，两种录像各自保留对应的视角。

## 回放与 MP4 导出

空中对战或狗斗结束后，在胜负结算页按 **F** 观看整局录像，按 **H** 重看自动剪辑的精彩瞬间。完整回放从跑道滑跑或空中开局开始，保留发动机、滑跑、发射和机炮音效。拖动进度条可以跳转，按空格暂停，按 **↑ / ↓** 切换 0.5 至 4 倍速。

| 完整回放 | 结算页导出 |
| :---: | :---: |
| [![完整回放的时间线和击落标记](Previews/v2.11-replay.png)](Previews/v2.11-replay.png) | [![胜利结算页上的两种导出按钮](Previews/v2.11-export.png)](Previews/v2.11-export.png) |

想保留这一局，请在离开结算页前点击 **导出完整录像** 或 **导出精彩瞬间**。游戏会将带立体声的 720p、30 帧/秒 MP4 保存到系统「视频」文件夹里的 `Skyward II` 目录。详见[导出指南](Windows/飞行指南.md#导出-mp4-视频)。

机库默认以约 57° 俯角展示飞机，按 **0** 复位。导出过程中最小化窗口会暂停导出，恢复窗口后自动继续。

[![机库选机界面的新俯视角度](Previews/v2.11-hangar.jpg)](Previews/v2.11-hangar.jpg)

## v2.10 · F-22、F-35 和 Su-57

v2.10 用 Blender 重制了三款机型。进入机库，选择「原厂涂装」，按 **H** 隐藏界面，拖动鼠标即可从不同角度查看。三架飞机都保留了原来的选机位置。

[![F-22、F-35 和 Su-57 的机库与飞行画面对照](Previews/Skyward-v2.10.jpg)](Previews/Skyward-v2.10.jpg)

| 机库位置 | 机型 | 游戏画面 | Blender |
| --- | --- | --- | --- |
| 第 4 架 | F-22 猛禽 | [截图](Previews/F-22.png) · [视频](Previews/F-22.mp4) | [渲染图](Blender/F-22/F-22-preview.jpg) · [工程](Blender/F-22/F-22.blend) |
| 第 7 架 | F-35 闪电 II | [截图](Previews/F-35.png) · [旧版视频](Previews/F-35.mp4) | [渲染图](Blender/F-35/F-35-preview.jpg) · [工程](Blender/F-35/F-35.blend) |
| 第 8 架 | Su-57 | [机库](Previews/Su-57-机库.png) · [飞行](Previews/Su-57.png) · [机腹](Previews/Su-57-机腹.png) | [四视图](Blender/Su-57/Su-57-preview.jpg) · [工程](Blender/Su-57/Su-57.blend) |

## 开始游戏

**推荐安装版**　双击 `Skyward-Setup-v2.14.0.exe`，按照中文向导安装。程序会根据系统选择 x64 或 ARM64 版本。完成后可从桌面或开始菜单启动，无需安装 Godot。更新时先退出游戏，再运行新版安装包。升级和卸载都会保留本机存档。

**免安装版**　按电脑类型下载 ZIP，完整解压后运行 `Skyward-II.exe`。请将视频导出组件 `Skyward-Encoder.exe` 保留在同一目录。

| 电脑类型 | 下载 |
| --- | --- |
| Intel 或 AMD，64 位 Windows 10 / 11 | [x64 免安装版](https://github.com/XingxingZhang/skyward/releases/download/v2.14.0/Skyward-Windows-x64.zip) |
| 骁龙等 ARM 电脑，Windows 11 ARM64 | [ARM64 免安装版](https://github.com/XingxingZhang/skyward/releases/download/v2.14.0/Skyward-Windows-ARM64.zip) |

需要支持 OpenGL 3.3 的显卡驱动。不支持 32 位 Windows。Windows 10 尚未实机验证。当前安装程序未签名，Windows 可能提示“未知发布者”。请从本仓库的 Releases 页面下载。

首次启动会根据显卡和内存选择画质。点击机库右上角的「画质」可切换流畅、均衡、精细、极致。极致档开启体积云，按 **O** 可切换高速飞行时的边缘模糊。按 **T** 选择跑道起飞或空中开局，按 **Enter** 开始。飞行中按 **C**（狗斗按 **V**）切换视角，按 **Esc** 暂停或查看操作指南。

![游戏机库中的新版 F-14，左侧可见机翼收展按钮](Previews/F-14-hangar.jpg)

## F-14 雄猫 · 可变后掠翼

**v2.9 重新制作了 F-14 的双座座舱、固定翼根和左右外翼。** 在机库选择第 5 架飞机，按 **V** 展开或收拢机翼。飞行中也可以切换，收展途中再按一次，机翼会从当前位置反向转动。

[![游戏实录，F-14 在云层上方从展翼切换至后掠，再平滑展开](Previews/F-14-flight.webp)](Previews/F-14-sweep.mp4)

[播放 8 秒实机视频](Previews/F-14-sweep.mp4)　·　[展开大图](Previews/F-14-open.png)　·　[后掠大图](Previews/F-14-swept.png)

想看清翼形变化，在机库按 **T** 选择「空中开局」，按 **Enter** 起飞，再按 **6** 进入环绕视角。拖动鼠标转到斜上方，滚轮拉近，按 **V** 切换。按 **1** 回到机后，按 **3** 进入座舱。

## Blender 重制机型

[F-22 和 F-35 对照图](Previews/Raptor-Lightning.jpg) · [三款新版机型](Previews/Skyward-v2.10.jpg)

点击下方渲染图查看大图，或打开对应的游戏截图，对照机库和飞行中的效果。

| F-14 · 雄猫 | 歼-20 · 威龙 |
| :---: | :---: |
| [![F-14 展开、过渡与后掠三种姿态](Blender/F-14/F-14-preview.jpg)](Blender/F-14/F-14-preview.jpg) | [![歼-20 的鸭翼、三角主翼与双垂尾](Blender/J-20-preview.jpg)](Blender/J-20-preview.jpg) |
| [展开](Previews/F-14-open.png) · [后掠](Previews/F-14-swept.png) | [游戏画面](Previews/J-20.png) · [机腹](Previews/J-20-机腹.png) · [翻滚视频](Previews/J-20.mp4) |

| 歼-35A · 苍鹰 | 歼-16 · 潜龙 |
| :---: | :---: |
| [![歼-35A 的梯形主翼、平尾和灰色涂装](Blender/J-35A/J-35A-preview.jpg)](Blender/J-35A/J-35A-preview.jpg) | [![歼-16 的双座舱盖、双垂尾和中央尾锥](Blender/J-16/J-16-preview.jpg)](Blender/J-16/J-16-preview.jpg) |
| [游戏画面](Previews/J-35A.png) · [机库](Previews/J-35A-机库.png) | [游戏画面](Previews/J-16-Blender.png) · [机库](Previews/J-16-机库.png) · [翻滚视频](Previews/J-16-Blender.mp4) |

## 游戏特色

八款基础机型和一款可解锁的原创机型，六种视角，四种天气与时间组合。对战结束后会自动剪辑本局的慢动作精彩瞬间，胜利后还有编队归航表演。按 **U** 在机库查看本地荣誉进度。

飞机外形、运动参数和座舱为游戏化设计。存档保存在本机，不随源码分发。

## 工程

使用 Godot 4.6.1 Standard 导入 [Game/project.godot](Game/project.godot)，运行 Main.tscn。主场景在运行时构造机场、飞行世界、飞机实例和 UI。工程包含所需全部美术资源，正常编辑和运行无需 V1、Node.js、Unity 或网络。首次打开要等待 Godot 导入 GLB 和纹理。

- highlights.gd 记录本局视角、动作与仪表。完整录像默认使用原视角并保留飞行仪表，按 C 切换跟拍。精彩瞬间使用独立的电影镜头，呈现发射、飞行尾迹和命中慢放。Tools/pov_qa.gd 检查六种视角、仪表读数和画面标记。Tools/reel_qa.gd 验证胜负回放及结算衔接。Tools/replay_score.py 用 NumPy 合成原创配乐。实机视频见 [精彩瞬间](Previews/精彩瞬间.mp4)。
- homecoming.gd 管理英雄归航、动态编队、彩烟、夜航演出、胜利记录及本地奖励。Tools/home_qa.gd 和 Tools/film_home.gd 分别用于回归检验与实机预览录制。Tools/anthem.py 使用 NumPy 合成配乐和无线电音效。
- Tools/firebird.js 是原创隐藏机型的美术脚本，使用下方可选的旧版素材工具链时，运行 `node Tools/bake.cjs --bonus` 可单独重建。
- departure.gd 与 strip.gdshader 实现跑道、滑跑、抬头、收轮和辅助爬升。默认选择跑道起飞，机库按 T 切换到空中开局。
- main.gd 管理输入、飞行、相机、收展翼和机动。
- world.gd 管理天气和光照，relief.gd 用四级网格显示 20 米间距的地形，coast_towns.gd 布置城镇、港口、林地和地标。land.gdshader、ocean.gdshader 与 cloud_layer.gdshader 分别绘制山地、海面和体积云。
- 地景资源随游戏分发。开发时如需重新生成，先用 Godot 运行 Tools/base_relief.gd 输出两份原始高度数据，再将该目录传给 Tools/bake_relief.py。Tools/bake_landscape_art.py 的两个参数依次是地表和天空素材目录及 FFmpeg 路径。详见[素材说明](Windows/飞行指南.md#来源与许可)。
- cockpit.gd、instruments.gd 创建立体座舱和三块 SubViewport 仪表。
- interface.gd、arcade.gd 和 vapor.gd 分别实现 HUD、街机模式及特效。
- Tools/bake.cjs 可选，默认保留已有的 Blender 机型，用于从相邻的 `Skyward/src`（旧版网页工程，未随本仓库发布）的 V1 原创模型重新生成 GLB，依赖 Node、Playwright、Chrome 和 sharp。Three.js 声明见 Tools/LICENSE-three.txt。
- Tools/runway_qa.gd 检查起飞、刹车、跑道边界、重试、起落架、延迟计时、模式衔接及空中开局。
- Tools/qa.gd 验证 8 个机型与 6 种视角、两条地图航线、特技动作和对战结算。
- Tools/f18_qa.gd 检查 F-18 的挂载、尾焰、起飞、视角及回放。Tools/j16_ocean_qa.gd 检查「远海蓝」贴图、涂装切换与其他机型的兼容性。
- Tools/f14_qa.gd 检查 F-14 的机翼对称性、转轴、收展途中反向、涂装和切换机型后的复位。

- Tools/raptor_lightning_qa.gd 检查 F-22、F-35 和 Su-57 的涂装、视角、跑道和空中开局。

## Blender 模型与试玩入口

机库前八架飞机均有可编辑的 Blender 5.2 工程。除上方的 F-18、F-22、F-35 和 Su-57 外，还可下载  [F-14](Blender/F-14/F-14.blend) · [歼-20](Blender/J-20.blend) · [歼-35A](Blender/J-35A/J-35A.blend) · [歼-16](Blender/J-16/J-16.blend)。贴图与棚灯环境已打包。游戏使用单独优化的模型，玩家无需安装 Blender。

在 F-14 工程中按空格播放机翼动画。第 1 帧为展开，第 44 帧为过渡，第 64 帧为后掠，第 128 帧回到展开。

要直达指定机型，在游戏所在目录用 PowerShell 运行下面任一行。进入自由飞行后默认从机外观察。

```powershell
.\Skyward-II.exe -- --f18-preview
.\Skyward-II.exe -- --f14-preview
.\Skyward-II.exe -- --j20-preview
.\Skyward-II.exe -- --j35a-preview
.\Skyward-II.exe -- --j16-preview
.\Skyward-II.exe -- --f22-preview
.\Skyward-II.exe -- --f35-preview
.\Skyward-II.exe -- --su57-preview
```

在机库直接选中歼-16「远海蓝」可运行 ` .\Skyward-II.exe -- --j16-ocean `。

开发者可以用 Blender 5.2 打开上述工程，修改后以原名保存，再用 [模型导出脚本](Tools/bake_weilong.py) 更新对应的游戏外观。请保留仓库中的原有游戏 GLB，脚本会沿用其中的动画节点。以 F-14 为例，以下命令在仓库根目录运行，需要将 Blender 和 Godot 加入 PATH。

```powershell
blender -b Blender/F-14/F-14.blend --python-exit-code 1 -P Tools/bake_weilong.py
godot --headless --path Game --import
godot --path Game --script "$PWD/Tools/weilong_thumb.gd" -- --test --f14-preview
```

## 本机重新导出

使用 Godot 4.6.1 Standard 及同版本的 Windows 导出模板、PowerShell 7 和 Inno Setup 6.5 或更新的 6.x 版本。在仓库根目录运行以下命令，将编辑器路径替换为本机的控制台版路径。

```powershell
./Tools/build-windows.ps1 -Editor 'C:\Godot\Godot_v4.6.1-stable_win64_console.exe'
```

导出视频依赖随游戏分发的 Skyward-Encoder.exe，使用 Windows Media Foundation 编码 H.264 和 AAC。构建脚本会用 Windows 自带的 .NET Framework 编译器从 [ReplayEncoder.cs](Tools/ReplayEncoder.cs) 生成该组件。首次在编辑器内测试导出前可先执行一次上述构建，或单独运行以下命令。

```powershell
& "$env:WINDIR\Microsoft.NET\Framework64\v4.0.30319\csc.exe" /nologo /optimize+ /target:exe /platform:anycpu /out:Windows\Skyward-Encoder.exe Tools\ReplayEncoder.cs
```

构建脚本运行十组回归测试，再导出两种架构并生成安装包和 ZIP，输出在 `dist/`。仅需免安装版时加 `-PortableOnly`，可跳过 Inno Setup。安装编译器位于其他目录时可用 `-Compiler` 指定 `ISCC.exe`。

推送到 `main` 后，[GitHub Actions](https://github.com/XingxingZhang/skyward/actions/workflows/windows.yml) 会构建并检查安装、覆盖安装、启动、卸载和存档保留。发布新版时同步更新工程版本、三个导出预设和本文下载链接，再推送对应的版本标签（例如 v2.14.0）。测试通过后自动发布到 GitHub Releases。

导出或解压后，在程序所在目录运行 `.\Skyward-II.exe -- --tour` 可依次演示机场、不同视角、天气、特技、精彩瞬间和英雄归航，不写入玩家进度，演示结束后自动关闭。

## 资源声明

[Noto Sans SC 字体许可](Windows/OFL-NotoSansSC.txt) · [Godot 许可](Windows/GODOT-LICENSE.txt) · [第三方声明](Windows/GODOT-COPYRIGHT.txt) · [配乐、语音和天空纹理来源](Windows/飞行指南.md#来源与许可)

Blender 棚灯环境使用 Greg Zaal 在 [Poly Haven](https://polyhaven.com/a/studio_small_01) 发布的 Studio Small 01（CC0）。

安装程序使用 [Inno Setup](https://jrsoftware.org/) 制作。仓库随附其[简体中文语言文件](https://github.com/jrsoftware/issrc/blob/main/Files/Languages/ChineseSimplified.isl)和[许可](Windows/Setup/LICENSE-Inno.txt)。
