import Foundation
import LocalAuthentication

/// Which biometric sensor this iPhone offers (Face ID / Touch ID / Optic ID).
enum BiometricKind {
    case none
    case faceID
    case touchID
    case opticID

    var symbolName: String {
        switch self {
        case .faceID: return "faceid"
        case .touchID: return "touchid"
        case .opticID: return "opticid"
        case .none: return "lock.open"
        }
    }

    var displayName: String {
        switch self {
        case .faceID: return L10n.t("Face ID")
        case .touchID: return L10n.t("Touch ID")
        case .opticID: return L10n.t("Optic ID")
        case .none: return L10n.t("Biometrics")
        }
    }
}

/// Small wrapper around LocalAuthentication: the system handles the biometric match,
/// SnapBox only learns yes or no.
enum BiometricAuth {
    static func availableKind() -> BiometricKind {
        let context = LAContext()
        var error: NSError?
        guard context.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: &error) else {
            return .none
        }
        switch context.biometryType {
        case .faceID: return .faceID
        case .touchID: return .touchID
        case .opticID: return .opticID
        case .none: return .none
        @unknown default: return .none
        }
    }

    static func authenticate(reason: String) async -> Bool {
        let context = LAContext()
        var error: NSError?
        guard context.canEvaluatePolicy(.deviceOwnerAuthenticationWithBiometrics, error: &error) else {
            return false
        }
        do {
            return try await context.evaluatePolicy(.deviceOwnerAuthenticationWithBiometrics,
                                                    localizedReason: reason)
        } catch {
            return false
        }
    }
}
