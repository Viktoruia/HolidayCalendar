import Foundation

@MainActor
class WishlistDetailViewModel: ObservableObject {
    @Published var wishlist: Wishlist
    @Published var wishItems: [WishItem] = []
    @Published var isLoading = false
    @Published var error: AppError?
    @Published var ownerName: String?
    
    private let wishlistRepository: WishlistRepositoryProtocol
    private let friendRepository: FriendRepositoryProtocol
    private let authRepository: AuthenticationRepositoryProtocol
    
    var isMyWishlist: Bool {
        authRepository.currentUserId == wishlist.userId
    }
    
    var availableItems: [WishItem] {
        wishItems.filter { !$0.isReserved && !$0.isGifted && !$0.isArchived }
    }
    
    var reservedItems: [WishItem] {
        wishItems.filter { $0.isReserved && !$0.isGifted && !$0.isArchived }
    }
    
    var giftedItems: [WishItem] {
        wishItems.filter { $0.isGifted }
    }
    
    init(
        wishlist: Wishlist,
        wishlistRepository: WishlistRepositoryProtocol,
        friendRepository: FriendRepositoryProtocol,
        authRepository: AuthenticationRepositoryProtocol
    ) {
        self.wishlist = wishlist
        self.wishlistRepository = wishlistRepository
        self.friendRepository = friendRepository
        self.authRepository = authRepository
    }
    
    func loadItems() async {
        guard let wishlistId = wishlist.id else { return }
        
        await executeWithLoading {
            do {
                self.wishItems = try await self.wishlistRepository.fetchWishItems(wishlistId: wishlistId)
            } catch {
                self.handleError(error)
            }
        }
    }
    
    func loadOwnerInfo() async {
        guard wishlist.userId != authRepository.currentUserId else {
            ownerName = "Мой вишлист"
            return
        }
        
        do {
            if let user = try await friendRepository.fetchUserProfile(userId: wishlist.userId) {
                ownerName = user.name
            }
        } catch {
            ownerName = "Друг"
        }
    }
    
    func reserveItem(_ item: WishItem, message: String? = nil) async {
        guard let userId = authRepository.currentUserId,
              let userName = authRepository.currentUser?.displayName else { return }
        
        do {
            try await wishlistRepository.reserveWishItem(item, userId: userId, userName: userName)
            await loadItems()
        } catch {
            handleError(error)
        }
    }
    
    func markAsGifted(_ item: WishItem) async {
        do {
            try await wishlistRepository.markAsGifted(item)
            await loadItems()
        } catch {
            handleError(error)
        }
    }
    
    func deleteItem(_ item: WishItem) async {
        do {
            try await wishlistRepository.deleteWishItem(item)
            await loadItems()
        } catch {
            handleError(error)
        }
    }
    
    func archiveItem(_ item: WishItem) async {
        do {
            try await wishlistRepository.archiveWishItem(item)
            await loadItems()
        } catch {
            handleError(error)
        }
    }
    
    func filteredItems(_ searchText: String) -> [WishItem] {
        if searchText.isEmpty {
            return wishItems
        } else {
            return wishItems.filter { item in
                item.title.localizedCaseInsensitiveContains(searchText) ||
                (item.description?.localizedCaseInsensitiveContains(searchText) ?? false)
            }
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
    
    func refreshWishlist() async {
        guard let wishlistId = wishlist.id else { return }
        
        do {
            if let updatedWishlist = try await wishlistRepository.fetchWishlistById(wishlistId) {
                self.wishlist = updatedWishlist
            }
        } catch {
            handleError(error)
        }
    }
}
