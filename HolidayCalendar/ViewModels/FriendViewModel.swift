import Foundation
import Combine

@MainActor
class FriendViewModel: ObservableObject {
    @Published var friends: [Friend] = []
    @Published var searchResults: [AppUser] = []
    @Published var foundUser: AppUser?
    @Published var isLoading = false
    @Published var error: AppError?
    @Published var refreshTrigger = false
    
    private var cancellables = Set<AnyCancellable>()
    
    private let friendRepository: FriendRepositoryProtocol
    private let authRepository: AuthenticationRepositoryProtocol
    
    init(
        friendRepository: FriendRepositoryProtocol,
        authRepository: AuthenticationRepositoryProtocol
    ) {
        self.friendRepository = friendRepository
        self.authRepository = authRepository
        setupSubscriptions()
    }
    
    var currentUserId: String? {
        authRepository.currentUserId
    }
    
    func loadFriends() async {
        guard let userId = currentUserId else {
            error = AppError.userNotAuthenticated
            return
        }
        
        await executeWithLoading {
            do {
                self.friends = try await self.friendRepository.fetchFriends(userId: userId)
                self.refreshTrigger.toggle()
            } catch {
                self.handleError(error)
            }
        }
    }
    
    func addFriend(
        name: String,
        birthDate: Date,
        category: Friend.FriendCategory = .friends,
        email: String? = nil
    ) async throws {
        guard let userId = currentUserId else {
            throw AppError.userNotAuthenticated
        }
        
        let friend = Friend(
            userId: userId,
            name: name,
            birthDate: birthDate,
            category: category,
            email: email
        )
        
        do {
            _ = try await friendRepository.addFriend(friend)
            await loadFriends()
        } catch {
            handleError(error)
            throw error
        }
    }
    
    func addFriendByEmail(
        email: String,
        name: String,
        birthDate: Date,
        category: Friend.FriendCategory = .friends
    ) async throws {
        guard let userId = currentUserId else {
            throw AppError.userNotAuthenticated
        }
        
        isLoading = true
        error = nil
        
        do {
            _ = try await self.friendRepository.addFriendByEmail(
                email: email,
                name: name,
                birthDate: birthDate,
                userId: userId
            )
            
            await self.loadFriends()
            
        } catch {
            self.handleError(error)
            throw error
        }
        
        isLoading = false
    }
    
    func updateFriend(_ friend: Friend) async throws {
        try await friendRepository.updateFriend(friend)
        await loadFriends()
    }
    
    func deleteFriend(_ friend: Friend) async {
        do {
            try await friendRepository.deleteFriend(friend)
            await loadFriends()
        } catch {
            handleError(error)
        }
    }
    
    func searchUserByEmail(_ email: String) async throws -> AppUser? {
        guard !email.isEmpty else {
            throw AppError.validationError("Email обязателен")
        }
        
        let normalizedEmail = email.lowercased().trimmingCharacters(in: .whitespacesAndNewlines)
        
        isLoading = true
        error = nil
        
        defer { isLoading = false }
        
        do {
            let user = try await friendRepository.searchUserByEmail(normalizedEmail)
            self.foundUser = user
            return user
        } catch {
            handleError(error)
            throw error
        }
    }
    
    func searchUsersByName(_ name: String) async throws -> [AppUser] {
        guard !name.isEmpty else { return [] }
        
        await executeWithLoading {
            do {
                let users = try await self.friendRepository.searchUsersByName(name)
                self.searchResults = users
            } catch {
                self.handleError(error)
                throw error
            }
        }
        
        return searchResults
    }
    
    private func setupSubscriptions() {
        $friends
            .sink { [weak self] _ in
                self?.objectWillChange.send()
            }
            .store(in: &cancellables)
    }
    
    private func executeWithLoading(_ operation: @escaping () async throws -> Void) async {
        isLoading = true
        error = nil
        
        defer { isLoading = false }
        
        do {
            try await operation()
        } catch {
            handleError(error)
        }
    }
    
    private func handleError(_ error: Error) {
        if let appError = error as? AppError {
            self.error = appError
        } else {
            self.error = AppError.repositoryError(.operationFailed, underlyingError: error)
        }
    }
    
    var upcomingBirthdays: [Friend] {
        let today = Date()
        let calendar = Calendar.current
        
        return friends.filter { friend in
            let daysUntil = friend.daysUntilBirthday
            return daysUntil <= 30 && daysUntil >= 0
        }.sorted { $0.daysUntilBirthday < $1.daysUntilBirthday }
    }
    
    var birthdaysToday: [Friend] {
        return friends.filter { $0.isBirthdayToday }
    }
    
    var totalFriendsCount: Int {
        friends.count
    }
}
