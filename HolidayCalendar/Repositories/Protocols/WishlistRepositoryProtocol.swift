
import Foundation

protocol WishlistRepositoryProtocol {

    func fetchWishlistsByUserId(_ userId: String) async throws -> [Wishlist]
    func fetchFriendsWishlists(friendIds: [String]) async throws -> [Wishlist]
    func fetchWishlistById(_ id: String) async throws -> Wishlist?
    func fetchDeletedWishlists(userId: String) async throws -> [Wishlist]
    func createWishlist(_ wishlist: Wishlist) async throws -> String
    func updateWishlist(_ wishlist: Wishlist) async throws
    func deleteWishlist(_ wishlist: Wishlist) async throws
    func deleteWishlistPermanently(_ wishlist: Wishlist) async throws
    func restoreWishlist(_ wishlist: Wishlist) async throws
    

    func fetchWishItems(wishlistId: String) async throws -> [WishItem]
    func fetchReservedItems(userId: String) async throws -> [WishItem]
    func createWishItem(_ item: WishItem) async throws -> String
    func updateWishItem(_ item: WishItem) async throws
    func deleteWishItem(_ item: WishItem) async throws
    func archiveWishItem(_ item: WishItem) async throws
    func reserveWishItem(_ item: WishItem, userId: String, userName: String) async throws
    func unreserveWishItem(_ item: WishItem) async throws

    func markAsGifted(_ item: WishItem) async throws
    

    func fetchWishlistOwnerInfo(userId: String) async throws -> AppUser?
}
