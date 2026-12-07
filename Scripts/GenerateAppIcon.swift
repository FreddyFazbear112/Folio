import Foundation

guard CommandLine.arguments.count > 1 else { fatalError("Missing output path") }
let output = URL(fileURLWithPath: CommandLine.arguments[1])
let repositoryRoot = output
    .deletingLastPathComponent()
    .deletingLastPathComponent()
    .deletingLastPathComponent()
    .deletingLastPathComponent()
let source = repositoryRoot.appendingPathComponent("Scripts/Assets/AppIcon.jpg")

try FileManager.default.createDirectory(at: output.deletingLastPathComponent(), withIntermediateDirectories: true)
let process = Process()
process.executableURL = URL(fileURLWithPath: "/usr/bin/sips")
process.arguments = ["-s", "format", "png", "-z", "1024", "1024", source.path, "--out", output.path]
try process.run()
process.waitUntilExit()
guard process.terminationStatus == 0 else {
    fatalError("Could not convert original Folio app icon")
}
print("Installed original Folio app icon at \(output.path)")
