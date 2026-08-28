<div>

[**English**](README.md)

</div>

## FlClash VLESS/Reality

[![License](https://img.shields.io/github/license/enhn69512-lgtm/FlClash-VLESS-Reality?style=flat-square)](LICENSE)
[![Upstream](https://img.shields.io/badge/upstream-FlClash-2ea44f?style=flat-square)](https://github.com/chen08209/FlClash)

[![Channel](https://img.shields.io/badge/Telegram-Channel-blue?style=flat-square&logo=telegram)](https://t.me/FlClash)

基于ClashMeta的多平台代理客户端，简单易用，开源无广告。

这是 FlClash 的非官方分支，增加了 VLESS/Reality 链接导入和 Android TUN 启动稳定性修复，与上游项目没有隶属或背书关系。

on Desktop:
<p style="text-align: center;">
    <img alt="desktop" src="snapshots/desktop.gif">
</p>

on Mobile:
<p style="text-align: center;">
    <img alt="mobile" src="snapshots/mobile.gif">
</p>

## Features

✈️ 多平台: Android, Windows, macOS and Linux

💻 自适应多个屏幕尺寸,多种颜色主题可供选择

💡 基本 Material You 设计, 类[Surfboard](https://github.com/getsurfboard/surfboard)用户界面

☁️ 支持通过WebDAV同步数据

✨ 支持一键导入订阅, 深色模式

本分支额外支持 `vless://` / `flclashvless://` VLESS Reality 链接导入，并包含 Android TUN 启动稳定性修复。详细变更见 [RELEASE_NOTES.md](RELEASE_NOTES.md)。

## Use

### Linux

⚠️ 使用前请确保安装以下依赖

   ```bash
    sudo apt-get install libayatana-appindicator3-dev
    sudo apt-get install libkeybinder-3.0-dev
   ```

### Android

支持下列操作

   ```bash
    com.follow.clash.action.START
    
    com.follow.clash.action.STOP
    
    com.follow.clash.action.TOGGLE
   ```

## Download

本分支的 Android Release APK 位于 [GitHub Releases](https://github.com/enhn69512-lgtm/FlClash-VLESS-Reality/releases)。
上游项目的 F-Droid 和 Homebrew 链接不会作为本分支的下载渠道展示。

## Build

1. 本仓库已包含 `core/Clash.Meta` 源码，不需要额外下载 submodule。

2. 安装 `Flutter` 以及 `Golang` 环境

3. 构建应用

    - android

        1. 安装  `Android SDK` ,  `Android NDK`

        2. 设置 `ANDROID_NDK` 环境变量

        3. 运行构建脚本

           ```bash
           dart setup.dart android --env stable
           ```

    - windows

        1. 你需要一个windows客户端

        2. 安装 `GCC`，`Inno Setup`

        3. 运行构建脚本

           ```bash
           dart setup.dart windows
           ```

    - linux

        1. 你需要一个linux客户端

        2. 依赖会由 setup 脚本自动安装，也可以手动安装：
           ```bash
           sudo apt-get install -y libayatana-appindicator3-dev libkeybinder-3.0-dev
           ```

        3. 运行构建脚本

           ```bash
           dart setup.dart linux
           ```

    - macOS

        1. 你需要一个macOS客户端

        2. 运行构建脚本

           ```bash
           dart setup.dart macos
           ```

## 归属与许可证

发布前请阅读 [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md) 以及仓库中保留的上游许可证文件。
