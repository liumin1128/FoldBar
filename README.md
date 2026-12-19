<p align="center">
  <img src="docs/images/icon.png" width="120" height="120" alt="FoldBar 应用图标">
</p>

<h1 align="center">FoldBar</h1>

<p align="center"><strong>让 macOS 菜单栏只留下此刻需要的图标。</strong></p>

<p align="center">
  <a href="https://github.com/liumin1128/FoldBar/releases/latest"><img alt="GitHub Release" src="https://img.shields.io/github/v/release/liumin1128/FoldBar?style=flat-square&label=release&color=18b8a6"></a>
  <img alt="macOS 27.0 或更高版本" src="https://img.shields.io/badge/macOS-27.0%2B-111827?style=flat-square&logo=apple&logoColor=white">
  <img alt="Apple Silicon arm64" src="https://img.shields.io/badge/Apple%20Silicon-arm64-111827?style=flat-square">
  <img alt="Swift 6" src="https://img.shields.io/badge/Swift-6-F05138?style=flat-square&logo=swift&logoColor=white">
</p>

<p align="center">
  <a href="#下载安装">下载安装</a> ·
  <a href="#使用">使用</a> ·
  <a href="#工作方式和限制">限制</a> ·
  <a href="#从源代码构建">构建</a> ·
  <a href="#项目结构">项目结构</a>
</p>

FoldBar 是一个中文 macOS 菜单栏整理工具：按住 **⌘ Command** 拖动菜单栏图标，把不需要时刻露出的图标放到箭头左侧。图标不会被移走或重新排序；FoldBar 只是用系统合成层在原位遮住它们，需要时再将它们显示出来。

