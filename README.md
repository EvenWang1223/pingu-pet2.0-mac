# Pingu Desktop for Mac

macOS 12 或更高版本 · Apple 芯片与 Intel 双架构 · 2.2.1

[下载 Pingu-Mac.zip](https://github.com/EvenWang1223/pingu-pet2.0-mac/raw/refs/heads/main/Pingu-Mac.zip) · [SHA-256](SHA256SUMS) · [Windows 版](https://github.com/EvenWang1223/pingu-pet2.0)

![学习、工作、健身与跟随的动画素材示意](Preview.gif)

## 安装和使用

1. 下载 Pingu-Mac.zip，双击解压，将 Pingu.app 拖进「应用程序」，然后打开。
2. 菜单栏里出现 🐧 即启动成功。Pingu 不占用程序坞，也不自动开机启动。右键点它、按住 Control 点它，或点菜单栏的 🐧 都可以打开菜单。
3. 本版本仅做了本地临时签名，没有 Apple Developer ID 签名和公证。如果系统拦截，请先核对来源和 SHA-256，参见 [Apple 的安全打开说明](https://support.apple.com/zh-cn/102445)。无需关闭系统安全保护。
4. 用 Quit Pingu 退出。若需卸载，退出后将应用移到废纸篓即可。

| 操作 | 效果 |
| --- | --- |
| 按住拖动 | 移动位置。找不到 Pingu 时，在目标屏幕的菜单栏选 Bring Pingu here |
| 单击、双击、三击 | 眯眼挥手、伸嘴、挥手加伸嘴，连击间隔约 320 毫秒以内 |
| Study / Work / Fitness | 写字 25 分钟、敲键盘 50 分钟、举重 5 分钟 |
| Follow | 侧身跟随鼠标 5 分钟，到点休息 |
| Stop 或点计时条 | 结束当前模式 |
| Sleep → Doze / Go to bed | 立即打瞌睡或重播上床动作。点醒后原有倒计时继续 |
| Alarm → Test sound | 试听两声 NOOT。建议先使用日常音量 |
| Alarm → Set time… / Off | 设定一次性本地时间闹钟或取消。到点后点击 Pingu、按 Esc 或从菜单栏选 Stop alarm |

![眯眼挥手、打盹、上床与闹钟跑动素材示意](Moments.gif)

从启动或上次操作 Pingu 开始，满 1 小时打盹，满 2 小时跳上床睡觉。打字与移动鼠标不重置计时。好奇动作依据系统上一次按键到现在的时间和按键修饰状态估计，部分非文字键也可能触发。不会读取键入的文字、录屏或上传数据。无需联网。

闹钟在下一次到达所选时分时触发。应用必须保持运行，不会唤醒休眠的 Mac。退出后不保留计时和闹钟。全屏或受保护的系统窗口可能挡住桌宠。动图取自原版动作演示，Mac 版使用原生菜单、时间选择器和倒计时显示。

## 从源码构建

在装有 Xcode 命令行工具的 Mac 上，从仓库根目录运行 `bash build.sh`。脚本解包 Frames.zip 中的 120 个 PNG，检查音频两段峰值、动作和计时逻辑，分别编译 arm64 和 x86_64，用 lipo 合并并临时签名，输出 build/Pingu-Mac.zip。GitHub Actions 同样运行该脚本。

非官方同人项目。角色及相关素材权利归原权利人所有。
