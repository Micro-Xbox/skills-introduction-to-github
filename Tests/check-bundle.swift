import Foundation

let url = URL(fileURLWithPath: CommandLine.arguments[1]).resolvingSymlinksInPath()
let bundle = Bundle(url: url)
precondition(bundle?.executableURL?.resolvingSymlinksInPath() == url.appendingPathComponent("IslandKit"))
precondition(bundle?.url(forResource: "catalog", withExtension: "json") != nil)
precondition(bundle?.url(forResource: "383-1", withExtension: "webp", subdirectory: "Previews") != nil)
print("Resolved executable and offline resources in Guest.app")
