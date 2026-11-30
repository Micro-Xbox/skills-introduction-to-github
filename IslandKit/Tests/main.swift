import Foundation

let fm = FileManager.default
let source = URL(fileURLWithPath: CommandLine.arguments[1], isDirectory: true)
let temp = URL(fileURLWithPath: CommandLine.arguments[2], isDirectory: true)
var save = try IslandSave.open(source, backups: temp.appendingPathComponent("Backups"))
let first = save.residents[0]
print("revision=34, residents=\(save.residents.count), unlocked=\(first.capacity), free=\(first.free)")
func compare(_ left: URL, _ right: URL, excluding path: String? = nil) throws {
    func entries(_ dir: URL) -> Set<String> {
        Set(fm.enumerator(atPath: dir.path)!.allObjects.compactMap { $0 as? String })
    }
    precondition(entries(left) == entries(right))
    for entry in entries(left) where entry != path {
        let a = left.appendingPathComponent(entry)
        if try a.resourceValues(forKeys: [.isRegularFileKey]).isRegularFile == true {
            precondition(fm.contentsEqual(atPath: a.path, andPath: right.appendingPathComponent(entry).path))
        }
    }
}
try compare(source, save.backup)
let untouched = temp.appendingPathComponent("Unedited")
try save.export(to: untouched)
try compare(source, untouched)
let furniture = Furniture(id: 383, name: "木吉他", colors: [ColorChoice(id: 1, name: "樱桃色")])
let count = min(3, first.free)
guard count > 0 else { throw SaveIssue("样本没有可写入的空格。") }
do {
    try save.residents[0].add(furniture, body: 1, quantity: first.free+1)
    fatalError("超出容量时应失败")
} catch is SaveIssue { precondition(save.residents[0].data == first.data) }
try save.residents[0].add(furniture, body: 1, quantity: count)
let out = temp.appendingPathComponent("Edited")
try save.export(to: out)
try compare(source, out, excluding: first.id+"/personal.dat")
try compare(source, save.backup)
let reopened = try IslandSave.open(out, backups: temp.appendingPathComponent("Reopened")).residents[0]
precondition(reopened.free == first.free-count)
precondition(reopened.count(383, body: 1) == first.count(383, body: 1)+count)
// Independently reconstruct the complete expected plaintext (except its checked hash).
var expected = first.data
let offsets = Array(first.slots.filter { first.data.little($0, 2) == 0xfffe }.prefix(count))
for offset in offsets { expected.replaceSubrange(offset..<offset+8, with: [127,1,0,0,1,0,0,0]) }
expected.replaceSubrange(0x37be0..<0x37be4, with: reopened.data[0x37be0..<0x37be4])
precondition(reopened.data == expected)
let damaged = out.appendingPathComponent(first.id+"/personal.dat")
var bytes = try Data(contentsOf: damaged)
bytes[0x37be4] ^= 1
try bytes.write(to: damaged)
do {
    _ = try IslandSave.open(out, backups: temp.appendingPathComponent("Invalid"))
    fatalError("校验损坏应失败")
} catch is SaveIssue {}
print("PASS: backup, lossless no-op, atomic overflow, +\(count), plaintext diff, encrypted file diff, reopen, corruption rejection")
