# 岛屿收纳 · IslandKit

iPadOS 26+ 原生 SwiftUI 三栏编辑器。横屏分别显示岛屿与居民、可搜索的家具目录、款式预览与添加操作。使用苹果 Liquid Glass 按钮样式。所有图片、中文名称与数据处理代码随应用打包。

## 使用

1. 退出游戏，在「文件」中解压 melonX 导出的存档（如果是 ZIP）。选择直接包含 main.dat、mainHeader.dat 和 Villager 子目录的文件夹。
2. 导入会完整复制目录至应用的 Application Support/Backups，再解密并校验 main、各玩家的 personal、postbox、profile、photo_studio_island 以及存在的 wherearen。只接受 NHSE 的 3.0.3（修订号 34）。额外文件会随目录保留。
3. 选择居民，搜索中文名称或十进制编号。选择款式后可查看该款与全款在该居民房屋收纳中的数量。输入批量份数，点击「添加到收纳」。可以依次添加多种家具。只使用已解锁范围内 ID 为 0xFFFE 的空格。
4. 点击「导出整座岛」，选择新的位置。每名修改过的居民都会重新计算分区哈希、加密并回读检查；原始输入目录始终只读。退出应用前请先导出本次编辑。侧栏「原始备份」可单独导出历次原件；卸载应用前请把需要保留的备份导出。
5. 目录已收录 1,928 种家具、6,595 个本体款式，全部配有离线缩略图。筛选「已有家具」仅统计目录范围内的房屋收纳，不包括背包、摆放中的家具或图案定制。

## 构建与签名

macOS 安装 Xcode 26 或更新版本及 XcodeGen，在项目目录运行：

```sh
brew install xcodegen
xcodegen generate
open IslandKit.xcodeproj
```

选择 IslandKit scheme，在 Signing & Capabilities 设置自己的 Team 和独立 Bundle Identifier，然后选择 iPad 并运行。GitHub Actions 工作流会在 push 或手动触发时执行回归，构建 Release arm64 应用并上传 IslandKit-unsigned.ipa。该产物需要有效签名和匹配设备的描述文件才能安装。

## 复现存档回归

```sh
bash Tests/run.sh
bash Tests/run.sh "/path/to/extracted/save"
```

第一条获取固定提交中的公开 3.0.3 示例岛，第二条使用本地岛（第一居民需至少一个空格）。脚本只在独立临时目录中修改数据，退出后清理。Linux 使用 Swift 6 和 libcrypto，苹果设备及 macOS 测试使用 CommonCrypto。

## 来源

- NHSE 的 Encryption、XorShift128、Murmur3、REV_300 分区表、PersonalOffsets30、Item 结构和简中物品名移植或复用于原生核心，固定提交 cb0745415945776f73375bf0a434a8babf059307。项目采用 GNU GPL v3。 [NHSE](https://github.com/kwsch/NHSE)
- 家具类别、款式和本地化映射取自社区物品表，固定提交 8bec58729a10879d575ba18d50a1dda74804a374。MIT 许可随附于 Licenses。 [Norviah/animal-crossing](https://github.com/Norviah/animal-crossing)
- 游戏缩略图来自 NHSE 使用的 raw.zip 及 ACNHCDN，游戏美术属于其权利人。Scripts/catalog.py 与 Scripts/previews.py 可重建离线资源，后者需要 Pillow 和 raw.zip（SHA-256 d3c7d8b006655b3093e109d93ed43c420a3ac37b1b1f01c2e330101538570302）。 [图包](https://github.com/berichan/NHSE-USB/releases/download/0.01/raw.zip) · [ACNHCDN](https://acnhcdn.com)
- 测试样本为上游 ExampleSave/Save，固定在提交 65d422ae1df0c5f0054da184496e5df212466454；源码包不含该存档。 [样本来源](https://github.com/marcsphd/Animal-Crossing-Save-Editor-for-Mac/tree/65d422ae1df0c5f0054da184496e5df212466454/ACNH-Save-Editor/macOS/Sources/ACNHMac/ExampleSave/Save)
