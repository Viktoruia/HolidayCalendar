import Foundation
import FirebaseFirestore
import FirebaseAuth

@MainActor
class WishlistViewModel: ObservableObject {
    @Published var wishlists: [Wishlist] = []
    @Published var visibleWishlists: [Wishlist] = []
    @Published var wishItems: [WishItem] = []
    @Published var isLoading = false
    @Published var errorMessage: String?
    @Published var selectedWishlist: Wishlist?
    @Published var friendsWishlists: [Wishlist] = []
    @Published var reservedItems: [WishItem] = []
    @Published var friendsList: [Friend] = []
    
    private let db = Firestore.firestore()
    
    func loadUserWishlists() async {
        guard let userId = FirebaseManager.shared.currentUserId else {
            errorMessage = "Пользователь не авторизован"
            return
        }
        
        isLoading = true
        defer {
            isLoading = false
        }
        
        do {
            let snapshot = try await db.collection("wishlists")
                .whereField("userId", isEqualTo: userId)
                .whereField("isActive", isEqualTo: true)
                .order(by: "updatedAt", descending: true)
                .getDocuments()
            
            var loadedWishlists: [Wishlist] = []
            
            for document in snapshot.documents {
                do {
                    var wishlist = try document.data(as: Wishlist.self)
                    wishlist.id = document.documentID
                    loadedWishlists.append(wishlist)
                } catch {
                    continue
                }
            }
            
            self.wishlists = loadedWishlists
            
            await loadFriendsForAccess()
            await loadVisibleWishlists()
            
        } catch {
            errorMessage = "Ошибка загрузки вишлистов: \(error.localizedDescription)"
        }
    }
    
    private func loadFriendsForAccess() async {
        guard let currentUserId = FirebaseManager.shared.currentUserId else {
            return
        }
        
        do {
            var loadedFriends: [Friend] = []
            
            let myFriendsSnapshot = try await db.collection("friends")
                .whereField("userId", isEqualTo: currentUserId)
                .getDocuments()
            
            for document in myFriendsSnapshot.documents {
                do {
                    var friend = try document.data(as: Friend.self)
                    friend.id = document.documentID
                    loadedFriends.append(friend)
                } catch {
                    continue
                }
            }
            
            let addedMeSnapshot = try await db.collection("friends")
                .whereField("friendUserId", isEqualTo: currentUserId)
                .getDocuments()
            
            for document in addedMeSnapshot.documents {
                do {
                    var friend = try document.data(as: Friend.self)
                    friend.id = document.documentID
                    
                    if !loadedFriends.contains(where: {
                        $0.userId == friend.userId && $0.friendUserId == friend.friendUserId
                    }) {
                        loadedFriends.append(friend)
                    }
                } catch {
                    continue
                }
            }
            
            self.friendsList = loadedFriends
            
        } catch {
        }
    }
    
    func loadVisibleWishlists() async {
        guard let currentUserId = FirebaseManager.shared.currentUserId else {
            return
        }
        
        var allVisibleWishlists: [Wishlist] = []
        
        allVisibleWishlists.append(contentsOf: wishlists)
        
        await loadAllFriendWishlists()
        
        allVisibleWishlists.append(contentsOf: friendsWishlists)
        
        let uniqueWishlists = Array(Set(allVisibleWishlists))
        
        let filteredWishlists = uniqueWishlists.filter { wishlist in
            let canView = canViewWishlist(wishlist)
            return canView
        }
        
        self.visibleWishlists = filteredWishlists
        
        await loadMyReservedItems()
    }
    
