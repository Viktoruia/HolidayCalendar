import Foundation
import FirebaseCore
import FirebaseAuth
import FirebaseFirestore
import FirebaseStorage
import GoogleSignIn

class FirebaseAuthRepository: AuthenticationRepositoryProtocol {
    private let auth = Auth.auth()
    private let firestore = Firestore.firestore()
    private let storage = Storage.storage()
    
    var currentUser: User? {
        return auth.currentUser
    }
    
    var currentUserId: String? {
        return auth.currentUser?.uid
    }
    
    func signIn(email: String, password: String) async throws -> User {
        do {
            let result = try await auth.signIn(withEmail: email, password: password)
            return result.user
        } catch {
            throw AppError(from: error)
        }
    }
    
    func signUp(email: String, password: String, name: String) async throws -> User {
        do {
            let result = try await auth.createUser(withEmail: email, password: password)
            
            let changeRequest = result.user.createProfileChangeRequest()
            changeRequest.displayName = name
            try await changeRequest.commitChanges()
            
            let userDocument = AppUser(
                uid: result.user.uid,
                email: email,
                name: name
            )
            
            try await firestore
                .collection("users")
                .document(result.user.uid)
                .setData(from: userDocument)
            
            return result.user
        } catch {
            throw AppError(from: error)
        }
    }
    
    func signInWithGoogle() async throws -> User {
        guard let clientID = FirebaseApp.app()?.options.clientID else {
            throw AppError.authenticationError("Не удалось получить Firebase client ID")
        }
        
        let config = GIDConfiguration(clientID: clientID)
        GIDSignIn.sharedInstance.configuration = config
        
        guard let windowScene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
              let rootViewController = windowScene.windows.first?.rootViewController else {
            throw AppError.authenticationError("Не удалось получить корневой контроллер")
        }
        
        do {
            let result = try await GIDSignIn.sharedInstance.signIn(withPresenting: rootViewController)
            let user = result.user
            
            guard let idToken = user.idToken?.tokenString else {
                throw AppError.authenticationError("Не удалось получить ID token")
            }
            
            let credential = GoogleAuthProvider.credential(
                withIDToken: idToken,
                accessToken: user.accessToken.tokenString
            )
            
            let authResult = try await auth.signIn(with: credential)
            
            let userName = user.profile?.name ?? authResult.user.displayName ?? "User"
            let userEmail = authResult.user.email ?? user.profile?.email ?? ""
            
            let userDocument = AppUser(
                uid: authResult.user.uid,
                email: userEmail,
                name: userName,
                profileImageUrl: user.profile?.imageURL(withDimension: 200)?.absoluteString
            )
            
            try await firestore
                .collection("users")
                .document(authResult.user.uid)
                .setData(from: userDocument, merge: true)
            
            return authResult.user
        } catch {
            throw AppError.authenticationError("Ошибка входа через Google")
        }
    }
    
    func signOut() throws {
        if GIDSignIn.sharedInstance.currentUser != nil {
            GIDSignIn.sharedInstance.signOut()
        }
        
        do {
            try auth.signOut()
        } catch {
            throw AppError.authenticationError("Ошибка выхода из системы")
        }
    }
    
    func resetPassword(email: String) async throws {
        do {
            try await auth.sendPasswordReset(withEmail: email)
        } catch {
            throw AppError(from: error)
        }
    }
    
    func updateUserProfile(name: String, birthDate: Date?) async throws {
        guard let userId = currentUserId else {
            throw AppError.userNotAuthenticated
        }
        
        do {
            var data: [String: Any] = [
                "name": name,
                "updatedAt": Timestamp(date: Date())
            ]
            
            if let birthDate = birthDate {
                data["birthDate"] = Timestamp(date: birthDate)
            }
            
            try await firestore
                .collection("users")
                .document(userId)
                .updateData(data)
        } catch {
            throw AppError.repositoryError(.updateFailed, underlyingError: error)
        }
    }
    
    func uploadProfileImage(_ imageData: Data) async throws -> String {
        guard let userId = currentUserId else {
            throw AppError.userNotAuthenticated
        }
        
        do {
            let fileName = "profile_\(userId)_\(Date().timeIntervalSince1970).jpg"
            let storageRef = storage.reference().child("profile_images/\(fileName)")
            
            let metadata = StorageMetadata()
            metadata.contentType = "image/jpeg"
            
            _ = try await storageRef.putDataAsync(imageData, metadata: metadata)
            let downloadURL = try await storageRef.downloadURL()
            
            try await firestore
                .collection("users")
                .document(userId)
                .updateData([
                    "profileImageUrl": downloadURL.absoluteString,
                    "updatedAt": Timestamp(date: Date())
                ])
            
            return downloadURL.absoluteString
        } catch {
            throw AppError.repositoryError(.writeFailed, underlyingError: error)
        }
    }
    
    func deleteProfileImage() async throws {
        guard let userId = currentUserId else {
            throw AppError.userNotAuthenticated
        }
        
        do {
            try await firestore
                .collection("users")
                .document(userId)
                .updateData([
                    "profileImageUrl": FieldValue.delete(),
                    "updatedAt": Timestamp(date: Date())
                ])
        } catch {
            throw AppError.repositoryError(.updateFailed, underlyingError: error)
        }
    }
}
