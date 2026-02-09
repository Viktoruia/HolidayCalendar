import Foundation
import FirebaseFirestore
import FirebaseAuth

class FirestoreWishlistRepository: WishlistRepositoryProtocol {
    private let db = Firestore.firestore()
    private let encoder = Firestore.Encoder()
    private let decoder = Firestore.Decoder()
    
    func fetchWishlistsByUserId(_ userId: String) async throws -> [Wishlist] {
        guard !userId.isEmpty else {
            throw AppError.validationError("User ID is required")
        }
        
        do {
            let snapshot = try await db.collection("wishlists")
                .whereField("userId", isEqualTo: userId)
                .whereField("isActive", isEqualTo: true)
                .order(by: "updatedAt", descending: true)
                .getDocuments()
            
            let wishlists = try snapshot.documents.compactMap { document in
                do {
                    var wishlist = try document.data(as: Wishlist.self)
                    wishlist.id = document.documentID
                    return wishlist
                } catch {
                    return nil
                }
            }
            
            return wishlists
        } catch {
            throw AppError.repositoryError(.operationFailed, underlyingError: error)
        }
    }
    
    func fetchFriendsWishlists(friendIds: [String]) async throws -> [Wishlist] {
        guard !friendIds.isEmpty else {
            return []
        }
        
        do {
            if friendIds.count <= 10 {
                let snapshot = try await db.collection("wishlists")
                    .whereField("userId", in: friendIds)
                    .whereField("privacy", isEqualTo: Wishlist.WishlistPrivacy.friendsOnly.rawValue)
                    .whereField("isActive", isEqualTo: true)
                    .order(by: "updatedAt", descending: true)
                    .limit(to: 50)
                    .getDocuments()
                
                return try snapshot.documents.compactMap { document in
                    do {
                        var wishlist = try document.data(as: Wishlist.self)
                        wishlist.id = document.documentID
                        return wishlist
                    } catch {
                        return nil
                    }
                }
            } else {
                var allWishlists: [Wishlist] = []
                
                for friendId in friendIds {
                    let snapshot = try await db.collection("wishlists")
                        .whereField("userId", isEqualTo: friendId)
                        .whereField("privacy", isEqualTo: Wishlist.WishlistPrivacy.friendsOnly.rawValue)
                        .whereField("isActive", isEqualTo: true)
                        .order(by: "updatedAt", descending: true)
                        .getDocuments()
                    
                    let friendWishlists = try snapshot.documents.compactMap { document in
                        do {
                            var wishlist = try document.data(as: Wishlist.self)
                            wishlist.id = document.documentID
                            return wishlist
                        } catch {
                            return nil
                        }
                    }
                    
                    allWishlists.append(contentsOf: friendWishlists)
                }
                
                return allWishlists.sorted { $0.updatedAt > $1.updatedAt }
            }
        } catch {
            throw AppError.repositoryError(.operationFailed, underlyingError: error)
        }
    }
    
    func fetchWishlistById(_ id: String) async throws -> Wishlist? {
        guard !id.isEmpty else {
            throw AppError.validationError("Wishlist ID is required")
        }
        
        do {
            let document = try await db.collection("wishlists").document(id).getDocument()
            
            guard document.exists else {
                return nil
            }
            
            var wishlist = try document.data(as: Wishlist.self)
            wishlist.id = document.documentID
            return wishlist
        } catch {
            throw AppError.repositoryError(.notFound, underlyingError: error)
        }
    }
    
    func fetchDeletedWishlists(userId: String) async throws -> [Wishlist] {
        guard !userId.isEmpty else {
            throw AppError.validationError("User ID is required")
        }
        
        do {
            let snapshot = try await db.collection("wishlists")
                .whereField("userId", isEqualTo: userId)
                .whereField("isActive", isEqualTo: false)
                .order(by: "updatedAt", descending: true)
                .getDocuments()
            
            return try snapshot.documents.compactMap { document in
                do {
                    var wishlist = try document.data(as: Wishlist.self)
                    wishlist.id = document.documentID
                    return wishlist
                } catch {
                    return nil
                }
            }
        } catch {
            throw AppError.repositoryError(.operationFailed, underlyingError: error)
        }
    }
    
    func createWishlist(_ wishlist: Wishlist) async throws -> String {
        do {
            let wishlistData = try encoder.encode(wishlist)
            let documentRef = try await db.collection("wishlists").addDocument(data: wishlistData)
            return documentRef.documentID
        } catch {
            throw AppError.repositoryError(.operationFailed, underlyingError: error)
        }
    }
    