    private func loadAllFriendWishlists() async {
        guard !friendsList.isEmpty else {
            friendsWishlists = []
            return
        }
        
        var friendUserIds: [String] = []
        
        for friend in friendsList {
            if let friendUserId = friend.friendUserId {
                friendUserIds.append(friendUserId)
            }
            
            friendUserIds.append(friend.userId)
        }
        
        let currentUserId = FirebaseManager.shared.currentUserId ?? ""
        let uniqueFriendIds = Array(Set(friendUserIds))
            .filter { $0 != currentUserId }
        
        if uniqueFriendIds.isEmpty {
            friendsWishlists = []
            return
        }
        
        do {
            if uniqueFriendIds.count <= 10 {
                let snapshot = try await db.collection("wishlists")
                    .whereField("userId", in: uniqueFriendIds)
                    .whereField("privacy", isEqualTo: Wishlist.WishlistPrivacy.friendsOnly.rawValue)
                    .whereField("isActive", isEqualTo: true)
                    .order(by: "updatedAt", descending: true)
                    .limit(to: 50)
                    .getDocuments()
                
                var loadedWishlists: [Wishlist] = []
                
                for document in snapshot.documents {
                    do {
                        var wishlist = try document.data(as: Wishlist.self)
                        wishlist.id = document.documentID
                        loadedWishlists.append(wishlist)
                    } catch {
                        continue
                    }
                }
                
                self.friendsWishlists = loadedWishlists
            } else {
                await loadAllFriendWishlistsAlternative(uniqueFriendIds)
            }
            
        } catch {
            if (error as NSError).domain == "FIRFirestoreErrorDomain" {
                await loadAllFriendWishlistsAlternative(uniqueFriendIds)
            }
        }
    }
    
    private func loadAllFriendWishlistsAlternative(_ friendIds: [String]) async {
        var allWishlists: [Wishlist] = []
        
        for friendId in friendIds {
            do {
                let snapshot = try await db.collection("wishlists")
                    .whereField("userId", isEqualTo: friendId)
                    .whereField("isActive", isEqualTo: true)
                    .order(by: "updatedAt", descending: true)
                    .getDocuments()
                
                for document in snapshot.documents {
                    do {
                        var wishlist = try document.data(as: Wishlist.self)
                        wishlist.id = document.documentID
                        
                        if wishlist.privacy == .friendsOnly {
                            allWishlists.append(wishlist)
                        }
                    } catch {
                        continue
                    }
                }
            } catch {
                continue
            }
        }
        
        self.friendsWishlists = allWishlists
    }
    
    func getWishlistOwner(for wishlist: Wishlist) async -> (name: String, email: String?, isAppUser: Bool)? {
        guard let currentUserId = FirebaseManager.shared.currentUserId else { return nil }
        
        if wishlist.userId == currentUserId {
            return (FirebaseManager.shared.userProfile?.name ?? "Я",
                    FirebaseManager.shared.userProfile?.email,
                    true)
        }
        
        for friend in friendsList {
            if friend.friendUserId == wishlist.userId {
                return (friend.name, friend.email, friend.friendUserId != nil)
            }
            
            if friend.userId == wishlist.userId {
                return (friend.name, friend.email, friend.friendUserId != nil)
            }
        }
        
        do {
            let userDoc = try await db.collection("users")
                .document(wishlist.userId)
                .getDocument()
            
            if userDoc.exists {
                if let user = try? userDoc.data(as: AppUser.self) {
                    return (user.name, user.email, true)
                }
            }
        } catch {
        }
        
        return ("Друг", nil, false)
    }
    
    func canViewWishlist(_ wishlist: Wishlist) -> Bool {
        guard let currentUserId = FirebaseManager.shared.currentUserId else {
            return false
        }
        
        if wishlist.userId == currentUserId {
            return true
        }
        
        if !wishlist.isActive {
            return false
        }
        
        switch wishlist.privacy {
        case .private:
            return false
            
        case .friendsOnly:
            let isFriend = isFriendOf(userId: wishlist.userId)
            return isFriend
        }
    }
    
    private func isFriendOf(userId: String) -> Bool {
        guard let currentUserId = FirebaseManager.shared.currentUserId else {
            return false
        }
        
        for friend in friendsList {
            if friend.userId == currentUserId && friend.friendUserId == userId {
                return true
            }
            
            if friend.userId == userId && friend.friendUserId == currentUserId {
                return true
            }
            
            if friend.friendUserId == nil && friend.userId == userId {
                return true
            }
        }
        
        return false
    }
    
    func canReserveItem(_ item: WishItem) -> Bool {
        guard let currentUserId = FirebaseManager.shared.currentUserId,
              let wishlist = getWishlist(by: item.wishlistId) else {
            return false
        }
        
        if wishlist.userId == currentUserId {
            return false
        }
        
        guard !item.isReserved && !item.isGifted && !item.isArchived else {
            return false
        }
        
        let canView = canViewWishlist(wishlist)
        return canView
    }
    
