import Foundation

struct SaveIssue: LocalizedError {
    let message: String
    init(_ message: String) { self.message = message }
    var errorDescription: String? { message }
}

struct ColorChoice: Codable, Identifiable { let id: Int; let name: String }
struct Furniture: Codable, Identifiable {
    let id: Int
    let name: String
    let colors: [ColorChoice]
}

extension Data {
    func little(_ offset: Int, _ length: Int) -> Int {
        (0..<length).reduce(0) { $0 | Int(self[offset+$1]) << ($1 * 8) }
    }

    func crypt(header: Data) throws -> Data {
        var result = self
        let ok = header.withUnsafeBytes { (h: UnsafeRawBufferPointer) in
            result.withUnsafeMutableBytes { (p: UnsafeMutableRawBufferPointer) in
                island_crypt(p.bindMemory(to: UInt8.self).baseAddress, p.count,
                             h.bindMemory(to: UInt8.self).baseAddress, h.count)
            }
        }
        guard ok == 1 else { throw SaveIssue("文件头或加密数据无效，仅支持 3.0.3。") }
        return result
    }

    func checksum(_ offset: Int, _ length: Int) -> UInt32 {
        withUnsafeBytes { (p: UnsafeRawBufferPointer) in
            island_hash(p.bindMemory(to: UInt8.self).baseAddress!.advanced(by: offset+4), length)
        }
    }
}

struct Pair {
    let header: Data
    let plain: Data

    init(_ directory: URL, _ name: String) throws {
        let h = try Data(contentsOf: directory.appendingPathComponent(name+"Header.dat"))
        let file = directory.appendingPathComponent(name+".dat")
        guard let layout = layouts[name], try file.resourceValues(forKeys: [.fileSizeKey]).fileSize == layout.size
        else { throw SaveIssue("\(name).dat 的长度与 3.0.3 不符。") }
        let decrypted = try Data(contentsOf: file).crypt(header: h)
        for (offset, length) in layout.regions {
            guard decrypted.little(offset, 4) == Int(decrypted.checksum(offset, length))
            else { throw SaveIssue("\(directory.lastPathComponent)/\(name).dat 校验失败，位置 \(String(offset, radix: 16))。") }
        }
        header = h
        plain = decrypted
    }
}

struct Resident: Identifiable {
    let id: String
    let name: String
    let pair: Pair
    var data: Data
    var added = 0
    static let chest = 0x37be0 + 0x18c
    static let maxSlots = 9000
    let capacity: Int

    init(_ directory: URL) throws {
        let original = try Pair(directory, "personal")
        let bytes = original.plain
        let start = 0x110 + 0xc138 + 0x20
        let letters = stride(from: start, to: start+20, by: 2).map { UInt16(bytes.little($0, 2)) }.prefix { $0 != 0 }
        name = String(decoding: letters, as: UTF16.self)
        id = directory.lastPathComponent
        pair = original
        data = bytes
        capacity = bytes.little(Self.chest+Self.maxSlots*8, 4)
        guard capacity <= Self.maxSlots else { throw SaveIssue("收纳容量超出范围。") }
    }

    var slots: StrideTo<Int> { stride(from: Self.chest, to: Self.chest+capacity*8, by: 8) }
    var free: Int { slots.filter { data.little($0, 2) == 0xfffe }.count }

    func count(_ item: Int, body: Int? = nil) -> Int {
        slots.filter { data.little($0, 2) == item && (body == nil || Int(data[$0+4] & 7) == body) }.count
    }

    mutating func add(_ item: Furniture, body: Int, quantity: Int) throws {
        guard (1...Self.maxSlots).contains(quantity), (0..<0xfffe).contains(item.id),
              (0..<8).contains(body), item.colors.contains(where: { $0.id == body })
        else { throw SaveIssue("数量或款式无效。") }
        let empty = slots.lazy.filter { [data] in data.little($0, 2) == 0xfffe }.prefix(quantity)
        let offsets = Array(empty)
        guard offsets.count == quantity else { throw SaveIssue("空格不足，整批家具均未添加。") }
        let record = [UInt8(truncatingIfNeeded: item.id), UInt8(item.id >> 8), 0, 0, UInt8(body), 0, 0, 0]
        for offset in offsets { data.replaceSubrange(offset..<offset+8, with: record) }
        added += quantity
    }

    func write(to directory: URL) throws {
        guard added > 0 else { return }
        var final = data
        let (offset, length) = layouts["personal"]!.regions[1]
        var hash = final.checksum(offset, length).littleEndian
        withUnsafeBytes(of: &hash) { final.replaceSubrange(offset..<offset+4, with: $0) }
        let url = directory.appendingPathComponent("personal.dat")
        try final.crypt(header: pair.header).write(to: url, options: .atomic)
        guard try Pair(directory, "personal").plain == final else { throw SaveIssue("导出回读失败。") }
    }
}
