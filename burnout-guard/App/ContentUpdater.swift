import Foundation
import Observation

/// Downloads newer research, articles, founder story and links, at most once a
/// day. A download is used only if its signature matches the key built into the
/// app (see ContentUpdate). Nothing about the user is sent: the request carries no
/// identifiers, cookies or query parameters.
@MainActor
@Observable
final class ContentUpdater {
    enum CheckResult { case updated, alreadyLatest, failed }

    private(set) var version: Int
    private(set) var lastChecked: Date?

    @ObservationIgnored private let defaults: UserDefaults
    @ObservationIgnored private let directory: URL
    private static let lastCheckedKey = "contentLastChecked"
    private static let interval: TimeInterval = 24 * 60 * 60

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        let support = (try? FileManager.default.url(for: .applicationSupportDirectory, in: .userDomainMask,
                                                     appropriateFor: nil, create: true))
            ?? FileManager.default.temporaryDirectory
        directory = support.appendingPathComponent("BurnoutGuard/content", isDirectory: true)
        version = ContentLibrary.bundled.version
        lastChecked = defaults.object(forKey: Self.lastCheckedKey) as? Date
        loadSaved()
    }

    private var packURL: URL { directory.appendingPathComponent("content.json") }
    private var signatureURL: URL { directory.appendingPathComponent("content.json.sig") }

    /// Uses the copy saved by an earlier download, after checking it again.
    private func loadSaved() {
        guard let data = try? Data(contentsOf: packURL),
              let sig = try? String(contentsOf: signatureURL, encoding: .utf8) else { return }
        if let pack = ContentUpdate.accept(data, signature: sig, currentVersion: ContentLibrary.bundled.version) {
            ContentLibrary.use(pack)
            version = pack.version
        } else {
            // Older than the app's own copy, or damaged: discard it.
            try? FileManager.default.removeItem(at: directory)
        }
    }

    func checkIfDue() async {
        if let lastChecked, Date().timeIntervalSince(lastChecked) < Self.interval { return }
        _ = await check()
    }

    @discardableResult
    func check() async -> CheckResult {
        let session = URLSession(configuration: .ephemeral)
        defer { session.finishTasksAndInvalidate() }
        var request = URLRequest(url: ContentConfig.url, cachePolicy: .reloadIgnoringLocalCacheData, timeoutInterval: 20)
        request.httpShouldHandleCookies = false
        var sigRequest = request
        sigRequest.url = URL(string: ContentConfig.url.absoluteString + ".sig")
        do {
            let (data, response) = try await session.data(for: request)
            let (sigData, sigResponse) = try await session.data(for: sigRequest)
            guard (response as? HTTPURLResponse)?.statusCode == 200,
                  (sigResponse as? HTTPURLResponse)?.statusCode == 200,
                  let sig = String(data: sigData, encoding: .utf8) else { return markChecked(.failed) }
            guard let pack = ContentUpdate.accept(data, signature: sig, currentVersion: version) else {
                return markChecked(.alreadyLatest)
            }
            try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
            try data.write(to: packURL, options: .atomic)
            try sigData.write(to: signatureURL, options: .atomic)
            ContentLibrary.use(pack)
            version = pack.version
            return markChecked(.updated)
        } catch {
            return markChecked(.failed)
        }
    }

    private func markChecked(_ result: CheckResult) -> CheckResult {
        if result != .failed {
            lastChecked = Date()
            defaults.set(lastChecked, forKey: Self.lastCheckedKey)
        }
        return result
    }

    /// The installed app version, e.g. "1.0".
    static var installedVersion: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "0"
    }

    /// A newer version is in the App Store, according to the content file.
    var appUpdate: (message: String, storeURL: URL)? {
        _ = version // re-evaluate when content changes
        let content = ContentLibrary.current
        guard let ios = content.appVersions["ios"],
              ContentUpdate.isOlder(Self.installedVersion, than: ios.latest),
              let url = URL(string: ios.storeUrl) else { return nil }
        return (content.updateMessage, url)
    }
}
