# Swift Demo

用于验证 macOS 原生应用行为的 Swift 演示项目，每个 Demo 放在独立目录中。

## Demo 列表

| Demo | 简要说明 |
| --- | --- |
| [cua-app-data-demo](cua-app-data-demo/README.md) | 验证 macOS 跨 App 数据访问授权流程，并为 CUA 操作系统权限弹窗提供测试样本。包含下方两个应用。 |

### CUAPermissionDemo

点击请求按钮后，尝试打开 TextEdit 数据容器的目录句柄，并显示实际访问结果。
用于观察 macOS「允许访问其他 App 的数据」提示，弹窗是否出现取决于系统版本和已有授权状态。

### CUADataOwner

在自身沙箱容器中创建演示文件，供研究应用容器与访问权限使用。
保留了项目初始的样本准备方案。

## 构建与运行

当前 Demo 面向 Apple Silicon Mac，需要 macOS 14 或更高版本及可通过 `xcrun` 调用的 Swift 编译器。

```sh
cd cua-app-data-demo
bash build.sh
open dist/CUAPermissionDemo.app
```

构建脚本生成两个 `.app` 并进行本地 ad-hoc 签名。操作细节与验证记录见各 Demo 的 README。

## 开源协议

本项目采用 [MIT License](LICENSE)。
