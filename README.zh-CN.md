# SnowDock

[English](README.md) · **简体中文**

**给 macOS Dock 顶沿的一层薄雪。** 透明置顶、点击穿透，不挡 Dock 操作；雪面上还有一只捡萝卜的小兔子。

A thin layer of snow on your macOS Dock — with a little rabbit collecting carrots.

![SnowDock](screenshots/snow-dock.png)

<p align="center">
  <img src="screenshots/rabbit.png" width="720" alt="小兔子和萝卜">
</p>

## 功能

- **薄雪 / 冰锥 / 飘雪**：静态雪层用 Core Graphics 绘制，飘雪由 Core Animation 在 GPU 上跑，常驻 CPU 约 0–0.4%。
- **小兔子捡萝卜**：雪面随机冒出圆萝卜，小兔子一下一下蹦过去捡走，过一会儿另一个位置再冒一根；可在设置里关掉。
- **不挡 Dock**：覆盖窗口在 Dock 上方，鼠标事件全部穿透。
- **不盖住软件**：
  - 桌面无遮挡 → 完整雪帽 + 飘雪
  - 普通窗口盖住 Dock 上方 → 只在 Dock 内侧保留一条薄雪和冰锥，飘雪暂停
  - 全屏 App / Dock 隐藏 → 整层雪自动隐藏
- **Dock 增删图标不闪**：覆盖窗口固定全屏宽，雪纹按 Dock 宽度伸缩；打开/退出 App 时雪带不会重建或“重置”。
- **辅助功能贴合**：授权后按真实 Dock 图标几何对齐；未授权时按图标数量估算，并可用设置里的手动校准微调。

## 系统要求

- macOS 14 Sonoma 及以上
- Universal 2：Apple Silicon / Intel
- 在 macOS 26.6 / Apple Silicon 上开发测试

## 安装

