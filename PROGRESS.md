# 开发续点 · 2026-11-30

## 本轮实测

在 Linux x86_64、Swift 6.0.3、OpenSSL 后端上，通过 Tests/run.sh。公开 3.0.3 示例岛包含 1 个居民、120 个已解锁收纳格、58 个空格。将 3 件樱桃色木吉他（383，body 1）加入收纳后，重新导入剩余 55 格。测试逐字节比较源目录与备份、无修改导出、修改后除 personal.dat 外的全部文件；解密后的 personal.dat 只允许指定空格与对应哈希发生变化。容量不足测试验证整批回滚；密文翻转一位后再次导入被拒绝。

原始 main.dat SHA-256 为 3f7a6f55dfe3495fb5ed1867f86e3234c402fb2226c6f3b0977bc7910988d355。原始 personal.dat 为 bd23afc2a5296a9587d9b9f75c3fb962d4ad8b309874c6f466a2c80830a4cdea。

## 恢复后优先事项

1. 在 GitHub 仓库触发 .github/workflows/ipad.yml。本次从空工作区开始，本机无 Xcode，GitHub CLI 凭据无效。当前已通过 Swift 核心编译和 SwiftUI 源文件语法解析；Apple SDK 类型检查、macOS CommonCrypto 回归、IPA 生成及签名安装待验证。
2. 在 13 英寸 M4 iPad 横屏实际走一遍 Files 文件夹导入、三栏选材、批量修改、备份恢复和导出。当前 UI 对文件夹提供读写交互；ZIP 先在「文件」解压。
3. 使用来自 melonX 的 3.0.3 副本运行 Tests/run.sh，再在 melonX 中载入导出副本，核实收纳数量、颜色与再次保存。公开样本的来源未注明 melonX。目录覆盖范围取决于当前家具表；3.0 新增家具尚未系统核全。

## SideStore 安装包（同日后续）

已从上述源码生成 IslandKit-0.1.0-SideStore.ipa，位于 /workspace/shared/downloads。SHA-256 为 20931c0143038d3a80db6ee94acdc23a9d49c91a0f7a8babdd8c3168c995ad37。使用 Swift 6.2、iPhoneOS 26.0 SDK、LLVM Mach-O 链接器和 compiler-rt 的 os_version_check.c 在 Linux 交叉编译，Swift 采用 -Onone。包含 arm64 真机可执行文件及原生 SwiftUI 界面。rcodesign 添加 ad hoc 签名供 SideStore 重签。已逐页核验 150 个代码页、Info.plist、6,598 个资源及 ZIP CRC。没有开发者 CMS 证书；SideStore 实际签名、安装、启动和 melonX 游戏内回读待设备验证。
