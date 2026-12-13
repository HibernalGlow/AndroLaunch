import Foundation

enum PackageFormat: String {
    case apk, apks, apkm, xapk, unknown

    var displayName: String { rawValue.uppercased() }
    var isBundle: Bool { self != .apk && self != .unknown }

    static func detect(fileName: String, archiveEntries: [String] = []) -> Self {
        if let format = Self(rawValue: (fileName as NSString).pathExtension.lowercased()) {
            return format
        }
        guard archiveEntries.contains(where: { $0.lowercased().hasSuffix(".apk") }) else { return .unknown }
        return archiveEntries.contains("manifest.json") ? .xapk : .apks
    }
}

enum PackageArchivePath {
    static func isSafeRelativePath(_ path: String) -> Bool {
        guard !path.isEmpty, !path.hasPrefix("/"), !path.hasPrefix("~"),
              !path.contains("\\"), path.rangeOfCharacter(from: .controlCharacters) == nil
        else { return false }
        var depth = 0
        for part in path.split(separator: "/") where part != "." {
            depth += part == ".." ? -1 : 1
            if depth < 0 { return false }
        }
        return depth > 0
    }
}

struct PackageSplitSelector {
    let baseEntry: String
    let splitEntries: [String]
    var count: Int { splitEntries.count + 1 }

    static func select(from entries: [String], baseHint: String? = nil) -> Self? {
        let apks = entries.filter {
            $0.lowercased().hasSuffix(".apk") && PackageArchivePath.isSafeRelativePath($0)
        }.sorted()
        let names = [baseHint, "base.apk", "base-master.apk"].compactMap { $0 }
        let preferred = names.lazy.compactMap { name in
            apks.first(where: { $0 == name }) ?? apks.first(where: { $0.hasSuffix("/" + name) })
        }.first
        guard let base = preferred ?? apks.first else { return nil }
        return Self(baseEntry: base, splitEntries: apks.filter { $0 != base })
    }
}

enum PackageInstallErrorMapper {
    static func succeeded(output: String) -> Bool {
        !output.contains("Failure") && output.split(whereSeparator: \.isNewline).contains("Success")
    }

    static func message(from output: String, deviceName: String = "The device") -> String {
        if output.contains("INSTALL_FAILED_UPDATE_INCOMPATIBLE") {
            return "The installed app was signed with a different key."
        }
        if output.contains("INSTALL_FAILED_INSUFFICIENT_STORAGE") {
            return "\(deviceName) is out of storage."
        }
        if output.contains("INSTALL_FAILED_USER_RESTRICTED") {
            return "Installation was declined. Check Install via USB on the device."
        }
        if output.contains("INSTALL_FAILED_NO_MATCHING_ABIS") {
            return "The APK does not support this CPU architecture."
        }
        let text = output.trimmingCharacters(in: .whitespacesAndNewlines)
        return text.isEmpty ? "Android did not confirm installation." : text
    }
}
