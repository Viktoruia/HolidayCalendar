import Foundation
import Combine

@MainActor
class WishlistViewModel: ObservableObject {
    @Published var myWishlists: [Wishlist] = []
    @Published var friendsWishlists: [Wishlist] = []
    @Published var visibleWishlists: [Wishlist] = []
    @Published var wishItems: [WishItem] = []
    @Published var reservedItems: [WishItem] = []
    @Published var isLoading = false
    @Published var error: AppError?
    
    private let wishlistRepository: WishlistRepositoryProtocol
    private let friendRepository: FriendRepositoryProtocol
    private let authRepository: AuthenticationRepositoryProtocol
    
    init(
        wishlistRepository: WishlistRepositoryProtocol,
        friendRepository: FriendRepositoryProtocol,
        authRepository: AuthenticationRepositoryProtocol
    ) {
        self.wishlistRepository = wishlistRepository
        self.friendRepository = friendRepository
        self.authRepository = authRepository
    }
    
    var currentUserId: String? {
        authRepository.currentUserId
    }
    
    var isUserLoggedIn: Bool {
        authRepository.currentUserId != nil
    }
    
    func loadMyWishlists() async {
        guard let userId = currentUserId else {
            error = AppError.userNotAuthenticated
            return
        }
        
        await executeWithLoading {
            do {
                self.myWishlists = try await self.wishlistRepository.fetchWishlistsByUserId(userId)
                await self.loadVisibleWishlists()
            } catch {
                self.handleError(error)
            }
        }
    }
    
    func loadVisibleWishlists() async {
        guard let userId = currentUserId else {
            error = AppError.userNotAuthenticated
            return
        }
        
        do {
            let friends = try await friendRepository.fetchFriends(userId: userId)
            let friendIds = friends.compactMap { $0.friendUserId }.filter { $0 != userId }
            
            if !friendIds.isEmpty {
                self.friendsWishlists = try await wishlistRepository.fetchFriendsWishlists(friendIds: friendIds)
            }
            
            let allWishlists = (myWishlists + friendsWishlists)
                .filter { canViewWishlist($0) }
            
            self.visibleWishlists = Array(Set(allWishlists)).sorted { $0.updatedAt > $1.updatedAt }
            
        } catch {
            handleError(error)
        }
    }
    
    func createWishlist(
        title: String,
        theme: Wishlist.WishlistTheme,
        privacy: Wishlist.WishlistPrivacy,
        description: String?
    ) async throws -> String {
        guard let userId = currentUserId else {
            throw AppError.userNotAuthenticated
        }
        
        let wishlist = Wishlist(
            userId: userId,
            title: title,
            theme: theme,
            privacy: privacy,
            description: description
        )
        
        do {
            let wishlistId = try await wishlistRepository.createWishlist(wishlist)
            await loadMyWishlists()
            return wishlistId
        } catch {
            handleError(error)
            throw error
        }
    }
    
    func updateWishlist(_ wishlist: Wishlist) async throws {
        isLoading = true
        error = nil
        defer { isLoading = false }
        
        do {
            try await wishlistRepository.updateWishlist(wishlist)
            await loadMyWishlists()
            await loadVisibleWishlists()
        } catch {
            handleError(error)
            throw error
        }
    }
    
    func deleteWishlist(_ wishlist: Wishlist) async throws {
        isLoading = true
        error = nil
        defer { isLoading = false }
        
        do {
            try await wishlistRepository.deleteWishlist(wishlist)
            await loadMyWishlists()
            await loadVisibleWishlists()
        } catch {
            handleError(error)
            throw error
        }
    }
    
    func deleteWishlistPermanently(_ wishlist: Wishlist) async throws {
        isLoading = true
        error = nil
        defer { isLoading = false }
        
        do {
            try await wishlistRepository.deleteWishlistPermanently(wishlist)
            await loadMyWishlists()
            await loadVisibleWishlists()
        } catch {
            handleError(error)
            throw error
        }
    }
    
    func restoreWishlist(_ wishlist: Wishlist) async throws {
        isLoading = true
        error = nil
        defer { isLoading = false }
        
        do {
            try await wishlistRepository.restoreWishlist(wishlist)
            await loadMyWishlists()
            await loadVisibleWishlists()
        } catch {
            handleError(error)
            throw error
        }
    }
    
