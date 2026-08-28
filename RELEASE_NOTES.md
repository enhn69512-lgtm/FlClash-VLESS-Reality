# FlClash VLESS/Reality Fork

这是基于 FlClash 和 Clash.Meta 的 Android 构建分支，补充了 VLESS/Reality 节点导入和 Android TUN 启动稳定性修复。

## 本分支变更

- 支持通过 `vless://` 和 `flclashvless://` 链接导入节点，也支持从二维码、系统链接和应用内 URL 导入。
- 解析 UUID、服务器、端口、节点名称、Reality 公钥和 short-id、SNI、客户端指纹、XTLS Vision 流控等常用参数，并转换为 Mihomo 配置。
- 对复制文本中的转义斜杠和 URL 编码进行兼容处理。
- Reality 客户端版本使用兼容默认值，并允许通过 `client-ver` 参数覆盖。
- Android 启动 TUN 前后增加结果检查、文件描述符保护结果检查和失败清理，避免 TUN 启动失败后仍留下监听器或造成系统网络不可用。
- 调整 Android VPN 服务与核心启动顺序，并补齐路由地址传递。
- 修复 Windows NDK clang 命令脚本调用问题。
- 在关于页面的其他贡献者列表中加入 Enhng（头像由 Enhng 提供并授权本项目使用）。

## 已知行为

通过单个 VLESS 链接导入的配置会生成 `MATCH,VLESS` 兜底规则。配置只有一个节点时，Rule 模式和 Global 模式因此会表现出相同的出口；这属于导入配置的规则内容，不是模式映射错误。需要按域名或 GEOIP 分流时，请在规则管理中补充或修改规则。

## 构建

正式环境构建请显式指定 `stable`，这样不会显示预发布环境水印：

```bash
dart setup.dart android --env stable
```

Android Release 构建需要 Android SDK、Android NDK、Flutter 和 Go。签名密钥、`android/local.properties` 和 Firebase 配置应使用发布者自己的本地或 CI 密钥，不要提交到公开仓库。

## 验证范围

已完成 VLESS 解析测试、Action 测试、Go 核心测试、Android 原生编译和 Release APK 静态检查。实际节点可用性仍取决于服务器状态、手机系统和运营商网络，发布前应在目标 Android 设备上实测。

## 安全与合规

请不要在仓库、Issue、日志或截图中公开真实 VLESS 链接、UUID、私钥、签名密钥或密码。请遵守所在地区的法律法规以及上游项目和依赖的许可证要求。
