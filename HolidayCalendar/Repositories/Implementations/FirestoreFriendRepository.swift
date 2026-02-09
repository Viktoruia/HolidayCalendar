import Foundation
import FirebaseFirestore
import FirebaseAuth

class FirestoreFriendRepository: FriendRepositoryProtocol {
    private let db = Firestore.firestore()
    private let encoder = Firestore.Encoder()
    private let decoder = Firestore.Decoder()
    
    func fetchFriends(userId: String) async throws -> [Friend] {
        guard !userId.isEmpty else {
            throw AppError.validationError("User ID is required")
        }
        
        do {
            var loadedFriends: [Friend] = []
            
            let myFriendsSnapshot = try await db.collection("friends")
                .whereField("userId", isEqualTo: userId)
                .order(by: "name")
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
                .whereField("friendUserId", isEqualTo: userId)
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
            
            return loadedFriends.sorted { $0.name < $1.name }
        } catch {
            throw AppError.repositoryError(.operationFailed, underlyingError: error)
        }
    }
    
    func fetchFriendById(_ id: String) async throws -> Friend? {
        guard !id.isEmpty else {
            throw AppError.validationError("Friend ID is required")
        }
        
        do {
            let document = try await db.collection("friends").document(id).getDocument()
            
            guard document.exists else {
                return nil
            }
            
            var friend = try document.data(as: Friend.self)
            friend.id = document.documentID
            return friend
        } catch {
            throw AppError.repositoryError(.notFound, underlyingError: error)
        }
    }
    
    func searchUserByEmail(_ email: String) async throws -> AppUser? {
        guard !email.isEmpty else {
            throw AppError.validationError("Email is required")
        }
        
        let normalizedEmail = email.lowercased().trimmingCharacters(in: .whitespacesAndNewlines)
        
        guard normalizedEmail.contains("@") && normalizedEmail.contains(".") else {
            throw AppError.validationError("Invalid email format")
        }
        
        do {
            let snapshot = try await db.collection("users")
                .whereField("email", isEqualTo: normalizedEmail)
                .limit(to: 1)
                .getDocuments()
            
            guard let document = snapshot.documents.first else {
                return nil
            }
            
            let user = try document.data(as: AppUser.self)
            return user
        } catch {
            throw AppError.repositoryError(.operationFailed, underlyingError: error)
        }
    }
    
    func searchUsersByName(_ name: String) async throws -> [AppUser] {
        guard !name.isEmpty else {
            return []
        }
        
        let searchTerm = name.lowercased().trimmingCharacters(in: .whitespacesAndNewlines)
        
        do {
            let snapshot = try await db.collection("users")
                .whereField("name", isGreaterThanOrEqualTo: searchTerm)
                .whereField("name", isLessThanOrEqualTo: searchTerm + "\u{f8ff}")
                .limit(to: 20)
                .getDocuments()
            
            return try snapshot.documents.compactMap { document in
                do {
                    let user = try document.data(as: AppUser.self)
                    return user
                } catch {
                    return nil
                }
            }
        } catch {
            throw AppError.repositoryError(.operationFailed, underlyingError: error)
        }
    }
    
    func addFriend(_ friend: Friend) async throws -> String {
        do {
            let friendData = try encoder.encode(friend)
            let documentRef = try await db.collection("friends").addDocument(data: friendData)
            return documentRef.documentID
        } catch {
            throw AppError.repositoryError(.operationFailed, underlyingError: error)
        }
    }
    
    func addFriendByEmail(email: String, name: String, birthDate: Date, userId: String) async throws -> String {
        guard !email.isEmpty, !name.isEmpty, !userId.isEmpty else {
            throw AppError.validationError("All fields are required")
        }
        
        let normalizedEmail = email.lowercased().trimmingCharacters(in: .whitespacesAndNewlines)
        
        do {
            let foundUser = try await searchUserByEmail(normalizedEmail)
            
            let newFriend: Friend
            
            if let foundUser = foundUser {
                newFriend = Friend(
                    userId: userId,
                    name: name.isEmpty ? foundUser.name : name,
                    birthDate: foundUser.birthDate ?? birthDate,
                    email: normalizedEmail,
                    friendUserId: foundUser.uid
                )
            } else {
                newFriend = Friend(
                    userId: userId,
                    name: name,
                    birthDate: birthDate,
                    email: normalizedEmail
                )
            }
            
            let friendData = try encoder.encode(newFriend)
            let documentRef = try await db.collection("friends").addDocument(data: friendData)
            
            return documentRef.documentID
        } catch {
            throw AppError.repositoryError(.operationFailed, underlyingError: error)
        }
    }
    
