import Foundation

/// Which app this is. Burnout Guard (general) and Nurse Burnout Guard (nurse)
/// share all code; the edition picks the built-in content, the update address
/// and nurse wording. The app sets it once at start-up, before anything else.
public enum Edition: String, Sendable {
    case general, nurse

    private static let lock = NSLock()
    nonisolated(unsafe) private static var stored: Edition = .general

    public static var current: Edition {
        get { lock.lock(); defer { lock.unlock() }; return stored }
        set { lock.lock(); stored = newValue; lock.unlock() }
    }
}
