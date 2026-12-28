# CUA App Data Permission Demo

## 启动与验证

打开 `dist/CUAPermissionDemo.app`，点击 `Request demo app data access`。

应用通过 `open` 打开当前用户的 `~/Library/Containers/com.apple.TextEdit/Data`
目录句柄，随后立即关闭。文件操作在后台执行，窗口保持响应。

当前电脑的实际验证已触发 `kTCCServiceSystemPolicyAppData` 系统授权请求。
系统日志在 2026 年 12 月 25 日 11:17:14 记录了 `AUTHREQ_PROMPTING`。
应用等待系统确认期间，按钮禁用，状态为 `Request in progress`。
处理弹窗后，窗口会显示真实的打开结果。

当前聊天的 CUA 工具访问 `com.apple.UserNotificationCenter` 时返回安全限制。
本次已完成触发验证，授权按钮的实际点击仍由使用者验证。

## 构建

```sh
bash build.sh
```

源码为 `main.swift`。构建使用当前 Xcode 的 Swift 编译器，并对 `.app` 做本地
ad-hoc 签名。界面文案提供英文和简体中文资源。

构建目录还保留初始方案的 `CUADataOwner.app`。该方案在当前电脑直接取得样本访问，
最终权限触发验证使用 `CUAPermissionDemo.app` 的 TextEdit 容器探测。