    func updateFriend(_ friend: Friend) async throws {
        guard let friendId = friend.id, !friendId.isEmpty else {
            throw AppError.validationError("Friend ID is required")
        }
        
        do {
            try await db.collection("friends")
                .document(friendId)
                .setData(from: friend, merge: true)
        } catch {
            throw AppError.repositoryError(.operationFailed, underlyingError: error)
        }
    }
    
    func deleteFriend(_ friend: Friend) async throws {
        guard let friendId = friend.id, !friendId.isEmpty else {
            throw AppError.validationError("Friend ID is required")
        }
        
        do {
            try await db.collection("friends").document(friendId).delete()
        } catch {
            throw AppError.repositoryError(.operationFailed, underlyingError: error)
        }
    }
    
    func deleteFriends(at indices: IndexSet, from friends: [Friend]) async throws {
        for index in indices {
            let friend = friends[index]
            try await deleteFriend(friend)
        }
    }
    
    func fetchUserProfile(userId: String) async throws -> AppUser? {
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
    
    func updateUserProfile(_ user: AppUser) async throws {
        guard !user.uid.isEmpty else {
            throw AppError.validationError("User ID is required")
        }
        
        do {
            try await db.collection("users")
                .document(user.uid)
                .setData(from: user, merge: true)
        } catch {
            throw AppError.repositoryError(.operationFailed, underlyingError: error)
        }
    }
    
    func fetchFriendsStatistics(userId: String) async throws -> FriendsStatistics {
        guard !userId.isEmpty else {
            throw AppError.validationError("User ID is required")
        }
        
        do {
            let friends = try await fetchFriends(userId: userId)
            
            let today = Date()
            let calendar = Calendar.current
            
            let birthdaysToday = friends.filter { friend in
                calendar.isDate(friend.birthDate, equalTo: today, toGranularity: .day)
            }
            
            let upcomingBirthdays = friends.filter { friend in
                let daysUntil = friend.daysUntilBirthday
                return daysUntil <= 30 && daysUntil >= 0
            }.sorted { $0.daysUntilBirthday < $1.daysUntilBirthday }
            
            let categoriesCount = Dictionary(grouping: friends, by: { $0.category })
                .mapValues { $0.count }
            
            return FriendsStatistics(
                totalFriends: friends.count,
                birthdaysToday: birthdaysToday.count,
                upcomingBirthdays: upcomingBirthdays.count,
                categoriesCount: categoriesCount
            )
        } catch {
            throw AppError.repositoryError(.operationFailed, underlyingError: error)
        }
    }
    
    func isUserFriend(userId: String, potentialFriendId: String) async throws -> Bool {
        guard !userId.isEmpty, !potentialFriendId.isEmpty else {
            throw AppError.validationError("User IDs are required")
        }
        
        do {
            let userFriendsSnapshot = try await db.collection("friends")
                .whereField("userId", isEqualTo: userId)
                .whereField("friendUserId", isEqualTo: potentialFriendId)
                .limit(to: 1)
                .getDocuments()
            
            if !userFriendsSnapshot.isEmpty {
                return true
            }
            
            let friendAddedUserSnapshot = try await db.collection("friends")
                .whereField("userId", isEqualTo: potentialFriendId)
                .whereField("friendUserId", isEqualTo: userId)
                .limit(to: 1)
                .getDocuments()
            
            return !friendAddedUserSnapshot.isEmpty
        } catch {
            throw AppError.repositoryError(.operationFailed, underlyingError: error)
        }
    }
    
    func fetchMutualFriends(userId: String, friendId: String) async throws -> [Friend] {
        guard !userId.isEmpty, !friendId.isEmpty else {
            throw AppError.validationError("User IDs are required")
        }
        
        let allFriends = try await fetchFriends(userId: userId)
        return allFriends.filter { $0.friendUserId == friendId }
    }
}
