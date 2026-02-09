import Foundation

@MainActor
class EditWishItemViewModel: ObservableObject {
    @Published var isLoading = false
    @Published var errorMessage: String?
    
    private let wishItem: WishItem
    private let wishlistRepository: WishlistRepositoryProtocol
    
    init(wishItem: WishItem, wishlistRepository: WishlistRepositoryProtocol) {
        self.wishItem = wishItem
        self.wishlistRepository = wishlistRepository
    }
    
    func updateItem(title: String, description: String?, link: String?, priority: WishItem.Priority) async {
        guard !title.isEmpty else {
            errorMessage = "Введите название товара"
            return
        }
        
        isLoading = true
        errorMessage = nil
        
        do {
            var updatedItem = wishItem
            updatedItem.title = title
            updatedItem.description = description
            updatedItem.link = link
            updatedItem.priority = priority
            
            try await wishlistRepository.updateWishItem(updatedItem)
        } catch {
            errorMessage = error.localizedDescription
        }
        
        isLoading = false
    }
    
    func deleteItem() async {
        isLoading = true
        errorMessage = nil
        
        do {
            try await wishlistRepository.deleteWishItem(wishItem)
        } catch {
            errorMessage = error.localizedDescription
        }
        
        isLoading = false
    }
    
    func archiveItem() async {
        isLoading = true
        errorMessage = nil
        
        do {
            try await wishlistRepository.archiveWishItem(wishItem)
        } catch {
            errorMessage = error.localizedDescription
        }
        
        isLoading = false
    }
}
