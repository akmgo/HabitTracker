import SwiftUI
import Combine
import AuthenticationServices
import CryptoKit

@MainActor
final class UserIdentity: ObservableObject {
    static let shared = UserIdentity()

    @Published var isSignedIn = false
    @Published var userID: String = ""
    @Published var displayName: String = ""
    @Published var isSigningIn = false
    @Published var avatarImage: UIImage? = nil

    private let userIDKey = "habit_user_id"
    private let displayNameKey = "habit_display_name"
    private let signedInKey = "habit_signed_in"

    init() {
        userID = UserDefaults.standard.string(forKey: userIDKey) ?? "local_\(UUID().uuidString.prefix(12))"
        displayName = UserDefaults.standard.string(forKey: displayNameKey) ?? "我"
        isSignedIn = UserDefaults.standard.bool(forKey: signedInKey)

        if UserDefaults.standard.string(forKey: userIDKey) == nil {
            UserDefaults.standard.set(userID, forKey: userIDKey)
            UserDefaults.standard.set(displayName, forKey: displayNameKey)
        }
        SharingManager.shared.configure(userID: userID, displayName: displayName)
        loadAvatar()
    }

    func updateDisplayName(_ newName: String) {
        displayName = newName
        UserDefaults.standard.set(newName, forKey: displayNameKey)
        SharingManager.shared.updateMyDisplayName(userID: userID, newName: newName)
    }

    // MARK: - Avatar persistence

    private var avatarURL: URL {
        FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("avatar_\(userID.prefix(8)).jpg")
    }

    func saveAvatar(_ image: UIImage) {
        avatarImage = image
        if let data = image.jpegData(compressionQuality: 0.8) {
            try? data.write(to: avatarURL)
        }
    }

    /// Compressed avatar for CloudKit sync (200×200, JPEG quality 0.7) — ~15-30KB
    var avatarThumbnailData: Data? {
        guard let img = avatarImage else { return nil }
        let size = CGSize(width: 200, height: 200)
        UIGraphicsBeginImageContextWithOptions(size, true, 1.0)
        img.draw(in: CGRect(origin: .zero, size: size))
        let resized = UIGraphicsGetImageFromCurrentImageContext()
        UIGraphicsEndImageContext()
        return resized?.jpegData(compressionQuality: 0.7)
    }

    func loadAvatar() {
        if let data = try? Data(contentsOf: avatarURL),
           let image = UIImage(data: data) {
            avatarImage = image
        }
    }

    // MARK: - Sign in with Apple

    var isSimulator: Bool {
        #if targetEnvironment(simulator)
        return true
        #else
        return false
        #endif
    }

    func handleSignIn(result: Result<ASAuthorization, Error>) {
        #if targetEnvironment(simulator)
        // Simulator: use local identity without Apple servers
        userID = "apple_sim_\(UUID().uuidString.prefix(8))"
        displayName = "Simulator"
        isSignedIn = true
        UserDefaults.standard.set(userID, forKey: userIDKey)
        UserDefaults.standard.set(displayName, forKey: displayNameKey)
        UserDefaults.standard.set(true, forKey: signedInKey)
        SharingManager.shared.configure(userID: userID, displayName: displayName)
        print("[UserIdentity] ✅ Simulator sign-in: userID=\(userID.prefix(12)), name=\(displayName)")
        return
        #endif

        switch result {
        case .success(let auth):
            guard let credential = auth.credential as? ASAuthorizationAppleIDCredential else { return }
            userID = credential.user
            isSignedIn = true
            // Use new name if provided, otherwise keep persisted name
            if let fullName = credential.fullName {
                let parts = [fullName.givenName, fullName.familyName].compactMap { $0 }
                if !parts.isEmpty {
                    displayName = parts.joined()
                    UserDefaults.standard.set(displayName, forKey: displayNameKey)
                }
            }
            // If name not provided, use previously persisted name (already in displayName from init)
            UserDefaults.standard.set(userID, forKey: userIDKey)
            UserDefaults.standard.set(true, forKey: signedInKey)
            SharingManager.shared.configure(userID: userID, displayName: displayName)
            print("[UserIdentity] ✅ Apple sign-in SUCCESS: userID=\(userID.prefix(12)), name=\(displayName)")

        case .failure(let error):
            if (error as NSError).code != ASAuthorizationError.canceled.rawValue {
                print("[UserIdentity] Sign in failed: \(error)")
            }
        }
    }

    func signOut() {
        print("[UserIdentity] 🚪 Signing out: userID=\(userID.prefix(12)), wasSignedIn=\(isSignedIn)")
        userID = "local_\(UUID().uuidString.prefix(12))"
        displayName = "我"
        isSignedIn = false
        UserDefaults.standard.set(false, forKey: signedInKey)
        UserDefaults.standard.removeObject(forKey: userIDKey)
        UserDefaults.standard.removeObject(forKey: displayNameKey)
        SharingManager.shared.configure(userID: userID, displayName: displayName)
        print("[UserIdentity] ✅ Signed out: new local userID=\(userID.prefix(12))")
    }
}
