# CF Watch DNS

面向 **408×502 方形大圆角 Android 手表** 的 Cloudflare DNS 客户端。它不是 WearOS 专用应用，而是为普通 Android 手表系统设计：大字体、大按钮、深色橙黄高对比界面，并考虑圆角屏幕边缘裁切。

## 功能

- Cloudflare API Token 粘贴登录与校验
- Token 仅写入本机 Android 安全存储，不硬编码、不上传第三方
- 域名（Zone）列表、搜索、刷新，长按复制域名
- DNS 记录列表、搜索、按类型筛选，长按复制记录域名
- 添加、修改、删除 DNS 记录
- 一键切换小黄云代理（Proxied / DNS only）
- 支持 A、AAAA、CNAME、TXT、MX、NS、SRV、CAA
- 支持 TTL、MX/SRV 优先级、SRV weight/port/target、CAA flags/tag/value、备注
- 使用系统/实体返回键与页面返回按钮，不拦截滑动手势
- Android 8.0（API 26）及以上

## 设计约束

- 主要按钮高度约 48–58dp，图标按钮约 40–46dp，窄逻辑宽度下自动紧凑化
- 页面四边预留安全边距，避开大圆角裁切
- 深色暖色背景，橙黄主题，保证小屏可读性
- 不使用重型状态管理或大型 UI 框架；Flutter 原生 Material 组件

## 界面预览

以下截图来自 408×502 Android 8.0 模拟器，使用内置 mock 预览数据：

| Token | 域名 | DNS 记录 | 编辑表单 |
| --- | --- | --- | --- |
| ![Token](docs/screenshots/token.png) | ![域名](docs/screenshots/zones.png) | ![DNS 记录](docs/screenshots/records.png) | ![编辑表单](docs/screenshots/form.png) |

## 本地构建

需要 Flutter 3.50.3+、Android SDK 36、JDK 17。

```bash
flutter pub get
flutter analyze
flutter test
flutter build apk --release \
  --target-platform=android-arm \
  --target-platform=android-arm64 \
  --obfuscate \
  --split-debug-info=build/symbols
```

正式 CI 只产出 ARM/ARM64 APK，因为目标手表几乎都是 ARM 设备；本地 x86_64 模拟器可直接用默认 debug 构建。

默认 debug 签名便于本地验证。正式签名通过环境变量注入：

```bash
export CF_WATCH_KEYSTORE=/absolute/path/upload.keystore
export CF_WATCH_STORE_PASSWORD='...'
export CF_WATCH_KEY_ALIAS='cf-watch-dns'
export CF_WATCH_KEY_PASSWORD='...'
flutter build apk --release
```

## GitHub Actions 发布

`.github/workflows/release.yml` 会执行：

1. 安装 Flutter/Android 构建环境
2. `flutter analyze`
3. `flutter test`
4. 构建 ARM universal Release APK 与按 ABI 拆分 APK
5. 上传 GitHub Actions artifacts
6. 在 tag（如 `v1.0.0`）或手动发布时创建 GitHub Release 并附上 APK

建议仓库配置这些 Secrets 以长期保持同一签名：

| Secret | 用途 |
| --- | --- |
| `CF_WATCH_KEYSTORE_BASE64` | base64 后的 upload keystore |
| `CF_WATCH_STORE_PASSWORD` | keystore 密码 |
| `CF_WATCH_KEY_ALIAS` | key alias |
| `CF_WATCH_KEY_PASSWORD` | key 密码 |

如果 Secrets 未配置，工作流会为该次运行临时生成签名 key，仍可产出可安装 Release APK；但后续 CI 再构建时签名会变化，覆盖安装前需要先卸载旧版。配置固定 Secrets 后即可正常覆盖升级。

## 无 Token 的界面预览

仓库包含一个独立的 mock 数据入口，便于在没有 Cloudflare Token 时检查手表界面和导航：

```bash
flutter run -t lib/main_preview.dart
# 或构建 debug APK
flutter build apk --debug -t lib/main_preview.dart
```

正式入口仍是 `lib/main.dart`，mock 预览不会影响 Release 包功能。

## Cloudflare Token 权限

建议创建最小权限 API Token：

- Zone → Zone → Read（用于列出域名）
- Zone → DNS → Read
- Zone → DNS → Edit（Cloudflare 权限摘要中常显示为 DNS Write）
- 可按需要限定到指定 Zone

不要把 Token 写入源码、Issue、PR 或 CI 日志。
