import Foundation

@MainActor
class AddWishItemViewModel: ObservableObject {
    @Published var isLoading = false
    @Published var errorMessage: String?
    
    private let wishlistId: String
    private let wishlistRepository: WishlistRepositoryProtocol
    
    init(wishlistId: String, wishlistRepository: WishlistRepositoryProtocol) {
        self.wishlistId = wishlistId
        self.wishlistRepository = wishlistRepository
    }
    
    func addItem(title: String, description: String?, link: String?, priority: WishItem.Priority) async {
        guard !title.isEmpty else {
            errorMessage = "Введите название товара"
            return
        }
        
        isLoading = true
        errorMessage = nil
        
        do {
            try await wishlistRepository.createWishItem(
                WishItem(
                    wishlistId: wishlistId,
                    title: title,
                    description: description,
                    link: link,
                    priority: priority
                )
            )
        } catch {
            errorMessage = error.localizedDescription
        }
        
        isLoading = false
    }
}
