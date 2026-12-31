# SnapLite

轻量的 macOS 菜单栏截图工具：区域 / 窗口 / 全屏 / 延时截图，外加**长截图**（手动滚动、自动拼接）。
原生 Swift + AppKit，文字识别使用系统自带的 Vision。

- 系统要求：macOS 14 及以上，支持 Apple 芯片和 Intel 处理器。编译只需 Command Line Tools（不需要 Xcode）。
- 默认快捷键：F1 区域、⌃⇧W 窗口、⌃⇧F 全屏、⌃⇧L 长截图（可在设置里改）。

## 构建与安装

```bash
Scripts/build-app.sh            # 生成 build/SnapLite.app
Scripts/build-app.sh --install  # 同时复制到 /Applications
```

第一次运行会请求「屏幕录制」权限；勾选后需要**重新打开应用**。

### 代码签名

默认构建和发布使用固定的自签名证书 `Honva Developer ID`。正式发布按证书指纹和应用标识验签。开发时可用 `SIGN_IDENTITY=-` 显式指定临时签名。切换证书后，首次打开可能需要重新授权。

其他开发者可运行 `Scripts/make-signing-cert.sh` 创建本地开发证书，再执行 `SIGN_IDENTITY="SnapLite Dev" Scripts/build-app.sh`。

## 使用

| 操作 | 说明 |
|---|---|
| 区域截图 | 拖拽选区或点击窗口确定范围后，**双击选区 / 回车 / 点 ✓** 才截图。工具条提供矩形框（R）、箭头（A）、画笔（P）、打码（M）、文字（T），8 种颜色，⌘Z 撤销。选中矩形后，用滚轮向上加粗、向下调细，拖绘时也能调整。按住选区内部拖动可移动，拖动边缘或角可调整大小；在选区外拖拽可重选，Esc 取消。工具条上还有「钉在桌面」和「从此选区滚动截图」。|
| 编辑标注 | 按 V，点击线条或标注即可移动、改色或按 Delete 删除。拖动控制点调整图形，双击文字修改内容。⌘Z 撤销，⇧⌘Z 重做。矩形、箭头和画笔共用滚轮线宽。|
| 自动编号 | 按 N，在选区内依次点击放置编号，工具栏可调颜色和大小。|
| 文字识别 | 框选后按 O，在本机识别含标注的选区，校对后点击「复制全部」。此操作不自动保存截图。|
| 钉图 | 把选区（含标注）作为浮动窗口钉在屏幕上：拖动移动、滚轮缩放、⌘0 恢复大小、⌘C 复制、⌘S 保存、Esc 关闭，右键有菜单。菜单栏可一键关闭全部钉图。|
| 窗口截图 | 悬停高亮，点击截取。透明背景、保留圆角。|
| 全屏截图 | 多显示器各出一张。|
| 延时截图 | 菜单栏 → 延时区域截图，倒计时后冻结画面再选区，适合截菜单和悬浮态。|
| 长截图 | 先框选可滚动区域，然后在选区内自己向下滚动，每次停下都会自动截帧拼接，点「完成」结束。|

输出：默认保存到系统临时目录（默认保留 7 天后自动删除，可改天数或改成自定义文件夹）并复制到剪贴板，格式、提示音、预览气泡都可在设置里改。菜单栏「打开保存目录」可直接进入当前目录。

## 长截图原理

1. 监听滚轮事件，停止滚动后等画面稳定再截一帧。
2. 把每行压缩成 64 个灰度桶，用截尾均值在相邻两帧之间搜索垂直偏移。
3. 在两帧同一位置相同、但按偏移平移后不同、且本身有内容的行，判定为吸顶 / 吸底固定元素，只保留一次。

算法在 `Sources/Stitching` 中是纯函数，离线校验：

```bash
swift run -c release stitch-check
```

## 目录

```
Sources/Stitching     拼接算法（纯 CoreGraphics，无 AppKit）
Sources/StitchCheck   拼接算法离线校验程序
Sources/SnapLite/App        入口、菜单栏、全局快捷键、偏好、权限、流程编排
Sources/SnapLite/Capture    ScreenCaptureKit 封装、窗口枚举、坐标换算
Sources/SnapLite/Overlay    全屏覆盖层与选区交互
Sources/SnapLite/Scrolling  长截图会话、滚动驱动、悬浮面板
Sources/SnapLite/Output     导出、剪贴板、提示音、预览气泡
Sources/SnapLite/Settings   SwiftUI 设置窗口、快捷键录制器
Scripts/                    打包、图标生成、自签名证书
```

## 在线更新

从 0.1.2 起，使用本项目打包脚本构建的应用支持 Sparkle 更新。在菜单栏相机图标中选择「检查更新…」或切换「自动检查更新」。默认每天检查一次，安装前会提示确认。首次接入需手动安装。

发布前递增版本号和构建号。构建脚本下载并校验 Sparkle，发布脚本使用本机钥匙串的 `Honva-y.SnapLite` 私钥签署 ZIP 和更新清单。发布需要 GitHub CLI 对更新仓库的写入权限。**加上 `--publish` 会公开安装包和更新说明**，请先确认可以公开分发。

```bash
bash Updates/release.sh "更新说明"             # 仅本地构建、签名和验证
bash Updates/release.sh "更新说明" --publish   # 发布到 Honva-y/app-updates
```

客户端读取 `SnapLite/appcast.xml`，首次发布清单前线上检查不可用。