    func updateWishlist(_ wishlist: Wishlist) async throws {
        guard let wishlistId = wishlist.id, !wishlistId.isEmpty else {
            throw AppError.validationError("Wishlist ID is required")
        }
        
        do {
            var updatedWishlist = wishlist
            updatedWishlist.updatedAt = Date()
            
            try await db.collection("wishlists")
                .document(wishlistId)
                .setData(from: updatedWishlist, merge: true)
        } catch {
            throw AppError.repositoryError(.operationFailed, underlyingError: error)
        }
    }
    
    func deleteWishlist(_ wishlist: Wishlist) async throws {
        guard let wishlistId = wishlist.id, !wishlistId.isEmpty else {
            throw AppError.validationError("Wishlist ID is required")
        }
        
        do {
            var updatedWishlist = wishlist
            updatedWishlist.isActive = false
            updatedWishlist.updatedAt = Date()
            
            try await db.collection("wishlists")
                .document(wishlistId)
                .setData(from: updatedWishlist, merge: true)
        } catch {
            throw AppError.repositoryError(.operationFailed, underlyingError: error)
        }
    }
    
    func deleteWishlistPermanently(_ wishlist: Wishlist) async throws {
        guard let wishlistId = wishlist.id, !wishlistId.isEmpty else {
            throw AppError.validationError("Wishlist ID is required")
        }
        
        do {
            try await db.collection("wishlists").document(wishlistId).delete()
            
            let itemsSnapshot = try await db.collection("wishItems")
                .whereField("wishlistId", isEqualTo: wishlistId)
                .getDocuments()
            
            for document in itemsSnapshot.documents {
                try await document.reference.delete()
            }
        } catch {
            throw AppError.repositoryError(.operationFailed, underlyingError: error)
        }
    }
    
    func restoreWishlist(_ wishlist: Wishlist) async throws {
        guard let wishlistId = wishlist.id, !wishlistId.isEmpty else {
            throw AppError.validationError("Wishlist ID is required")
        }
        
        do {
            var updatedWishlist = wishlist
            updatedWishlist.isActive = true
            updatedWishlist.updatedAt = Date()
            
            try await db.collection("wishlists")
                .document(wishlistId)
                .setData(from: updatedWishlist, merge: true)
        } catch {
            throw AppError.repositoryError(.operationFailed, underlyingError: error)
        }
    }
    
    func fetchWishItems(wishlistId: String) async throws -> [WishItem] {
        guard !wishlistId.isEmpty else {
            throw AppError.validationError("Wishlist ID is required")
        }
        
        do {
            let snapshot = try await db.collection("wishItems")
                .whereField("wishlistId", isEqualTo: wishlistId)
                .order(by: "createdAt", descending: true)
                .getDocuments()
            
            return try snapshot.documents.compactMap { document in
                do {
                    var item = try document.data(as: WishItem.self)
                    item.id = document.documentID
                    return item
                } catch {
                    return nil
                }
            }
        } catch {
            throw AppError.repositoryError(.operationFailed, underlyingError: error)
        }
    }
    
    func fetchReservedItems(userId: String) async throws -> [WishItem] {
        guard !userId.isEmpty else {
            throw AppError.validationError("User ID is required")
        }
        
        do {
            let snapshot = try await db.collection("wishItems")
                .whereField("reservedBy", isEqualTo: userId)
                .whereField("isReserved", isEqualTo: true)
                .order(by: "reservedAt", descending: true)
                .getDocuments()
            
            return try snapshot.documents.compactMap { document in
                do {
                    var item = try document.data(as: WishItem.self)
                    item.id = document.documentID
                    return item
                } catch {
                    return nil
                }
            }
        } catch {
            throw AppError.repositoryError(.operationFailed, underlyingError: error)
        }
    }
    
    func createWishItem(_ item: WishItem) async throws -> String {
        do {
            let itemData = try encoder.encode(item)
            let documentRef = try await db.collection("wishItems").addDocument(data: itemData)
            return documentRef.documentID
        } catch {
            throw AppError.repositoryError(.operationFailed, underlyingError: error)
        }
    }
    
    func updateWishItem(_ item: WishItem) async throws {
        guard let itemId = item.id, !itemId.isEmpty else {
            throw AppError.validationError("Item ID is required")
        }
        
        do {
            var updatedItem = item
            updatedItem.updatedAt = Date()
            
            try await db.collection("wishItems")
                .document(itemId)
                .setData(from: updatedItem, merge: true)
        } catch {
            throw AppError.repositoryError(.operationFailed, underlyingError: error)
        }
    }
    
    func deleteWishItem(_ item: WishItem) async throws {
        guard let itemId = item.id, !itemId.isEmpty else {
            throw AppError.validationError("Item ID is required")
        }
        
        do {
            try await db.collection("wishItems").document(itemId).delete()
        } catch {
            throw AppError.repositoryError(.operationFailed, underlyingError: error)
        }
    }
    
