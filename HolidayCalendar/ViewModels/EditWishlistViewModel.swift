import Foundation

@MainActor
class EditWishlistViewModel: ObservableObject {
    @Published var isLoading = false
    @Published var error: AppError?
    
    private let wishlist: Wishlist
    private let wishlistRepository: WishlistRepositoryProtocol
    
    init(wishlist: Wishlist, wishlistRepository: WishlistRepositoryProtocol) {
        self.wishlist = wishlist
        self.wishlistRepository = wishlistRepository
    }
    
    func updateWishlist(
        title: String,
        description: String?,
        theme: Wishlist.WishlistTheme,
        privacy: Wishlist.WishlistPrivacy
    ) async throws {
        guard !title.isEmpty else {
            throw AppError.validationError("Название не может быть пустым")
        }
        
        isLoading = true
        error = nil
        
        defer { isLoading = false }
        
        do {
            var updatedWishlist = wishlist
            updatedWishlist.title = title
            updatedWishlist.description = description
            updatedWishlist.theme = theme
            updatedWishlist.privacy = privacy
            updatedWishlist.updatedAt = Date()
            
            try await wishlistRepository.updateWishlist(updatedWishlist)
            
        } catch {
            self.error = error as? AppError ?? AppError.repositoryError(.operationFailed, underlyingError: error)
            throw error
        }
    }
    
    func deleteWishlist() async throws {
        isLoading = true
        error = nil
        
        defer { isLoading = false }
        
        do {
            try await wishlistRepository.deleteWishlist(wishlist)
        } catch {
            self.error = error as? AppError ?? AppError.repositoryError(.operationFailed, underlyingError: error)
            throw error
        }
    }
    
    func deleteWishlistPermanently() async throws {
        isLoading = true
        error = nil
        
        defer { isLoading = false }
        
        do {
            try await wishlistRepository.deleteWishlistPermanently(wishlist)
        } catch {
            self.error = error as? AppError ?? AppError.repositoryError(.operationFailed, underlyingError: error)
            throw error
        }
    }
    
    func restoreWishlist() async throws {
        isLoading = true
        error = nil
        
        defer { isLoading = false }
        
        do {
            try await wishlistRepository.restoreWishlist(wishlist)
        } catch {
            self.error = error as? AppError ?? AppError.repositoryError(.operationFailed, underlyingError: error)
            throw error
        }
    }
}
