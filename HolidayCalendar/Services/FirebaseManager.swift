import Foundation
import Firebase
import FirebaseFirestore
import FirebaseAuth
import FirebaseStorage
import GoogleSignIn
import GoogleSignInSwift
import UIKit

@MainActor
final class FirebaseManager: ObservableObject {
    
    static let shared = FirebaseManager()
    
    let auth: Auth
    let firestore: Firestore
    let storage: Storage
    
    @Published var currentUser: FirebaseAuth.User?
    @Published var userProfile: AppUser?
    @Published var isLoading = false
    @Published var errorMessage: String?
    @Published var isFirebaseConfigured = false
    @Published var isInitialized = false
    @Published var authState: AuthState = .loading
    
    private var authStateListener: AuthStateDidChangeListenerHandle?
    
    enum AuthState {
        case signedIn
        case signedOut
        case loading
    }
    
    var isUserLoggedIn: Bool {
        return currentUser != nil && userProfile != nil
    }
    
    var currentUserId: String? {
        return currentUser?.uid
    }
    
    var currentUserEmail: String? {
        return currentUser?.email
    }
    
    var currentUserName: String? {
        return userProfile?.name ?? currentUser?.displayName
    }
    
    private init() {
        if FirebaseApp.app() == nil {
            let possibleNames = [
                "GoogleService-Info.plist",
                "GoogleService-Info-1.plist",
                "GoogleService-Info-2.plist"
            ]
            
            var foundFile = false
            for name in possibleNames {
                if Bundle.main.path(forResource: name, ofType: nil) != nil {
                    foundFile = true
                    break
                }
            }
            
            if foundFile {
                FirebaseApp.configure()
                isFirebaseConfigured = true
            } else {
                self.auth = Auth.auth()
                self.firestore = Firestore.firestore()
                self.storage = Storage.storage()
                authState = .signedOut
                isInitialized = true
                return
            }
        } else {
            isFirebaseConfigured = true
        }
        
        self.auth = Auth.auth()
        self.firestore = Firestore.firestore()
        self.storage = Storage.storage()
        
        configureFirestore()
        configureStorage()
        setupAuthListener()
        
        isInitialized = true
    }
    
    deinit {
        if let listener = authStateListener {
            auth.removeStateDidChangeListener(listener)
        }
    }
    
    private func configureFirestore() {
        let settings = firestore.settings
        settings.isPersistenceEnabled = true
        settings.cacheSizeBytes = FirestoreCacheSizeUnlimited
        firestore.settings = settings
    }
    
    private func configureStorage() {
        _ = storage.reference()
    }
    
    private func setupAuthListener() {
        authState = .loading
        
        authStateListener = auth.addStateDidChangeListener { [weak self] _, user in
            guard let self = self else { return }
            
            Task { @MainActor in
                if let user = user {
                    self.currentUser = user
                    self.authState = .signedIn
                    await self.fetchUserProfile(userId: user.uid)
                } else {
                    self.currentUser = nil
                    self.userProfile = nil
                    self.authState = .signedOut
                }
            }
        }
    }
    
    func signIn(email: String, password: String) async throws {
        guard !email.isEmpty, !password.isEmpty else {
            throw NSError(domain: "FirebaseManager", code: -1,
                          userInfo: [NSLocalizedDescriptionKey: "Email и пароль обязательны"])
        }
        
        guard isFirebaseConfigured else {
            throw NSError(domain: "FirebaseManager", code: -2,
                          userInfo: [NSLocalizedDescriptionKey: "Firebase не сконфигурирован"])
        }
        
        isLoading = true
        defer { isLoading = false }
        
        do {
            _ = try await auth.signIn(withEmail: email, password: password)
        } catch {
            errorMessage = "Ошибка входа: \(error.localizedDescription)"
            throw error
        }
    }
    
    func signUp(email: String, password: String, name: String, birthDate: Date? = nil) async throws {
        guard !email.isEmpty, !password.isEmpty, !name.isEmpty else {
            throw NSError(domain: "FirebaseManager", code: -1,
                          userInfo: [NSLocalizedDescriptionKey: "Все поля обязательны"])
        }
        
        guard isFirebaseConfigured else {
            throw NSError(domain: "FirebaseManager", code: -2,
                          userInfo: [NSLocalizedDescriptionKey: "Firebase не сконфигурирован"])
        }
        
        isLoading = true
        defer { isLoading = false }
        
        do {
            let result = try await auth.createUser(withEmail: email, password: password)
            
            if !name.isEmpty {
                let changeRequest = result.user.createProfileChangeRequest()
                changeRequest.displayName = name
                try await changeRequest.commitChanges()
            }
            
            let newProfile = AppUser(
                uid: result.user.uid,
                email: email,
                name: name,
                birthDate: birthDate
            )
            
            try firestore
                .collection("users")
                .document(result.user.uid)
                .setData(from: newProfile)
        } catch {
            errorMessage = "Ошибка регистрации: \(error.localizedDescription)"
            throw error
        }
    }
    
