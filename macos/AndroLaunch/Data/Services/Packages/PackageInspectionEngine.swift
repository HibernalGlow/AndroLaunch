import Foundation

enum AaptLocator {
    static func versionRank(_ version: String) -> [Int] {
        version.split(separator: ".").map { Int($0) ?? -1 }
    }

    static func candidatePaths(additionalSDKRoots: [String] = []) -> [String] {
        let env = ProcessInfo.processInfo.environment
        let roots = additionalSDKRoots + [env["ANDROID_HOME"], env["ANDROID_SDK_ROOT"],
            NSHomeDirectory() + "/Library/Android/sdk"].compactMap { $0 }
        return roots.flatMap { root -> [String] in
            let tools = root + "/build-tools"
            let versions = (try? FileManager.default.contentsOfDirectory(atPath: tools)) ?? []
            return versions.sorted { versionRank($1).lexicographicallyPrecedes(versionRank($0)) }
                .map { tools + "/" + $0 + "/aapt2" }
        }
    }

    static func aapt2Path(additionalSDKRoots: [String] = []) -> String? {
        candidatePaths(additionalSDKRoots: additionalSDKRoots).first {
            FileManager.default.isExecutableFile(atPath: $0)
        }
    }
}

struct AaptBadgingParser {
    var packageName: String?, versionCode: String?, versionName: String?
    var minSDK: String?, targetSDK: String?, applicationLabel: String?, launchableActivity: String?
    var permissions: [String] = []

    static func parse(_ text: String) -> Self {
        var result = Self()
        for line in text.split(whereSeparator: \.isNewline) {
            func field(_ prefix: String) -> String? {
                guard let range = line.range(of: prefix + "'"),
                      let end = line[range.upperBound...].firstIndex(of: "'") else { return nil }
                return String(line[range.upperBound..<end])
            }
            switch line.prefix(while: { $0 != ":" }) {
            case "package":
                result.packageName = field("name=")
                result.versionCode = field("versionCode=")
                result.versionName = field("versionName=")
            case "sdkVersion": result.minSDK = field(":")
            case "targetSdkVersion": result.targetSDK = field(":")
            case "application-label": result.applicationLabel = field(":")
            case "launchable-activity": result.launchableActivity = field("name=")
            case "uses-permission", "uses-permission-sdk-23":
                if let name = field("name="), !result.permissions.contains(name) {
                    result.permissions.append(name)
                }
            default: break
            }
        }
        return result
    }
}

struct PackageInspection: Equatable {
    let format: PackageFormat
    let displayName: String
    let sizeText: String
    let files: [URL]
    let temporaryDirectory: URL?
    let aapt2Path: String?
    let packageName: String?, versionCode: String?, versionName: String?, minSDK: String?
    let launchableActivity: String?
    let permissions: [String]
    let notes: [String]
    var splitCount: Int { files.count - 1 }
    var usesMultipleAPKs: Bool { files.count > 1 }

    func cleanUp() {
        if let temporaryDirectory { try? FileManager.default.removeItem(at: temporaryDirectory) }
    }

    private static func run(_ tool: String, _ arguments: [String], to file: URL? = nil) throws -> String {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: tool)
        process.arguments = arguments
        process.standardInput = FileHandle.nullDevice
        process.standardError = FileHandle.nullDevice
        let pipe = Pipe()
        var handle: FileHandle?
        if let file {
            try Data().write(to: file, options: .withoutOverwriting)
            handle = try FileHandle(forWritingTo: file)
            process.standardOutput = handle
        } else {
            process.standardOutput = pipe
        }
        defer { try? handle?.close() }
        try process.run()
        let output = file == nil ? pipe.fileHandleForReading.readDataToEndOfFile() : Data()
        process.waitUntilExit()
        guard process.terminationStatus == 0 else { throw CocoaError(.fileReadCorruptFile) }
        return String(decoding: output, as: UTF8.self)
    }

    static func inspect(_ url: URL) throws -> Self {
        let format = PackageFormat.detect(fileName: url.lastPathComponent)
        guard format != .unknown else { throw CocoaError(.fileReadUnknown) }
        let size = try url.resourceValues(forKeys: [.fileSizeKey]).fileSize ?? 0
        var files = [url]
        var directory: URL?
        var notes = [String]()
        if format.isBundle {
            let listing = try run("/usr/bin/unzip", ["-Z1", url.path])
            let entries = listing.split(whereSeparator: \.isNewline).map(String.init)
            guard let selection = PackageSplitSelector.select(from: entries),
                  selection.count <= 512 else { throw CocoaError(.fileReadCorruptFile) }
            let folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
            try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: false)
            directory = folder
            do {
                // Stream each member to a new local file. Never extract archive paths or links.
                files = try ([selection.baseEntry] + selection.splitEntries).enumerated().map { index, entry in
                    guard !entry.hasPrefix("-"), entry.rangeOfCharacter(from: CharacterSet(charactersIn: "*?[]")) == nil
                    else { throw CocoaError(.fileReadInvalidFileName) }
                    let file = folder.appendingPathComponent("\(index).apk")
                    _ = try run("/usr/bin/unzip", ["-p", url.path, entry], to: file)
                    return file
                }
            } catch {
                try? FileManager.default.removeItem(at: folder)
                throw error
            }
            if entries.contains(where: { $0.hasSuffix(".obb") }) {
                notes.append("Expansion files must be transferred separately.")
            }
        }
        let tool = AaptLocator.aapt2Path()
        let output = tool.flatMap { try? run($0, ["dump", "badging", files[0].path]) }
        let info = AaptBadgingParser.parse(output ?? "")
        return Self(format: format, displayName: info.applicationLabel ?? url.lastPathComponent,
                    sizeText: ByteCountFormatter.string(fromByteCount: Int64(size), countStyle: .file),
                    files: files, temporaryDirectory: directory, aapt2Path: output == nil ? nil : tool,
                    packageName: info.packageName, versionCode: info.versionCode, versionName: info.versionName,
                    minSDK: info.minSDK, launchableActivity: info.launchableActivity,
                    permissions: info.permissions, notes: notes)
    }
}
