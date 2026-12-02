# 鑫钰desk 上游同步与云端构建

鑫钰desk 基于 CrossDesk v1.7.7 修改，首次定制于 2026-12-02。原项目版权归 JUNKUN DI 与 CrossDesk 贡献者所有。项目采用 GPL-3.0-only，MiniRTC 采用 LGPL-3.0-only。仓库包含原始许可证、第三方声明、构建脚本和固定的 MiniRTC 子模块。

## 同步上游

在公开仓库中以 `xinyu-main` 为定制分支。首次克隆时可添加上游，已有上游则可跳过 `git remote add`。

```sh
git clone --recurse-submodules https://github.com/SakuraMoko/xinyu-desk.git
cd xinyu-desk
git remote add upstream https://github.com/kunkundi/crossdesk.git
git switch xinyu-main
git fetch upstream --tags
git tag --list 'v*' --sort=-version:refname
git merge <已核对的上游版本标签>
git submodule update --init --recursive
git diff --check
git push origin xinyu-main
```

处理合并冲突时复核三端图标、应用名、移动端 ID、首次信令预设、关于页、更新策略及工作流。保留仓库和 MiniRTC 的许可及版权声明。更新关于页及开源声明中的上游版本和修改日期。

## 构建与下载

在 GitHub Actions 打开 **Build Windows (optional Android and iOS)**，在 **Run workflow** 中勾选 **Also build Android and iOS in this run**。三端也可分别运行。

```sh
gh workflow run build.yml -R SakuraMoko/xinyu-desk --ref xinyu-main -f build_mobile=true
# 单独构建时运行对应一条
gh workflow run build.yml -R SakuraMoko/xinyu-desk --ref xinyu-main
gh workflow run build-android.yml -R SakuraMoko/xinyu-desk --ref xinyu-main
gh workflow run build-ios.yml -R SakuraMoko/xinyu-desk --ref xinyu-main
```

从运行详情的 **Artifacts** 下载 Windows x64 未签名安装包与便携 ZIP、Android arm64 调试签名 APK 与未签名 Release APK，或 iOS arm64 未签名应用 ZIP。iOS 真机安装需要自己的 Apple 团队、证书和描述文件；Android Release 需自行签名。分发二进制时随包提供许可证、对应提交与子模块源码获取途径及构建说明。原生库的重链接可从对应源码使用同一构建脚本重新构建，重新打包后使用自己的签名安装。

## 配置、更新与换图

新配置使用 `desk.dianchuang.club:443`。在设置里输入其他服务器，或关闭自托管以切回公共信令。Windows 安装版使用 `XinyuDesk.exe`、`XinyuDeskService` 和独立的 `XinyuDesk` 安装与数据目录。旧版共用的 CrossDesk 数据不会导入，首次连接时需要在当前服务器重新领取设备 ID。便携版在各自解压目录下维护 `data` 和 `logs`，与其他版本使用不同解压目录。Android 与 iOS 使用独立应用标识 `club.dianchuang.xinyudesk`。

应用内关闭自动更新。手动入口指向 [鑫钰desk Releases](https://github.com/SakuraMoko/xinyu-desk/releases)。配置自有版本源时，先在该仓库发布并签名产物，再接入自有版本清单、Windows 验签公钥及移动端签名或商店记录。合并上游时复核 Windows `version_checker.cpp` 和安装器、Android `RemoteVersionCheck.java`、iOS `RemoteSessionModel.swift` 和 `Info.plist` 中的更新接线。

运行 `python scripts/generate_xinyu_icons.py` 可重绘并重新导出图标。换用其他合规素材时传入 `--input <1024×1024-PNG>`，传入 `--preview <预览路径>` 可同时保存预览。此脚本需要 Pillow。