    func archiveWishItem(_ item: WishItem) async throws {
        guard let itemId = item.id, !itemId.isEmpty else {
            throw AppError.validationError("Item ID is required")
        }
        
        do {
            var updatedItem = item
            updatedItem.isArchived = true
            updatedItem.updatedAt = Date()
            
            try await db.collection("wishItems")
                .document(itemId)
                .setData(from: updatedItem, merge: true)
        } catch {
            throw AppError.repositoryError(.operationFailed, underlyingError: error)
        }
    }
    
    func reserveWishItem(_ item: WishItem, userId: String, userName: String) async throws {
        guard let itemId = item.id, !itemId.isEmpty else {
            throw AppError.validationError("Item ID is required")
        }
        
        guard !userId.isEmpty, !userName.isEmpty else {
            throw AppError.validationError("User ID and name are required")
        }
        
        do {
            var updatedItem = item
            updatedItem.isReserved = true
            updatedItem.reservedBy = userId
            updatedItem.reservedUserName = userName
            updatedItem.reservedAt = Date()
            updatedItem.updatedAt = Date()
            
            try await db.collection("wishItems")
                .document(itemId)
                .setData(from: updatedItem, merge: true)
            
            try await sendReservationNotification(item: item, reservedBy: userName)
        } catch {
            throw AppError.repositoryError(.operationFailed, underlyingError: error)
        }
    }
    
    func unreserveWishItem(_ item: WishItem) async throws {
        guard let itemId = item.id, !itemId.isEmpty else {
            throw AppError.validationError("Item ID is required")
        }
        
        do {
            var updatedItem = item
            updatedItem.isReserved = false
            updatedItem.reservedBy = nil
            updatedItem.reservedUserName = nil
            updatedItem.reservedAt = nil
            updatedItem.updatedAt = Date()
            
            try await db.collection("wishItems")
                .document(itemId)
                .setData(from: updatedItem, merge: true)
            
            try await sendUnreservationNotification(item: item)
        } catch {
            throw AppError.repositoryError(.operationFailed, underlyingError: error)
        }
    }
    
    func markAsGifted(_ item: WishItem) async throws {
        guard let itemId = item.id, !itemId.isEmpty else {
            throw AppError.validationError("Item ID is required")
        }
        
        do {
            var updatedItem = item
            updatedItem.isGifted = true
            updatedItem.giftedAt = Date()
            updatedItem.updatedAt = Date()
            
            try await db.collection("wishItems")
                .document(itemId)
                .setData(from: updatedItem, merge: true)
        } catch {
            throw AppError.repositoryError(.operationFailed, underlyingError: error)
        }
    }
    
    private func sendReservationNotification(item: WishItem, reservedBy: String) async throws {
        guard let itemId = item.id else {
            throw AppError.validationError("Item ID is required")
        }
        
        let wishlistId = item.wishlistId
        
        let wishlist = try await fetchWishlistById(wishlistId)
        guard let ownerId = wishlist?.userId else {
            throw AppError.repositoryError(.notFound, underlyingError: nil)
        }
        
        let notification: [String: Any] = [
            "type": "reservation",
            "wishlistId": wishlistId,
            "wishlistTitle": wishlist?.title ?? "",
            "itemId": itemId,
            "itemTitle": item.title,
            "reservedBy": reservedBy,
            "createdAt": Timestamp(date: Date()),
            "isRead": false
        ]
        
        try await db.collection("users")
            .document(ownerId)
            .collection("notifications")
            .addDocument(data: notification)
    }

    private func sendUnreservationNotification(item: WishItem) async throws {
        guard let itemId = item.id else {
            throw AppError.validationError("Item ID is required")
        }
        
        let wishlistId = item.wishlistId
        
        let wishlist = try await fetchWishlistById(wishlistId)
        guard let ownerId = wishlist?.userId else {
            throw AppError.repositoryError(.notFound, underlyingError: nil)
        }
        
        let notification: [String: Any] = [
            "type": "unreservation",
            "wishlistId": wishlistId,
            "wishlistTitle": wishlist?.title ?? "",
            "itemId": itemId,
            "itemTitle": item.title,
            "createdAt": Timestamp(date: Date()),
            "isRead": false
        ]
        
        try await db.collection("users")
            .document(ownerId)
            .collection("notifications")
            .addDocument(data: notification)
    }
    
    func fetchWishlistOwnerInfo(userId: String) async throws -> AppUser? {
        guard !userId.isEmpty else {
            throw AppError.validationError("User ID is required")
        }
        
        do {
            let document = try await db.collection("users").document(userId).getDocument()
            
            guard document.exists else {
                return nil
            }
            
            let user = try document.data(as: AppUser.self)
            return user
        } catch {
            throw AppError.repositoryError(.notFound, underlyingError: error)
        }
    }
}
