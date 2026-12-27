<p align="center">
  <img src="docs/images/overview.png" width="1200" alt="FoldBar 菜单栏实拍对比。移入时箭头左侧图标展开，移开后自动收起，右侧图标保持可见。">
</p>

<p align="center">
  <strong><a href="https://github.com/liumin1128/FoldBar/releases/download/v0.5.1/FoldBar-0.5.1-macOS-arm64.zip">下载 FoldBar 0.5.1（ZIP）</a></strong> ·
  <a href="https://github.com/liumin1128/FoldBar/releases/latest">最新发布</a> ·
  <a href="#下载安装">安装说明</a> ·
  <a href="#从源代码构建">源码构建</a>
</p>

**FoldBar** 是一款用 Swift 和 AppKit 编写的 macOS 菜单栏整理工具。按住 **⌘ Command** 拖动图标，把偶尔使用的放在箭头左侧，常用的放在右侧。鼠标移入菜单栏时，收起的图标直接在原位显示，箭头和右侧图标保持不动。

上图使用 macOS 27.3 下同一区域的两张实拍截图。查看原图 [展开](docs/images/screenshot-expanded.png) · [收起](docs/images/screenshot-folded.png)

## 下载安装

适用于 **Apple 芯片（arm64）** 和 **macOS 27.0 或更高版本**。已在 macOS 27.3 上验证。

1. [下载 FoldBar 0.5.1](https://github.com/liumin1128/FoldBar/releases/download/v0.5.1/FoldBar-0.5.1-macOS-arm64.zip)，解压得到 `FoldBar.app`。
2. 将应用拖入“应用程序”文件夹。升级前先退出旧版。
3. 打开 FoldBar。菜单栏出现箭头后，即可按住 ⌘ 拖动图标。

> [!NOTE]
> 发行版采用本地临时签名，未经 Apple 公证。首次启动时 macOS 可能提示无法验证开发者。请先核对来源和校验值，确认信任后再通过“系统设置 → 隐私与安全性”允许打开。

<details>
<summary>验证下载的 ZIP</summary>

把 [SHA256SUMS.txt](https://github.com/liumin1128/FoldBar/releases/download/v0.5.1/SHA256SUMS.txt) 和原始 ZIP 放在同一个文件夹，在该目录执行以下命令。

```sh
shasum -a 256 -c SHA256SUMS.txt
```

看到 `FoldBar-0.5.1-macOS-arm64.zip: OK` 表示文件与发布包一致。

</details>

## 使用

| 操作 | 效果 |
| --- | --- |
| 按住 ⌘ 拖动菜单栏图标 | 箭头左侧自动收起，右侧常驻。拖动期间暂停自动收放 |
| 指针移入菜单栏 | 默认立即展开，箭头变为 **›** |
| 指针移出菜单栏 | 默认 0.75 秒后收起，箭头变为 **‹** |
| 单击箭头或按 `⌥⌘,` | 手动切换。手动收起后，将指针移出再移入即可展开 |
| 右键单击箭头 | 分别设置展开和收起延迟，开关登录时自动启动、全局快捷键，或退出应用 |
| 退出 FoldBar | 立即显示原有图标，保留 macOS 中的排列 |

### 登录时自动启动

右键单击箭头，选择 **登录时自动启动**。勾选表示已注册为系统登录项，再次选择即可取消。更改不会打断当前运行。

FoldBar 使用 macOS 的 `SMAppService.mainApp`，无需额外助手或 LaunchAgent。每次打开右键菜单，FoldBar 都会读取系统中的最新状态。如果看到“需要批准 · 打开登录项设置…”，点击即可前往系统设置批准。注册或注销失败时会显示系统返回的错误。

## 工作方式和限制

- **图标保留原位。** FoldBar 用菜单栏背景遮住左侧图标。展开时直接撤掉遮挡，图标不会飞入或回弹。收起的图标仍占用布局空间，macOS 放入溢出区的项目仍可能需要从系统入口打开。
- **遮挡范围。** 从 0.5.1 起，无缺口屏幕宽度不足 1920 点时，FoldBar 从右侧算起为状态图标预留最多 960 点，并为左侧应用菜单保留至少 352 点。更宽的屏幕仍以中线为界，有摄像头缺口的屏幕以缺口右侧为界。遮挡只延伸到箭头左缘。图标特别多时，最左侧的图标仍可能露出。特别长的应用菜单也可能被部分遮住，移入菜单栏即可查看。
- **系统布局。** 系统自动隐藏菜单栏时，FoldBar 撤掉遮挡，避免盖住窗口内容。手动拖动图标跨过分界、右侧图标数量或宽度变化时，macOS 会重新安排位置。
- **隐私。** 无需辅助功能或屏幕录制权限。为避免在操作菜单时收起图标，FoldBar 检查窗口层级。应用不读取屏幕图像，不模拟拖动，也不联网。偏好保存在本机。
- **兼容性。** 原位遮挡使用非公开的 Core Animation 背景图层和滤镜。系统升级可能影响兼容性，检测到接口不可用时，FoldBar 会让图标保持可见。

## 从源代码构建

需要 Apple 芯片 Mac、Swift 6 和包含 macOS 27 SDK 的 Apple Command Line Tools，无第三方依赖。

```sh
make          # 构建 dist/FoldBar.app
make test     # 运行逻辑检查
make release  # 测试、构建、打包并生成 SHA256SUMS.txt
make install  # 复制到 /Applications/FoldBar.app，已有安装时不会覆盖
make run      # 启动安装版，未安装时先执行安装
make clean    # 清理 .build/ 和 dist/
```

编译产物由 [GitHub Releases](https://github.com/liumin1128/FoldBar/releases) 托管，Git 仓库保留源码、构建脚本和文档。

## 项目结构

```text
Sources/
  FoldBarApp.swift     应用入口、右键菜单与偏好切换
  LaunchAtLogin.swift  登录项开关与系统设置入口
  Divider.swift        菜单栏箭头与遮挡刷新
  BarCover.swift       原位遮挡面板与系统合成层
  Interactions.swift   悬停、拖动保护与定时器
  Folding.swift        边界计算、悬停状态与偏好保存
  ToggleShortcut.swift 全局快捷键
Tests/FoldingTests.swift  逻辑测试
Tools/DrawIcon.swift      生成多尺寸图标
Resources/Info.plist      macOS 应用清单
docs/images/              操作对照图、实拍截图与应用图标
Makefile                  构建、测试、安装与发布打包
CHANGELOG.md              版本记录
```

## 更新记录

见 [CHANGELOG.md](CHANGELOG.md)。

## 致谢

感谢 [Dimble](https://github.com/fif7y/dimble) 提供的设计灵感。FoldBar 独立实现，与 Dimble 项目没有隶属关系。
