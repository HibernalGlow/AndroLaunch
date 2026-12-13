import AppKit
import Combine
import UniformTypeIdentifiers

@MainActor
final class PackageInstaller: ObservableObject {
    static let shared = PackageInstaller()
    @Published private(set) var inspection: PackageInspection?
    @Published private(set) var isInspecting = false
    @Published private(set) var isInstalling = false
    @Published private(set) var lastError: String?
    @Published private(set) var lastSuccess: String?
    @Published private(set) var progressText: String?
    private var generation = UUID()
    private var process: Process?
    private var cancelling = false
    var installedPackageName: String? { lastSuccess == nil ? nil : inspection?.packageName }

    func presentOpenPanel() {
        guard !isInstalling else { return }
        let panel = NSOpenPanel()
        panel.allowedContentTypes = ["apk", "apks", "apkm", "xapk"].compactMap { UTType(filenameExtension: $0) }
        if panel.runModal() == .OK, let url = panel.url { inspect(url: url) }
    }

    func reset() {
        guard !isInstalling else { return }
        generation = UUID()
        inspection?.cleanUp()
        inspection = nil
        isInspecting = false
        lastSuccess = nil
        lastError = nil
        progressText = nil
    }

    func inspect(url: URL) {
        guard !isInstalling else { return }
        reset()
        let current = generation
        isInspecting = true
        Task {
            let result = await Task.detached(priority: .userInitiated) {
                Result { try PackageInspection.inspect(url) }
            }.value
            guard current == generation else {
                (try? result.get())?.cleanUp()
                return
            }
            switch result {
            case .success(let info): inspection = info
            case .failure(let error): lastError = error.localizedDescription
            }
            isInspecting = false
        }
    }

    func compatibilityNote(for device: AndroidDevice?) -> String? {
        guard let level = device?.apiLevel.flatMap(Int.init),
              let minimum = inspection?.minSDK.flatMap(Int.init), level < minimum else { return nil }
        return "This app requires API \(minimum). The selected device runs API \(level)."
    }

    func install(deviceID: String) {
        guard let inspection, !isInstalling, lastSuccess == nil else { return }
        guard let adb = DependencyContainer.shared.adbService as? ADBService else {
            lastError = "ADB is unavailable."
            return
        }
        isInstalling = true
        cancelling = false
        lastError = nil
        progressText = "Installing \(inspection.displayName)..."
        let command = inspection.usesMultipleAPKs ? "install-multiple" : "install"
        let args = ["-s", deviceID, command, "-r"] + inspection.files.map(\.path)
        process = adb.executeADBCommand(arguments: args) { [self] success, output, error in
            isInstalling = false
            process = nil
            progressText = nil
            if success && PackageInstallErrorMapper.succeeded(output: output ?? "") {
                lastSuccess = "\(inspection.displayName) installed."
                inspection.cleanUp()
            } else if cancelling {
                lastError = "Installation interrupted. Check the device for the final status."
            } else {
                lastError = PackageInstallErrorMapper.message(from: [output, error].compactMap { $0 }.joined(separator: "\n"))
            }
        }
    }

    func cancelInstall() {
        guard let process, process.isRunning else { return }
        cancelling = true
        process.terminate()
    }
}
