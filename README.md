<div>

[**简体中文**](README_zh_CN.md)

</div>

## FlClash VLESS/Reality

[![License](https://img.shields.io/github/license/enhn69512-lgtm/FlClash-VLESS-Reality?style=flat-square)](LICENSE)
[![Upstream](https://img.shields.io/badge/upstream-FlClash-2ea44f?style=flat-square)](https://github.com/chen08209/FlClash)

[![Channel](https://img.shields.io/badge/Telegram-Channel-blue?style=flat-square&logo=telegram)](https://t.me/FlClash)

A multi-platform proxy client based on ClashMeta, simple and easy to use, open-source and ad-free.

This is an unofficial fork of [FlClash](https://github.com/chen08209/FlClash). It adds VLESS/Reality URL import and
Android TUN startup stability changes. It is not affiliated with or endorsed by the upstream project.

on Desktop:
<p style="text-align: center;">
    <img alt="desktop" src="snapshots/desktop.gif">
</p>

on Mobile:
<p style="text-align: center;">
    <img alt="mobile" src="snapshots/mobile.gif">
</p>

## Features

✈️ Multi-platform: Android, Windows, macOS and Linux

💻 Adaptive multiple screen sizes, Multiple color themes available

💡 Based on Material You Design, [Surfboard](https://github.com/getsurfboard/surfboard)-like UI

☁️ Supports data sync via WebDAV

✨ Support subscription link, Dark mode

This fork additionally supports importing `vless://` / `flclashvless://` VLESS Reality links and includes Android TUN startup stability fixes. See [RELEASE_NOTES.md](RELEASE_NOTES.md) for details.

## Use

### Linux

⚠️ Make sure to install the following dependencies before using them

   ```bash
    sudo apt-get install libayatana-appindicator3-dev
    sudo apt-get install libkeybinder-3.0-dev
   ```

### Android

Support the following actions

   ```bash
    com.follow.clash.action.START
    
    com.follow.clash.action.STOP
    
    com.follow.clash.action.TOGGLE
   ```

## Download

Download this fork's Android Release APK from [GitHub Releases](https://github.com/enhn69512-lgtm/FlClash-VLESS-Reality/releases).
The F-Droid and Homebrew links from the upstream project are intentionally not presented as download channels here.

## Build

1. The `core/Clash.Meta` source is included in this repository; no submodule download is required.

2. Install `Flutter` and `Golang` environment

3. Build Application

    - android

        1. Install `Android SDK`, `Android NDK`

        2. Set `ANDROID_NDK` environment variable

        3. Run build script

           ```bash
           dart setup.dart android --env stable
           ```

    - windows

        1. Requires a Windows client

        2. Install `GCC`, `Inno Setup`

        3. Run build script

           ```bash
           dart setup.dart windows
           ```

    - linux

        1. Requires a Linux client

        2. Dependencies are auto-installed by setup script, or manually:
           ```bash
           sudo apt-get install -y libayatana-appindicator3-dev libkeybinder-3.0-dev
           ```

        3. Run build script

           ```bash
           dart setup.dart linux
           ```

    - macOS

        1. Requires a macOS client

        2. Run build script

           ```bash
           dart setup.dart macos
           ```

## Attribution

Please see [THIRD_PARTY_NOTICES.md](THIRD_PARTY_NOTICES.md) and the retained upstream license files before
redistributing this fork.
