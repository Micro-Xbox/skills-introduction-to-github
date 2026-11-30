import Foundation

for (index, path) in CommandLine.arguments.dropFirst().enumerated() {
    let bundle = Bundle(path: path)
    let executable = bundle?.executableURL?.standardizedFileURL.path
    print("Bundle \(index) executable: \(executable ?? "nil")")
    if index == 1 {
        precondition(executable == path + "/IslandKit")
        precondition(bundle?.url(forResource: "catalog", withExtension: "json") != nil)
        precondition(bundle?.url(forResource: "383-1", withExtension: "webp", subdirectory: "Previews") != nil)
    }
}
