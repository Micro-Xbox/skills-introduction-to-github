import Foundation

struct IslandSave {
    let backup: URL
    var residents: [Resident]
    private static let fs = FileManager.default

    static func open(_ source: URL, backups: URL) throws -> Self {
        let path = source.resolvingSymlinksInPath().standardizedFileURL.path
        let base = backups.resolvingSymlinksInPath().standardizedFileURL.path
        guard !(base+"/").hasPrefix(path+"/"), base != path,
              fs.fileExists(atPath: source.appendingPathComponent("main.dat").path)
        else { throw SaveIssue("请选择包含 main.dat 的岛屿目录。") }
        try fs.createDirectory(at: backups, withIntermediateDirectories: true)
        let copy = backups.appendingPathComponent(UUID().uuidString)
        try copyTree(source, copy)
        do {
            _ = try Pair(copy, "main")
            let dirs = try fs.contentsOfDirectory(at: copy, includingPropertiesForKeys: nil)
                .filter { $0.lastPathComponent.hasPrefix("Villager") }
                .sorted { $0.lastPathComponent < $1.lastPathComponent }
            guard !dirs.isEmpty else { throw SaveIssue("缺少 Villager 居民目录。") }
            let players = try dirs.map { dir in
                for name in ["postbox", "profile", "photo_studio_island"] { _ = try Pair(dir, name) }
                if ["wherearen.dat","wherearenHeader.dat"].contains(where: { fs.fileExists(atPath: dir.appendingPathComponent($0).path) }) {
                    _ = try Pair(dir, "wherearen")
                }
                return try Resident(dir)
            }
            return Self(backup: copy, residents: players)
        } catch {
            try? fs.removeItem(at: copy)
            throw error
        }
    }

    // Copy only regular files/directories; do not let links escape the selected folder.
    static func copyTree(_ from: URL, _ to: URL) throws {
        let values = try from.resourceValues(forKeys: [.isSymbolicLinkKey,.isDirectoryKey,.isRegularFileKey])
        guard values.isSymbolicLink != true else { throw SaveIssue("存档目录含有符号链接。") }
        if values.isDirectory == true {
            try fs.createDirectory(at: to, withIntermediateDirectories: false)
            do {
                for child in try fs.contentsOfDirectory(at: from, includingPropertiesForKeys: nil) {
                    try copyTree(child, to.appendingPathComponent(child.lastPathComponent))
                }
            } catch {
                try? fs.removeItem(at: to)
                throw error
            }
        } else if values.isRegularFile == true {
            try fs.copyItem(at: from, to: to)
            guard fs.contentsEqual(atPath: from.path, andPath: to.path) else { throw SaveIssue("备份文件与原件不一致。") }
        } else { throw SaveIssue("目录含有无法复制的文件。") }
    }

    func export(to destination: URL) throws {
        try Self.copyTree(backup, destination)
        do {
            for resident in residents {
                let dir = destination.appendingPathComponent(resident.id)
                try resident.write(to: dir)
            }
        } catch {
            try? Self.fs.removeItem(at: destination)
            throw error
        }
    }
}
