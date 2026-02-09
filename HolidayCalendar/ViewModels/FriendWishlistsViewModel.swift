import Foundation

@MainActor
class FriendWishlistsViewModel: ObservableObject {
    @Published var friend: Friend
    @Published var friendWishlists: [Wishlist] = []
    @Published var isLoading = false
    @Published var error: AppError?
    
    private let wishlistRepository: WishlistRepositoryProtocol
    private let friendRepository: FriendRepositoryProtocol
    private let authRepository: AuthenticationRepositoryProtocol
    
    init(
        friend: Friend,
        wishlistRepository: WishlistRepositoryProtocol,
        friendRepository: FriendRepositoryProtocol,
        authRepository: AuthenticationRepositoryProtocol
    ) {
        self.friend = friend
        self.wishlistRepository = wishlistRepository
        self.friendRepository = friendRepository
        self.authRepository = authRepository
    }
    
    var friendName: String {
        friend.name
    }
    
    var friendInitials: String {
        friend.initials
    }
    
    var friendEmail: String? {
        friend.email
    }
    
    var isFriendRegistered: Bool {
        friend.friendUserId != nil
    }
    
    var formattedBirthDate: String {
        friend.formattedBirthDate
    }
    
    var daysUntilBirthday: Int {
        friend.daysUntilBirthday
    }
    
    var isBirthdayToday: Bool {
        friend.isBirthdayToday
    }
    
    var zodiacSign: String {
        friend.zodiacSign
    }
    
    func loadFriendWishlists(forceRefresh: Bool = false) async {
        guard let friendId = friend.friendUserId else { return }
        
        isLoading = true
        error = nil
        
        defer { isLoading = false }
        
        do {
            let wishlists = try await wishlistRepository.fetchWishlistsByUserId(friendId)
            self.friendWishlists = wishlists.filter { $0.privacy == .friendsOnly && $0.isActive }
        } catch {
            self.error = error as? AppError ?? AppError.repositoryError(.operationFailed, underlyingError: error)
        }
    }
}