    func createWishlist(title: String, theme: Wishlist.WishlistTheme = .birthday,
                       privacy: Wishlist.WishlistPrivacy = .friendsOnly,
                       description: String? = nil) async throws -> String {
        
        guard let userId = FirebaseManager.shared.currentUserId else {
            let error = NSError(domain: "WishlistViewModel", code: -1,
                               userInfo: [NSLocalizedDescriptionKey: "Пользователь не авторизован"])
            throw error
        }
        
        let newWishlist = Wishlist(
            userId: userId,
            title: title,
            theme: theme,
            privacy: privacy,
            description: description
        )
        
        do {
            let encoder = Firestore.Encoder()
            let wishlistData = try encoder.encode(newWishlist)
            
            let documentRef = try await db.collection("wishlists").addDocument(data: wishlistData)
            let documentID = documentRef.documentID
            
            var updatedWishlist = newWishlist
            updatedWishlist.id = documentID
            self.wishlists.insert(updatedWishlist, at: 0)
            
            await loadVisibleWishlists()
            
            return documentID
            
        } catch {
            throw error
        }
    }
    
    func updateWishlist(_ wishlist: Wishlist) async throws {
        guard let wishlistId = wishlist.id else {
            throw NSError(domain: "WishlistViewModel", code: -1,
                         userInfo: [NSLocalizedDescriptionKey: "Неверный ID вишлиста"])
        }
        
        var updatedWishlist = wishlist
        updatedWishlist.updatedAt = Date()
        
        try await db.collection("wishlists").document(wishlistId).setData(from: updatedWishlist, merge: true)
        
        await loadUserWishlists()
    }
    
    func softDeleteWishlist(_ wishlist: Wishlist) async throws {
        guard let wishlistId = wishlist.id else {
            return
        }
        
        var updatedWishlist = wishlist
        updatedWishlist.isActive = false
        updatedWishlist.updatedAt = Date()
        
        try await db.collection("wishlists").document(wishlistId).setData(from: updatedWishlist, merge: true)
        
        await loadUserWishlists()
    }
    
    func deleteWishlistPermanently(_ wishlist: Wishlist) async throws {
        guard let wishlistId = wishlist.id else {
            return
        }
        
        try await db.collection("wishlists").document(wishlistId).delete()
        
        let itemsSnapshot = try await db.collection("wishItems")
            .whereField("wishlistId", isEqualTo: wishlistId)
            .getDocuments()
        
        for document in itemsSnapshot.documents {
            try await document.reference.delete()
        }
        
        await loadUserWishlists()
    }
    
    func restoreWishlist(_ wishlist: Wishlist) async throws {
        guard let wishlistId = wishlist.id else {
            return
        }
        
        var updatedWishlist = wishlist
        updatedWishlist.isActive = true
        updatedWishlist.updatedAt = Date()
        
        try await db.collection("wishlists").document(wishlistId).setData(from: updatedWishlist, merge: true)
        
        await loadUserWishlists()
    }
    
    func loadWishItems(for wishlistId: String) async {
        guard !wishlistId.isEmpty else {
            return
        }
        
        isLoading = true
        defer {
            isLoading = false
        }
        
        do {
            let snapshot = try await db.collection("wishItems")
                .whereField("wishlistId", isEqualTo: wishlistId)
                .order(by: "createdAt", descending: true)
                .getDocuments()
            
            let loadedItems: [WishItem] = try snapshot.documents.map { document in
                var item = try document.data(as: WishItem.self)
                item.id = document.documentID
                return item
            }
            
            self.wishItems = loadedItems
            
        } catch {
            errorMessage = "Ошибка загрузки желаний: \(error.localizedDescription)"
        }
    }
    
    func addWishItem(to wishlistId: String, title: String, description: String? = nil,
                     link: String? = nil, priority: WishItem.Priority = .medium,
                     tags: [String]? = nil) async throws {
        guard !wishlistId.isEmpty else {
            throw NSError(domain: "WishlistViewModel", code: -1,
                         userInfo: [NSLocalizedDescriptionKey: "Не указан вишлист"])
        }
        
        let newItem = WishItem(
            wishlistId: wishlistId,
            title: title,
            description: description,
            link: link,
            priority: priority
        )
        
        try await db.collection("wishItems").addDocument(from: newItem)
        
        await loadWishItems(for: wishlistId)
    }
    
    func updateWishItem(_ item: WishItem) async throws {
        guard let itemId = item.id else {
            throw NSError(domain: "WishlistViewModel", code: -1,
                         userInfo: [NSLocalizedDescriptionKey: "Неверный ID желания"])
        }
        
        var updatedItem = item
        updatedItem.updatedAt = Date()
        
        try await db.collection("wishItems").document(itemId).setData(from: updatedItem, merge: true)
        
        await loadWishItems(for: item.wishlistId)
    }
    
