# 拍照搜题助手 - 手机端 (Flutter 版)

本项目是基于 Flutter 框架开发的完全离线运行的手机端拍照搜题 APP。它使用了 Google ML Kit 实现了纯本地的 OCR 文字识别，不需要连接外网，保护隐私。

## 特性
- 完全离线的本地 OCR 文字识别 (使用 `google_mlkit_text_recognition`)
- 支持读取 `.xlsx` 格式的本地题库文件
- 模糊匹配算法容错处理，对抗 OCR 错误
- 自动提取选项文本，解决试卷选项乱序问题

## 环境要求
要在你的电脑上编译这个 APP 安装到手机（Android / iOS），你需要安装以下环境：

1. [Flutter SDK](https://docs.flutter.dev/get-started/install)
2. Android Studio (用于编译安卓 APK)
3. Xcode (用于编译苹果 iOS APP，仅限 Mac 电脑)

## 运行与打包步骤

### 1. 获取依赖
在命令行进入 `app_mobile` 文件夹：
```bash
cd app_mobile
flutter pub get
```

### 2. 连接手机进行调试
使用数据线连接你的手机（确保开启了开发者模式和USB调试）：
```bash
flutter run
```

### 3. 打包生成 APK 安装包 (Android)
如果你想生成一个可以直接发送到安卓手机上安装的 `.apk` 文件：
```bash
flutter build apk --release
```
打包成功后，你可以在 `build/app/outputs/flutter-apk/app-release.apk` 找到你的安装包。

## 注意事项
由于本 APP 使用了 `google_mlkit_text_recognition` 离线文字识别，首次在手机上使用中文识别时，Google ML Kit 可能会在后台下载中文字库（约几MB），之后就可以完全断网离线使用了。
