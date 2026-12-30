# Pingu Desktop for Mac

macOS 12 或更高版本 · Apple 芯片与 Intel 双架构 · 2.2.1

**Mac 2.2.1 暂停分发，请勿安装或强行打开旧 ZIP。** 在 macOS 26 Apple 芯片环境中对仓库实际下载包运行 [分发检查](https://github.com/EvenWang1223/pingu-pet2.0-mac/actions/runs/52767266367/job/163322723051)，Gatekeeper 拒绝了临时签名的应用。公证票据缺失，另有 XProtect 内部错误，原因未确认。这个结果不能据以判定存在恶意软件，也不构成安全许可。应用源码的 [启动测试](https://github.com/EvenWang1223/pingu-pet2.0-mac/actions/runs/52767266367/job/163322722744) 单独通过了。

看到「Apple 无法验证」时点「完成」退出，保持系统保护开启。等待正式签名、公证和分发检查通过的版本。详见 [Apple 安全说明](https://support.apple.com/zh-cn/102445)。

[Windows 版](https://github.com/EvenWang1223/pingu-pet2.0)

![动作演示](Preview.gif)

## 功能说明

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

## 维护者发布流程

`bash verify-download.sh` 对仓库中的实际 ZIP 校验、解压、验证签名并运行 Gatekeeper 评估，与源码构建和启动测试分开。未公证测试包会报告警告。构建成功不代表已通过分发检查。

正式发布需要在维护者的 Mac 钥匙串中配置 Developer ID Application 身份及其私钥，并按照 [Apple 公证流程](https://developer.apple.com/documentation/security/customizing-the-notarization-workflow) 配置 notarytool 描述文件。不要提交凭证。将环境变量 DEVELOPER_ID 设为完整签名身份，NOTARY_PROFILE 设为描述文件名，然后执行 `bash release.sh`。脚本从源文件重新编译，签名后向 Apple 提交公证，附加票据，解压并核验最终 ZIP。只有检查通过才会在 build/release 下输出可供发布的 ZIP 和校验值。仓库根目录的下载文件不会自动替换。