    func reserveWishItem(_ item: WishItem, message: String? = nil) async throws {
        guard let itemId = item.id,
              let currentUserId = FirebaseManager.shared.currentUserId,
              let currentUserName = FirebaseManager.shared.userProfile?.name ?? FirebaseManager.shared.currentUser?.displayName ?? FirebaseManager.shared.currentUser?.email,
              let wishlist = getWishlist(by: item.wishlistId) else {
            throw NSError(domain: "WishlistViewModel", code: -1,
                          userInfo: [NSLocalizedDescriptionKey: "Ошибка данных"])
        }
        
        guard canReserveItem(item) else {
            throw NSError(domain: "WishlistViewModel", code: -2,
                         userInfo: [NSLocalizedDescriptionKey: "Нельзя забронировать этот товар"])
        }
        
        var updatedItem = item
        updatedItem.isReserved = true
        updatedItem.reservedBy = currentUserId
        updatedItem.reservedUserName = currentUserName
        updatedItem.reservedAt = Date()
        updatedItem.updatedAt = Date()
        
        try await db.collection("wishItems").document(itemId).setData(from: updatedItem, merge: true)
        
        try await sendReservationNotification(item: item, wishlist: wishlist, message: message)
        
        await loadWishItems(for: item.wishlistId)
        await loadMyReservedItems()
    }
    
    func unreserveWishItem(_ item: WishItem) async throws {
        guard let itemId = item.id,
              let currentUserId = FirebaseManager.shared.currentUserId else {
            return
        }
        
        guard item.reservedBy == currentUserId else {
            throw NSError(domain: "WishlistViewModel", code: -1,
                         userInfo: [NSLocalizedDescriptionKey: "Вы не бронировали этот товар"])
        }
        
        var updatedItem = item
        updatedItem.isReserved = false
        updatedItem.reservedBy = nil
        updatedItem.reservedUserName = nil
        updatedItem.reservedAt = nil
        updatedItem.updatedAt = Date()
        
        try await db.collection("wishItems").document(itemId).setData(from: updatedItem, merge: true)
        
        if let wishlist = getWishlist(by: item.wishlistId) {
            try await sendUnreservationNotification(item: item, wishlist: wishlist)
        }
        
        await loadWishItems(for: item.wishlistId)
        await loadMyReservedItems()
    }
    
    func markAsGifted(_ item: WishItem) async throws {
        guard let itemId = item.id else {
            return
        }
        
        var updatedItem = item
        updatedItem.isGifted = true
        updatedItem.giftedAt = Date()
        updatedItem.updatedAt = Date()
        
        try await db.collection("wishItems").document(itemId).setData(from: updatedItem, merge: true)
        
        await loadWishItems(for: item.wishlistId)
    }
    
    func deleteWishItemPermanently(_ item: WishItem) async throws {
        guard let itemId = item.id else {
            return
        }
        
        try await db.collection("wishItems").document(itemId).delete()
        
        await loadWishItems(for: item.wishlistId)
    }
    
    func archiveWishItem(_ item: WishItem) async throws {
        guard let itemId = item.id else {
            return
        }
        
        var updatedItem = item
        updatedItem.isArchived = true
        updatedItem.updatedAt = Date()
        
        try await db.collection("wishItems").document(itemId).setData(from: updatedItem, merge: true)
        
        await loadWishItems(for: item.wishlistId)
    }
    
    func loadMyReservedItems() async {
        guard let currentUserId = FirebaseManager.shared.currentUserId else {
            return
        }
        
        do {
            let snapshot = try await db.collection("wishItems")
                .whereField("reservedBy", isEqualTo: currentUserId)
                .whereField("isReserved", isEqualTo: true)
                .order(by: "reservedAt", descending: true)
                .getDocuments()
            
            self.reservedItems = try snapshot.documents.map { document in
                var item = try document.data(as: WishItem.self)
                item.id = document.documentID
                return item
            }
            
        } catch {
        }
    }
    
