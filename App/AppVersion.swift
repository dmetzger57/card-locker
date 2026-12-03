import Foundation

/// The app's version, from VERSION and BUILD at the repo root (written into the project by make_xcodeproj.py).
enum AppVersion {
    /// e.g. "0.1"
    static var short: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "?"
    }

    /// e.g. "0.1 (1)"
    static var full: String {
        let build = Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? "?"
        return "\(short) (\(build))"
    }
}
