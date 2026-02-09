import Foundation
import UIKit
import FirebaseAuth

@MainActor
class ProfileViewModel: ObservableObject {
    @Published var userProfile: AppUser?
    @Published var isLoading = false
    @Published var error: AppError?
    
    private let authRepository: AuthenticationRepositoryProtocol
    private let friendRepository: FriendRepositoryProtocol
    
    init(
        authRepository: AuthenticationRepositoryProtocol,
        friendRepository: FriendRepositoryProtocol
    ) {
        self.authRepository = authRepository
        self.friendRepository = friendRepository
    }
    
    var currentUserId: String? {
        authRepository.currentUserId
    }
    
    var currentUserEmail: String? {
        authRepository.currentUser?.email
    }
    
    var currentUserName: String? {
        authRepository.currentUser?.displayName ?? userProfile?.name
    }
    
    func loadUserProfile() async {
        guard let userId = currentUserId else {
            error = AppError.userNotAuthenticated
            return
        }
        
        await executeWithLoading {
            do {
                let profile = try await self.friendRepository.fetchUserProfile(userId: userId)
                if let profile = profile {
                    self.userProfile = profile
                } else {
                    await self.createUserProfile(userId: userId)
                }
            } catch {
                self.handleError(error)
            }
        }
    }
    
    private func createUserProfile(userId: String) async {
        guard let currentUser = authRepository.currentUser else { return }
        
        let newProfile = AppUser(
            uid: userId,
            email: currentUser.email ?? "",
            name: currentUser.displayName ?? "Пользователь"
        )
        
        do {
            try await friendRepository.updateUserProfile(newProfile)
            self.userProfile = newProfile
        } catch {
            self.handleError(error)
        }
    }
    
    func updateProfile(name: String, birthDate: Date?) async throws {
        guard let userId = currentUserId else {
            throw AppError.userNotAuthenticated
        }
        
        guard !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            throw AppError.validationError("Имя не может быть пустым")
        }
        
        do {
            try await authRepository.updateUserProfile(name: name, birthDate: birthDate)
            await loadUserProfile()
        } catch {
            handleError(error)
            throw error
        }
    }
    
    func uploadProfileImage(_ image: UIImage) async throws {
        guard let imageData = image.jpegData(compressionQuality: 0.8) else {
            throw AppError.validationError("Не удалось обработать изображение")
        }
        
        do {
            let imageUrl = try await authRepository.uploadProfileImage(imageData)
            
            if var userProfile = self.userProfile {
                userProfile.profileImageUrl = imageUrl
                try await friendRepository.updateUserProfile(userProfile)
                self.userProfile = userProfile
            }
        } catch {
            handleError(error)
            throw error
        }
    }
    
    func deleteProfileImage() async throws {
        do {
            try await authRepository.deleteProfileImage()
            
            if var userProfile = self.userProfile {
                userProfile.profileImageUrl = nil
                try await friendRepository.updateUserProfile(userProfile)
                self.userProfile = userProfile
            }
        } catch {
            handleError(error)
            throw error
        }
    }
    
    func signOut() throws {
        do {
            try authRepository.signOut()
            self.userProfile = nil
            self.error = nil
        } catch {
            handleError(error)
            throw error
        }
    }
    
    private func executeWithLoading(_ operation: @escaping () async -> Void) async {
        isLoading = true
        error = nil
        defer { isLoading = false }
        await operation()
    }
    
    private func handleError(_ error: Error) {
        if let appError = error as? AppError {
            self.error = appError
        } else {
            self.error = AppError.repositoryError(.operationFailed, underlyingError: error)
        }
    }
    
    var isUserLoggedIn: Bool {
        currentUserId != nil
    }
    
    var userInitials: String {
        userProfile?.initials ?? "??"
    }
    
    var formattedBirthDate: String? {
        userProfile?.formattedBirthDate
    }
    
    var daysUntilBirthday: Int? {
        userProfile?.daysUntilBirthday
    }
    
    var isBirthdayToday: Bool {
        userProfile?.isBirthdayToday ?? false
    }
    
    var age: Int? {
        userProfile?.age
    }
}