到 [Releases](https://github.com/ShaoZhemin/SnowDock/releases/tag/v0.2.1-beta) 下载 **`SnowDock-0.2.1-beta.dmg`**：

1. 双击打开 DMG，把 `SnowDock.app` 拖进「应用程序」文件夹。
2. 第一次打开时在「应用程序」里**右键 → 打开**。
   SnowDock 是免费、未公证的 App，Gatekeeper 会拦截一次。
3. 如果提示「已损坏」或「无法验证开发者」，在终端运行：

   ```bash
   xattr -dr com.apple.quarantine /Applications/SnowDock.app
   ```

   然后再右键 → 打开。
4. 打开后授予**辅助功能**权限：
   - 设置面板里点「去授权…」，或
   - 系统设置 → 隐私与安全性 → 辅助功能 → 勾选 SnowDock
5. 回到菜单栏雪花图标 →「重新检测 Dock」。

> SnowDock 是菜单栏 App（`LSUIElement`），不会在 Dock 里显示图标。  
> 如果雪花图标被刘海/菜单栏收纳隐藏，**重新双击 `SnowDock.app`** 会直接打开设置面板。

## 使用

菜单栏雪花图标：

- 显示积雪
- 设置…
- 重新检测 Dock
- 辅助功能权限…
- 退出 SnowDock

设置面板可调：

| 项目 | 说明 |
| --- | --- |
| 积雪厚度 | 默认 0.78（薄雪），可调到 0.35 更薄 |
| 飘雪密度 | 0–100% |
| 风力 | 左右漂移 |
| 显示冰锥 / 显示飘雪 / 小兔子 | 开关 |
| 手动校准 | 未授权辅助功能时对齐用：水平偏移、雪带宽度 |

## 小兔子

完整雪面出现时，小兔子会待在雪上：

1. 雪面随机位置冒出一根圆润的萝卜；
2. 小兔子**一下一下地蹦过去**，每跳 26–36pt 落地停一下，再跳下一段；
3. 到萝卜旁边把萝卜捡走；
4. 过 2.4–4.4 秒，另一个位置再冒出一根，循环。

窗口遮挡 / 全屏时它和雪一起隐藏。设置里可以单独关闭。

## 从源码构建

只需要 Xcode Command Line Tools，不需要 Xcode 工程：

```bash
xcode-select --install

git clone https://github.com/ShaoZhemin/SnowDock.git
cd SnowDock

./build.sh      # 生成 build/SnowDock.app（arm64 + x86_64）
open build/SnowDock.app

./package.sh    # 生成 release/SnowDock-0.2.1-beta.dmg 和 .zip
```

`build.sh` 分别编译 arm64 和 x86_64，再用 `lipo` 合成 Universal 2，最后 ad-hoc 签名。  
部署目标 macOS 14.0。

## 项目结构

```
SnowDock/
├── Sources/
│   ├── main.swift                  入口 / 预览渲染参数
│   ├── AppDelegate.swift           菜单栏、状态、偏好
│   ├── DockMonitor.swift           Dock 几何（辅助功能 + 估算）、遮挡/全屏检测
│   ├── DockLayout.swift            几何模型
│   ├── OverlayController.swift     置顶透明窗口
│   ├── SnowRenderer.swift          积雪 / 冰锥 / 预览的 Core Graphics 绘制
│   ├── SnowView.swift              视图、Emitter、兔子场景调度
│   ├── SnowRabbit.swift            小兔子 + 萝卜绘制和跳跃状态机
│   ├── SnowConfig.swift            配置与持久化
│   ├── SettingsWindowController.swift 设置面板
│   └── PreviewRenderer.swift       离线预览渲染
├── Resources/
│   ├── AppIcon.icns
│   └── AppIcon-1024.png
├── screenshots/
├── docs/design/                    早期概念渲染
├── Info.plist
├── build.sh
├── package.sh
├── 安装说明.txt
├── LICENSE
└── README.md
```

## 实现简要

- 覆盖窗口是 `NSWindow`（`.borderless`、透明、`ignoresMouseEvents`、`.canJoinAllSpaces`），级别 21，位于 Dock 之上。
- Dock 几何优先用辅助功能 API 读取；失败时按屏幕 `visibleFrame`、图标数量估算。
- 遮挡检测通过 `CGWindowListCopyWindowInfo`；有窗口进入 Dock 上方区域就切到“紧凑薄雪”，全屏/Dock 层不可见时整层隐藏。
- 雪层缓存成 2× 位图，Dock 宽度变化只重绘形状；雪纹用固定种子和归一化坐标，避免宽度变化时重新随机。
- 飘雪的 `CAEmitterLayer` 在窗口重新出现或离开紧凑模式时重建，避免 CA 补帧造成“突然暴雪”。
- 小兔子和萝卜用 Core Graphics 画成 2× NSImage，放在独立的 CALayer 上；跳跃是逐段 `CAKeyframeAnimation`，每段落地后停 0.07–0.14 秒再跳下一段。

## 已知限制（β）

- **只支持底部 Dock**。Dock 在左侧/右侧时会提示不支持。
- **Dock 放大**（magnification）时，放大的图标可能越过积雪层。
- **窗口遮挡**时会退化成 Dock 内侧的一条薄雪；这是有意行为，避免雪画到窗口上。
- **多显示器 / 侧边 Dock** 未做完整适配。
- 未使用 Developer ID 签名、未公证；首次打开需要右键 → 打开。
- 重新编译后 ad-hoc 签名会变，辅助功能授权可能需要重新勾选。

## 更新日志

- **0.2.1** — 兔子改为一体剪影并缩小；萝卜改圆润、与兔子同大；跳跃改为连续小跳。
- **0.2.0** — 新增雪面小兔子捡萝卜；设置增加「小兔子」开关。
- **0.1.4** — 飘雪带整体下移（180 → 120pt）；修复飘雪密度滑块。
- **0.1.3** — 修复从全屏/遮挡恢复时的“暴雪”补帧。
- **0.1.2** — Dock 增删图标不再重置雪层；窗口/全屏遮挡时不覆盖软件。
- **0.1.1** — 雪层调薄。
- **0.1.0** — 初版。

## 设计稿

`docs/design/` 里保留了最早的概念渲染（`snowdock-concept.html` 及 PNG），供参考。

## License

[MIT](LICENSE) © 2026 Shao Zhemin