项目灵感来自 [Dimble](https://github.com/fif7y/dimble)，使用 Swift 和 AppKit 独立实现。

## 预览

下图为 FoldBar 在 macOS 27.3 上运行时的菜单栏截屏。截图仅保留菜单栏右侧区域，放大 2 倍后用细框标出了 FoldBar 箭头。

<p align="center">
  <img src="docs/images/screenshot-expanded.png" width="1120" alt="FoldBar 展开状态：箭头左侧的菜单栏图标原位显示，右侧图标常驻">
  <br>
  <sub><b>展开</b>：指针进入菜单栏后，箭头左侧的图标在原位显示；箭头指向右侧。</sub>
</p>

<p align="center">
  <img src="docs/images/screenshot-folded.png" width="1120" alt="FoldBar 收起状态：箭头左侧的菜单栏图标仍在原位，但被菜单栏背景遮挡">
  <br>
  <sub><b>收起</b>：箭头左侧图标仍保留系统布局位置，但被原位遮挡；右侧图标继续常驻。</sub>
</p>

## 特点

- **原位收起，不重排图标。** 箭头左侧自动收起，右侧始终常驻；不改变菜单栏项宽度，也不修改 macOS 保存的图标顺序。
- **原生交互，随手可用。** 指针进入菜单栏即展开，离开后默认 0.75 秒收起；拖动图标时暂停自动收放。
- **可调延迟与快捷键。** 右键菜单可调整悬停和移开的延迟、开关 `⌥⌘,` 切换快捷键，或退出 FoldBar。
- **登录时自动启动。** 右键菜单可随时开启或关闭系统登录项，由 macOS 管理，不安装 LaunchAgent 或额外助手。
- **轻量且克制。** Swift 6 + AppKit，无第三方依赖；不需要辅助功能或屏幕录制权限，不联网，偏好仅保存在本机。
- **关注边界情况。** 适配多显示器、摄像头缺口和自动隐藏的菜单栏，并在系统不支持原位遮挡时保持图标可见。

## 下载安装

要求 **Apple 芯片（arm64）** 和 **macOS 27.0 或更高版本**。开发和验证环境为 macOS 27.3（Apple M5 Pro）。

**[下载 FoldBar 0.5.0](https://github.com/liumin1128/FoldBar/releases/download/v0.5.0/FoldBar-0.5.0-macOS-arm64.zip)** · [SHA-256 校验文件](https://github.com/liumin1128/FoldBar/releases/download/v0.5.0/SHA256SUMS.txt)

1. 下载 ZIP 并解压，得到 `FoldBar.app`。
2. 将 `FoldBar.app` 拖到“应用程序”文件夹。
3. 启动 FoldBar，菜单栏会出现一个小箭头。

> [!NOTE]
> FoldBar 使用本地 ad-hoc 签名，未经 Apple 公证。首次启动如被 macOS 阻止，请先确认压缩包来自本仓库 Release 且 SHA-256 匹配，然后前往 **系统设置 → 隐私与安全性**，点击“仍要打开”。也可以在终端执行 `xattr -dr com.apple.quarantine /Applications/FoldBar.app` 后重试。

## 使用

1. 启动 FoldBar 后，菜单栏会出现一个箭头：**‹** 表示左侧已收起，**›** 表示已展开。
2. 把指针移入菜单栏，箭头左侧的图标默认立即在原位显示；移开后默认 0.75 秒收起。
3. 按住 **⌘ Command**，用 macOS 自带的拖动手势把图标拖到箭头左侧或右侧。左侧自动收起，右侧常驻；拖动期间不会自动收放。
4. 展开和收起时，箭头只改变方向。图标跨过分界或右侧图标宽度变化时，由 macOS 重新安排位置。

| 操作 | 效果 |
| --- | --- |
| 指针进入 / 离开菜单栏 | 默认立即展开 / 0.75 秒后收起；拖动时暂停自动收放 |
| 单击箭头或按 `⌥⌘,` | 手动切换。单击收起后，移出菜单栏再移入即可展开 |
| 右键单击箭头 | 调整“悬停展开延迟”（立即、0.15、0.25、0.5 秒）和“移开收起延迟”（立即、0.5、0.75、1、2、3、5 秒）；开关“登录时自动启动”和快捷键；退出 |
| 退出 FoldBar | 立即移除遮挡、显示原有图标，保留系统排列 |

### 登录时自动启动

右键单击菜单栏箭头，选择 **“登录时自动启动”**。勾选表示 FoldBar 已注册为系统登录项；再次选择即可取消，当前运行不受影响，只会在下次登录时不再自动启动。

该功能使用 macOS 自带的 `SMAppService.mainApp`，不会安装 LaunchAgent 或额外助手。若菜单中出现 **“需要批准 · 打开登录项设置…”**，说明登录项已注册但被系统暂停；选择该项（或前往 **系统设置 → 通用 → 登录项与扩展**）允许 FoldBar 即可。若注册或注销失败，FoldBar 会弹窗显示系统返回的错误。

## 工作方式和限制

- **原位遮挡，而非移除。** 展开和收起不改变菜单栏项的宽度。折叠时，FoldBar 在箭头左侧用菜单栏背景遮住图标，展开时直接移除遮挡。图标始终留在原位并继续占用系统布局空间，也仍在正常运行。菜单栏太满时，被 macOS 自己放入溢出区的项目仍可能需要从系统入口打开。
- **遮挡边界。** 遮挡范围从屏幕中线延伸到箭头左缘；有摄像头缺口的屏幕以右侧菜单栏区域为界。跨过中线的图标可能仍会露出，特别长的应用菜单也可能暂时被遮住；指针进入菜单栏即可查看。
- **系统自动隐藏。** 系统自动隐藏菜单栏时，FoldBar 会撤掉遮挡，避免盖住窗口内容。
- **隐私。** 展开和收起无需辅助功能或屏幕录制权限。为避免打断已打开的菜单，FoldBar 只读取窗口的层级元数据，不读取屏幕图像，不模拟鼠标拖动，也不联网。图标顺序由 macOS 保存，延迟和快捷键偏好保存在本机。
- **登录项。** “登录时自动启动”由 macOS 的 ServiceManagement 框架管理并保存开关状态，每次打开右键菜单都会读取最新状态；不额外保存可能过期的偏好。
- **兼容性。** 已在 Apple 芯片的 macOS 27.3 上验证，构建目标为 macOS 27.0、arm64。原位收起使用非公开的 Core Animation 背景图层和滤镜，系统升级可能影响兼容性；检测到接口不可用时，FoldBar 会保持图标可见。

## 从源代码构建

需要包含 macOS 27 SDK 的 Apple Command Line Tools、Swift 6，以及 Apple 芯片 Mac；没有第三方依赖。

```sh
make          # 构建 dist/FoldBar.app
make test     # 运行 54 项逻辑检查
make release  # 运行测试、构建应用，并生成带版本号的 ZIP 和 SHA256SUMS.txt
make install  # 复制到 /Applications/FoldBar.app；已有安装时不会覆盖
make run      # 启动安装版本，未安装时先执行安装
make clean    # 清除 .build/ 和 dist/
```

`dist/` 和 `.build/` 是本地产物，不进入 Git。对外发布的压缩包和校验值统一由 [GitHub Releases](https://github.com/liumin1128/FoldBar/releases) 托管。

## 项目结构

```text
Sources/
  FoldBarApp.swift    应用入口、右键菜单与偏好切换逻辑
  LaunchAtLogin.swift 登录项开关、状态同步与系统设置入口
  Divider.swift       菜单栏箭头的状态与遮挡刷新
  BarCover.swift      原位遮挡面板与系统合成层
  Interactions.swift  悬停、拖动保护与定时器
  Folding.swift       边界计算、悬停状态机、偏好持久化
  ToggleShortcut.swift 全局快捷键
Tests/
  FoldingTests.swift  54 项逻辑检查
Tools/
  DrawIcon.swift      生成多尺寸图标
Resources/
  Info.plist          macOS 应用清单
docs/images/          README 截图与应用图标
Makefile              构建、测试、安装与发布打包
CHANGELOG.md          版本记录
```

## 更新记录

见 [CHANGELOG.md](CHANGELOG.md)。

## 致谢

感谢 [Dimble](https://github.com/fif7y/dimble) 提供的设计灵感。FoldBar 是独立实现，与 Dimble 项目不存在隶属关系。