    private func sendReservationNotification(item: WishItem, wishlist: Wishlist, message: String? = nil) async throws {
        guard let currentUserId = FirebaseManager.shared.currentUserId,
              let currentUserName = FirebaseManager.shared.userProfile?.name ?? FirebaseManager.shared.currentUser?.displayName ?? FirebaseManager.shared.currentUser?.email else {
            return
        }
        
        let notification: [String: Any] = [
            "type": "reservation",
            "wishlistId": wishlist.id ?? "",
            "wishlistTitle": wishlist.title,
            "itemId": item.id ?? "",
            "itemTitle": item.title,
            "reservedByUserId": currentUserId,
            "reservedByName": currentUserName,
            "message": message ?? "",
            "createdAt": Timestamp(date: Date()),
            "isRead": false
        ]
        
        try await db.collection("users")
            .document(wishlist.userId)
            .collection("notifications")
            .addDocument(data: notification)
    }
    
    private func sendUnreservationNotification(item: WishItem, wishlist: Wishlist) async throws {
        guard let currentUserId = FirebaseManager.shared.currentUserId,
              let currentUserName = FirebaseManager.shared.userProfile?.name ?? FirebaseManager.shared.currentUser?.displayName ?? FirebaseManager.shared.currentUser?.email else {
            return
        }
        
        let notification: [String: Any] = [
            "type": "unreservation",
            "wishlistId": wishlist.id ?? "",
            "wishlistTitle": wishlist.title,
            "itemId": item.id ?? "",
            "itemTitle": item.title,
            "unreservedByUserId": currentUserId,
            "unreservedByName": currentUserName,
            "createdAt": Timestamp(date: Date()),
            "isRead": false
        ]
        
        try await db.collection("users")
            .document(wishlist.userId)
            .collection("notifications")
            .addDocument(data: notification)
    }
    
    func getWishlist(by id: String) -> Wishlist? {
        return visibleWishlists.first { $0.id == id } ?? wishlists.first { $0.id == id }
    }
    
    func getMyWishlist(by id: String) -> Wishlist? {
        return wishlists.first { $0.id == id }
    }
    
    func getWishlistOwnerName(for wishlistId: String) -> String {
        guard let wishlist = getWishlist(by: wishlistId),
              wishlist.userId != FirebaseManager.shared.currentUserId else {
            return "Мой вишлист"
        }
        
        return "Вишлист друга"
    }
    
    func filteredItems(by status: WishItem.ItemStatus) -> [WishItem] {
        return wishItems.filter { $0.status == status }
    }
    
    func searchItems(byQuery query: String) -> [WishItem] {
        guard !query.isEmpty else { return wishItems }
        
        let lowercasedQuery = query.lowercased()
        return wishItems.filter { item in
            item.title.lowercased().contains(lowercasedQuery) ||
            (item.description?.lowercased().contains(lowercasedQuery) ?? false) }
    }
    
    func clearSelectedWishlist() {
        selectedWishlist = nil
        wishItems = []
    }
    
    func loadDeletedWishlists() async -> [Wishlist] {
        guard let userId = FirebaseManager.shared.currentUserId else {
            return []
        }
        
        do {
            let snapshot = try await db.collection("wishlists")
                .whereField("userId", isEqualTo: userId)
                .whereField("isActive", isEqualTo: false)
                .order(by: "updatedAt", descending: true)
                .getDocuments()
            
            return try snapshot.documents.map { document in
                var wishlist = try document.data(as: Wishlist.self)
                wishlist.id = document.documentID
                return wishlist
            }
        } catch {
            return []
        }
    }
    
    var totalWishItems: Int {
        return wishItems.filter { !$0.isArchived }.count
    }
    
    var availableItems: Int {
        return wishItems.filter { !$0.isReserved && !$0.isGifted && !$0.isArchived }.count
    }
    
    var reservedItemsCount: Int {
        return wishItems.filter { $0.isReserved && !$0.isGifted && !$0.isArchived }.count
    }
    
    var giftedItems: Int {
        return wishItems.filter { $0.isGifted && !$0.isArchived }.count
    }
    
    var archivedItems: Int {
        return wishItems.filter { $0.isArchived }.count
    }
    
    func itemsByPriority(_ priority: WishItem.Priority) -> [WishItem] {
        return wishItems.filter { $0.priority == priority && !$0.isArchived }
    }
    
    func itemsWithLinks() -> [WishItem] {
        return wishItems.filter { $0.link != nil && !$0.link!.isEmpty && !$0.isArchived }
    }
    
    var myReservedItemsCount: Int {
        return reservedItems.count
    }
}
