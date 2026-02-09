import Foundation
import FirebaseAuth

protocol AuthenticationRepositoryProtocol {
    var currentUser: User? { get }
    var currentUserId: String? { get }
    
    func signIn(email: String, password: String) async throws -> User
    func signUp(email: String, password: String, name: String) async throws -> User
    func signInWithGoogle() async throws -> User
    func signOut() throws
    func resetPassword(email: String) async throws
    func updateUserProfile(name: String, birthDate: Date?) async throws
    func uploadProfileImage(_ imageData: Data) async throws -> String
    func deleteProfileImage() async throws
}