    func signOut() throws {
        guard isFirebaseConfigured else {
            throw NSError(domain: "FirebaseManager", code: -2,
                          userInfo: [NSLocalizedDescriptionKey: "Firebase не сконфигурирован"])
        }
        
        do {
            if GIDSignIn.sharedInstance.currentUser != nil {
                GIDSignIn.sharedInstance.signOut()
            }
            
            try auth.signOut()
            currentUser = nil
            userProfile = nil
            authState = .signedOut
        } catch {
            errorMessage = "Ошибка выхода: \(error.localizedDescription)"
            throw error
        }
    }
    
    func resetPassword(email: String) async throws {
        guard !email.isEmpty else {
            throw NSError(domain: "FirebaseManager", code: -1,
                          userInfo: [NSLocalizedDescriptionKey: "Email обязателен"])
        }
        
        guard isFirebaseConfigured else {
            throw NSError(domain: "FirebaseManager", code: -2,
                          userInfo: [NSLocalizedDescriptionKey: "Firebase не сконфигурирован"])
        }
        
        do {
            try await auth.sendPasswordReset(withEmail: email)
        } catch {
            errorMessage = "Ошибка сброса пароля: \(error.localizedDescription)"
            throw error
        }
    }
    
    func signInWithGoogle() async throws {
        guard isFirebaseConfigured else {
            throw NSError(domain: "FirebaseManager", code: -2,
                          userInfo: [NSLocalizedDescriptionKey: "Firebase не сконфигурирован"])
        }
        
        guard let clientID = FirebaseApp.app()?.options.clientID else {
            throw NSError(domain: "FirebaseManager", code: -1,
                          userInfo: [NSLocalizedDescriptionKey: "Не удалось получить Client ID Firebase"])
        }
        
        let config = GIDConfiguration(clientID: clientID)
        GIDSignIn.sharedInstance.configuration = config
        
        guard let windowScene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
              let rootViewController = windowScene.windows.first?.rootViewController else {
            throw NSError(domain: "FirebaseManager", code: -3,
                          userInfo: [NSLocalizedDescriptionKey: "Не удалось получить rootViewController"])
        }
        
        do {
            let result = try await GIDSignIn.sharedInstance.signIn(withPresenting: rootViewController)
            let user = result.user
            
            guard let idToken = user.idToken?.tokenString else {
                throw NSError(domain: "FirebaseManager", code: -4,
                              userInfo: [NSLocalizedDescriptionKey: "Не удалось получить ID Token"])
            }
            
            let credential = GoogleAuthProvider.credential(
                withIDToken: idToken,
                accessToken: user.accessToken.tokenString
            )
            
            let authResult = try await auth.signIn(with: credential)
            
            await createOrUpdateProfileWithGoogle(user: user, firebaseUser: authResult.user)
        } catch {
            errorMessage = "Ошибка входа через Google: \(error.localizedDescription)"
            throw error
        }
    }
    
    func fetchUserProfile(userId: String) async {
        guard !userId.isEmpty else { return }
        
        isLoading = true
        defer { isLoading = false }
        
        do {
            let document = try await firestore
                .collection("users")
                .document(userId)
                .getDocument()
            
            if document.exists {
                let userProfile = try document.data(as: AppUser.self)
                self.userProfile = userProfile
            } else {
                await createDefaultProfile(for: userId)
            }
        } catch {
            errorMessage = "Ошибка загрузки профиля: \(error.localizedDescription)"
        }
    }
    
    private func createDefaultProfile(for userId: String) async {
        guard let authUser = auth.currentUser else { return }
        
        let newProfile = AppUser(
            uid: userId,
            email: authUser.email ?? "",
            name: authUser.displayName ?? authUser.email?.components(separatedBy: "@").first ?? "Пользователь"
        )
        
        do {
            try firestore
                .collection("users")
                .document(userId)
                .setData(from: newProfile)
            
            self.userProfile = newProfile
        } catch {
            errorMessage = "Ошибка создания профиля: \(error.localizedDescription)"
        }
    }
    
    private func createOrUpdateProfileWithGoogle(user: GIDGoogleUser, firebaseUser: FirebaseAuth.User) async {
        var profileImageUrl: String?
        if let imageURL = user.profile?.imageURL(withDimension: 200) {
            profileImageUrl = imageURL.absoluteString
        }
        
        let userName = user.profile?.name ?? firebaseUser.displayName ?? firebaseUser.email?.components(separatedBy: "@").first ?? "Пользователь"
        
        let newProfile = AppUser(
            uid: firebaseUser.uid,
            email: firebaseUser.email ?? user.profile?.email ?? "",
            name: userName,
            profileImageUrl: profileImageUrl
        )
        
        do {
            try firestore
                .collection("users")
                .document(firebaseUser.uid)
                .setData(from: newProfile, merge: true)
            
            self.userProfile = newProfile
        } catch {
            errorMessage = "Ошибка создания профиля Google: \(error.localizedDescription)"
        }
    }
    
