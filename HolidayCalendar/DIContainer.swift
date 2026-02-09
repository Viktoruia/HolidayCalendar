import Foundation
import FirebaseAuth

@MainActor
class DIContainer: ObservableObject {
    static let shared = DIContainer()
    
    @Published var isUserAuthenticated: Bool = false
    @Published var currentUserId: String?
    
    private init() {
        setupAuthListener()
    }
    
    private lazy var _authRepository: AuthenticationRepositoryProtocol = {
        FirebaseAuthRepository()
    }()
    
    private lazy var _wishlistRepository: WishlistRepositoryProtocol = {
        FirestoreWishlistRepository()
    }()
    
    private lazy var _friendRepository: FriendRepositoryProtocol = {
        FirestoreFriendRepository()
    }()
    
    var authRepository: AuthenticationRepositoryProtocol { _authRepository }
    var wishlistRepository: WishlistRepositoryProtocol { _wishlistRepository }
    var friendRepository: FriendRepositoryProtocol { _friendRepository }
    
    private func setupAuthListener() {
        checkAuthState()
        
        let _ = Auth.auth().addStateDidChangeListener { [weak self] _, user in
            DispatchQueue.main.async {
                self?.checkAuthState()
            }
        }
    }
    
    private func checkAuthState() {
        if let user = Auth.auth().currentUser {
            self.isUserAuthenticated = true
            self.currentUserId = user.uid
        } else {
            self.isUserAuthenticated = false
            self.currentUserId = nil
        }
    }
    
    func makeAuthenticationViewModel() -> AuthenticationViewModel {
        AuthenticationViewModel(
            authenticationRepository: authRepository
        )
    }
    
    func makeFriendViewModel() -> FriendViewModel {
        FriendViewModel(
            friendRepository: friendRepository,
            authRepository: authRepository
        )
    }
    
    func makeWishlistViewModel() -> WishlistViewModel {
        WishlistViewModel(
            wishlistRepository: wishlistRepository,
            friendRepository: friendRepository,
            authRepository: authRepository
        )
    }
    
    func makeProfileViewModel() -> ProfileViewModel {
        ProfileViewModel(
            authRepository: authRepository,
            friendRepository: friendRepository
        )
    }
    
    func makeAddWishItemViewModel(wishlistId: String) -> AddWishItemViewModel {
        AddWishItemViewModel(
            wishlistId: wishlistId,
            wishlistRepository: wishlistRepository
        )
    }
    
    func makeEditWishItemViewModel(wishItem: WishItem) -> EditWishItemViewModel {
        EditWishItemViewModel(
            wishItem: wishItem,
            wishlistRepository: wishlistRepository
        )
    }
    
    func makeWishlistDetailViewModel(wishlist: Wishlist) -> WishlistDetailViewModel {
        WishlistDetailViewModel(
            wishlist: wishlist,
            wishlistRepository: wishlistRepository,
            friendRepository: friendRepository,
            authRepository: authRepository
        )
    }
    
    func makeFriendWishlistsViewModel(friend: Friend) -> FriendWishlistsViewModel {
        FriendWishlistsViewModel(
            friend: friend,
            wishlistRepository: wishlistRepository,
            friendRepository: friendRepository,
            authRepository: authRepository
        )
    }
    
    func makeEditWishlistViewModel(wishlist: Wishlist) -> EditWishlistViewModel {
        EditWishlistViewModel(
            wishlist: wishlist,
            wishlistRepository: wishlistRepository
        )
    }
}
