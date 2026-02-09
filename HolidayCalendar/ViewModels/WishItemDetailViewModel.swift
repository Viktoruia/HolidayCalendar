import Foundation

@MainActor
class WishItemDetailViewModel: ObservableObject {
    @Published var isLoading = false
    @Published var error: AppError?
    @Published var ownerName: String?
    
    private let item: WishItem
    private let wishlistRepository: WishlistRepositoryProtocol
    private let friendRepository: FriendRepositoryProtocol
    private let authRepository: AuthenticationRepositoryProtocol
    
    var isMyWishlist: Bool {
        authRepository.currentUserId != nil
    }
    
    init(
        item: WishItem,
        wishlistRepository: WishlistRepositoryProtocol,
        friendRepository: FriendRepositoryProtocol,
        authRepository: AuthenticationRepositoryProtocol
    ) {
        self.item = item
        self.wishlistRepository = wishlistRepository
        self.friendRepository = friendRepository
        self.authRepository = authRepository
    }
    
    func loadOwnerInfo() async {
        ownerName = "Владелец"
    }
    
    func markAsGifted() async {
        do {
            try await wishlistRepository.markAsGifted(item)
        } catch {
            handleError(error)
        }
    }
    
    func deleteItem() async throws {
        do {
            try await wishlistRepository.deleteWishItem(item)
        } catch {
            handleError(error)
            throw error
        }
    }
    
    private func handleError(_ error: Error) {
        if let appError = error as? AppError {
            self.error = appError
        } else {
            self.error = AppError.repositoryError(.operationFailed, underlyingError: error)
        }
    }
}