    func updateUserProfile(_ profile: AppUser) async throws {
        guard let userId = currentUser?.uid else {
            throw NSError(domain: "FirebaseManager", code: -1,
                          userInfo: [NSLocalizedDescriptionKey: "Пользователь не авторизован"])
        }
        
        guard isFirebaseConfigured else {
            throw NSError(domain: "FirebaseManager", code: -2,
                          userInfo: [NSLocalizedDescriptionKey: "Firebase не сконфигурирован"])
        }
        
        isLoading = true
        defer { isLoading = false }
        
        do {
            try firestore
                .collection("users")
                .document(userId)
                .setData(from: profile, merge: true)
            
            self.userProfile = profile
        } catch {
            errorMessage = "Ошибка обновления профиля: \(error.localizedDescription)"
            throw error
        }
    }
    
    func updateUserProfileWithImage(_ profile: AppUser, image: UIImage) async throws {
        guard let userId = currentUser?.uid else {
            throw NSError(domain: "FirebaseManager", code: -1,
                          userInfo: [NSLocalizedDescriptionKey: "Пользователь не авторизован"])
        }
        
        guard isFirebaseConfigured else {
            throw NSError(domain: "FirebaseManager", code: -2,
                          userInfo: [NSLocalizedDescriptionKey: "Firebase не сконфигурирован"])
        }
        
        isLoading = true
        defer { isLoading = false }
        
        do {
            let imageUrl = try await uploadProfileImage(image, userId: userId)
            
            var updatedProfile = profile
            updatedProfile.profileImageUrl = imageUrl
            updatedProfile.updatedAt = Date()
            
            try firestore
                .collection("users")
                .document(userId)
                .setData(from: updatedProfile, merge: true)
            
            self.userProfile = updatedProfile
        } catch {
            errorMessage = "Ошибка обновления профиля с изображением: \(error.localizedDescription)"
            throw error
        }
    }
    
    private func uploadProfileImage(_ image: UIImage, userId: String) async throws -> String {
        guard let imageData = image.jpegData(compressionQuality: 0.8) else {
            throw NSError(domain: "FirebaseManager", code: -3,
                          userInfo: [NSLocalizedDescriptionKey: "Не удалось преобразовать изображение"])
        }
        
        let fileName = "profile_\(userId)_\(Date().timeIntervalSince1970).jpg"
        let storageRef = storage.reference().child("profile_images/\(fileName)")
        
        let metadata = StorageMetadata()
        metadata.contentType = "image/jpeg"
        
        do {
            _ = try await storageRef.putDataAsync(imageData, metadata: metadata)
            let downloadURL = try await storageRef.downloadURL()
            return downloadURL.absoluteString
        } catch {
            throw error
        }
    }
    
    func deleteProfileImage() async throws {
        guard let userId = currentUser?.uid else {
            throw NSError(domain: "FirebaseManager", code: -1,
                          userInfo: [NSLocalizedDescriptionKey: "Пользователь не авторизован"])
        }
        
        guard isFirebaseConfigured else {
            throw NSError(domain: "FirebaseManager", code: -2,
                          userInfo: [NSLocalizedDescriptionKey: "Firebase не сконфигурирован"])
        }
        
        isLoading = true
        defer { isLoading = false }
        
        do {
            try await firestore
                .collection("users")
                .document(userId)
                .updateData([
                    "profileImageUrl": FieldValue.delete(),
                    "updatedAt": Timestamp(date: Date())
                ])
            
            if var profile = userProfile {
                profile.profileImageUrl = nil
                profile.updatedAt = Date()
                self.userProfile = profile
            }
        } catch {
            errorMessage = "Ошибка удаления изображения: \(error.localizedDescription)"
            throw error
        }
    }
    
    func clearError() {
        errorMessage = nil
    }
    
    func refreshUserProfile() async {
        guard let userId = currentUser?.uid else { return }
        await fetchUserProfile(userId: userId)
    }
    
    func checkUserExists(email: String) async -> Bool {
        do {
            let methods = try await auth.fetchSignInMethods(forEmail: email)
            return !methods.isEmpty
        } catch {
            return false
        }
    }
    
    func updateUserDisplayName(_ name: String) async throws {
        guard let user = auth.currentUser else {
            throw NSError(domain: "FirebaseManager", code: -1,
                          userInfo: [NSLocalizedDescriptionKey: "Пользователь не авторизован"])
        }
        
        let changeRequest = user.createProfileChangeRequest()
        changeRequest.displayName = name
        
        try await changeRequest.commitChanges()
    }
    
    func validateEmail(_ email: String) -> Bool {
        let emailRegex = "[A-Z0-9a-z._%+-]+@[A-Za-z0-9.-]+\\.[A-Za-z]{2,64}"
        let emailPredicate = NSPredicate(format: "SELF MATCHES %@", emailRegex)
        return emailPredicate.evaluate(with: email)
    }
    
    func validatePassword(_ password: String) -> Bool {
        let passwordRegex = "^(?=.*[A-Za-z])(?=.*\\d)[A-Za-z\\d]{8,}$"
        let passwordPredicate = NSPredicate(format: "SELF MATCHES %@", passwordRegex)
        return passwordPredicate.evaluate(with: password)
    }
}