    func fetchDeletedWishlists() async throws -> [Wishlist] {
        guard let userId = currentUserId else {
            throw AppError.userNotAuthenticated
        }
        
        isLoading = true
        error = nil
        defer { isLoading = false }
        
        do {
            return try await wishlistRepository.fetchDeletedWishlists(userId: userId)
        } catch {
            handleError(error)
            throw error
        }
    }
    
    func loadWishItems(wishlistId: String) async {
        guard !wishlistId.isEmpty else { return }
        
        await executeWithLoading {
            do {
                self.wishItems = try await self.wishlistRepository.fetchWishItems(wishlistId: wishlistId)
            } catch {
                self.handleError(error)
            }
        }
    }
    
    func createWishItem(
        wishlistId: String,
        title: String,
        description: String?,
        link: String?,
        priority: WishItem.Priority
    ) async throws {
        let item = WishItem(
            wishlistId: wishlistId,
            title: title,
            description: description,
            link: link,
            priority: priority
        )
        
        do {
            _ = try await wishlistRepository.createWishItem(item)
            await loadWishItems(wishlistId: wishlistId)
        } catch {
            handleError(error)
            throw error
        }
    }
    
    func updateWishItem(_ item: WishItem) async throws {
        isLoading = true
        error = nil
        defer { isLoading = false }
        
        do {
            try await wishlistRepository.updateWishItem(item)
            await loadWishItems(wishlistId: item.wishlistId)
        } catch {
            handleError(error)
            throw error
        }
    }
    
    func deleteWishItem(_ item: WishItem) async throws {
        isLoading = true
        error = nil
        defer { isLoading = false }
        
        do {
            try await wishlistRepository.deleteWishItem(item)
            await loadWishItems(wishlistId: item.wishlistId)
        } catch {
            handleError(error)
            throw error
        }
    }
    
    func archiveWishItem(_ item: WishItem) async throws {
        isLoading = true
        error = nil
        defer { isLoading = false }
        
        do {
            try await wishlistRepository.archiveWishItem(item)
            await loadWishItems(wishlistId: item.wishlistId)
        } catch {
            handleError(error)
            throw error
        }
    }
    
    func reserveWishItem(_ item: WishItem, message: String? = nil) async throws {
        guard let userId = currentUserId,
              let userName = authRepository.currentUser?.displayName ?? authRepository.currentUser?.email else {
            throw AppError.userNotAuthenticated
        }
        
        isLoading = true
        error = nil
        defer { isLoading = false }
        
        do {
            try await wishlistRepository.reserveWishItem(item, userId: userId, userName: userName)
            await loadWishItems(wishlistId: item.wishlistId)
            await loadMyReservedItems()
        } catch {
            handleError(error)
            throw error
        }
    }
    
    func unreserveWishItem(_ item: WishItem) async throws {
        isLoading = true
        error = nil
        defer { isLoading = false }
        
        do {
            try await wishlistRepository.unreserveWishItem(item)
            await loadWishItems(wishlistId: item.wishlistId)
            await loadMyReservedItems()
        } catch {
            handleError(error)
            throw error
        }
    }
    
    func markAsGifted(_ item: WishItem) async throws {
        isLoading = true
        error = nil
        defer { isLoading = false }
        
        do {
            try await wishlistRepository.markAsGifted(item)
            await loadWishItems(wishlistId: item.wishlistId)
        } catch {
            handleError(error)
            throw error
        }
    }
    
    func loadMyReservedItems() async {
        guard let userId = currentUserId else { return }
        
        do {
            self.reservedItems = try await wishlistRepository.fetchReservedItems(userId: userId)
        } catch {
            handleError(error)
        }
    }
    
    var myReservedItemsCount: Int {
        reservedItems.count
    }
    
    private func canViewWishlist(_ wishlist: Wishlist) -> Bool {
        guard let userId = currentUserId else { return false }
        
        if wishlist.userId == userId {
            return true
        }
        
        if wishlist.privacy == .private {
            return false
        }
        
        return wishlist.isActive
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
}
