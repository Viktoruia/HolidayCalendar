import Foundation
import FirebaseFirestore
import FirebaseAuth

@MainActor
class FriendViewModel: ObservableObject {
    @Published var friends: [Friend] = []
    @Published var isLoading = false
    @Published var errorMessage: String?
    @Published var foundUser: AppUser?
    @Published var searchResults: [AppUser] = []
    
    private let db = Firestore.firestore()
    
    func loadFriends() async {
        guard let userId = FirebaseManager.shared.currentUserId else {
            errorMessage = "Пользователь не авторизован"
            return
        }
        
        isLoading = true
        defer { isLoading = false }
        
        do {
            let snapshot = try await db.collection("friends")
                .whereField("userId", isEqualTo: userId)
                .order(by: "name")
                .getDocuments()
            
            var loadedFriends: [Friend] = []
            
            for document in snapshot.documents {
                do {
                    var friend = try document.data(as: Friend.self)
                    friend.id = document.documentID
                    loadedFriends.append(friend)
                } catch {
                    continue
                }
            }
            
            self.friends = loadedFriends
        } catch {
            errorMessage = "Ошибка загрузки друзей: \(error.localizedDescription)"
        }
    }
    
    func searchUserByEmail(_ email: String) async throws -> AppUser? {
        guard !email.isEmpty else {
            throw NSError(domain: "FriendViewModel", code: -1,
                         userInfo: [NSLocalizedDescriptionKey: "Введите email"])
        }
        
        let snapshot = try await db.collection("users")
            .whereField("email", isEqualTo: email.lowercased())
            .limit(to: 1)
            .getDocuments()
        
        guard let document = snapshot.documents.first else {
            return nil
        }
        
        let user = try document.data(as: AppUser.self)
        self.foundUser = user
        return user
    }
    
    func searchUsersByName(_ name: String) async throws -> [AppUser] {
        guard !name.isEmpty else { return [] }
        
        let lowercasedName = name.lowercased()
        
        let snapshot = try await db.collection("users")
            .whereField("name", isGreaterThanOrEqualTo: lowercasedName)
            .whereField("name", isLessThanOrEqualTo: lowercasedName + "\u{f8ff}")
            .limit(to: 10)
            .getDocuments()
        
        let users = try snapshot.documents.map { document in
            try document.data(as: AppUser.self)
        }
        
        self.searchResults = users
        return users
    }
    
    func addFriend(name: String, birthDate: Date, category: Friend.FriendCategory = .friends,
                  email: String? = nil) async throws {
        guard let userId = FirebaseManager.shared.currentUserId else {
            throw NSError(domain: "FriendViewModel", code: -1,
                         userInfo: [NSLocalizedDescriptionKey: "Пользователь не авторизован"])
        }

        let newFriend = Friend(
            userId: userId,
            name: name,
            birthDate: birthDate,
            category: category,
            email: email
        )
        
        do {
            let documentRef = try await db.collection("friends").addDocument(from: newFriend)
            
            var updatedFriend = newFriend
            updatedFriend.id = documentRef.documentID
            self.friends.append(updatedFriend)
            self.friends.sort { $0.name < $1.name }
            
        } catch {
            throw error
        }
    }
    
    func addFriendByEmail(email: String, name: String, birthDate: Date,
                         category: Friend.FriendCategory = .friends) async throws {
        guard let userId = FirebaseManager.shared.currentUserId else {
            throw NSError(domain: "FriendViewModel", code: -1,
                         userInfo: [NSLocalizedDescriptionKey: "Пользователь не авторизован"])
        }
        
        do {
            let foundUser = try await searchUserByEmail(email)
            
            let newFriend: Friend
            
            if let foundUser = foundUser {
                let finalBirthDate = foundUser.birthDate ?? birthDate
                
                newFriend = Friend(
                    userId: userId,
                    name: name.isEmpty ? foundUser.name : name,
                    birthDate: finalBirthDate,
                    category: category,
                    email: email,
                    friendUserId: foundUser.uid
                )
            } else {
                newFriend = Friend(
                    userId: userId,
                    name: name,
                    birthDate: birthDate,
                    category: category,
                    email: email
                )
            }
            
            let documentRef = try await db.collection("friends").addDocument(from: newFriend)
            
            var updatedFriend = newFriend
            updatedFriend.id = documentRef.documentID
            self.friends.append(updatedFriend)
            self.friends.sort { $0.name < $1.name }
            
        } catch {
            throw error
        }
    }
    
    func deleteFriend(at indexSet: IndexSet) {
        guard let index = indexSet.first else { return }
        let friendToDelete = friends[index]

        guard let friendId = friendToDelete.id else {
            errorMessage = "У друга нет ID, невозможно удалить"
            return
        }
        
        Task {
            do {
                try await db.collection("friends").document(friendId).delete()

                await MainActor.run {
                    self.friends.remove(at: index)
                }
                
            } catch {
                await MainActor.run {
                    errorMessage = "Ошибка удаления: \(error.localizedDescription)"
                }
            }
        }
    }
    
    func updateFriend(_ friend: Friend) async throws {
        guard let friendId = friend.id else {
            throw NSError(domain: "FriendViewModel", code: -1,
                         userInfo: [NSLocalizedDescriptionKey: "Неверный ID друга"])
        }
        
        do {
            try await db.collection("friends").document(friendId).setData(from: friend, merge: true)
            
            if let index = friends.firstIndex(where: { $0.id == friendId }) {
                friends[index] = friend
            }
            
        } catch {
            throw error
        }
    }
    
    var upcomingBirthdays: [Friend] {
        let today = Date()
        let calendar = Calendar.current
        
        return friends.filter { friend in
            let daysUntil = friend.daysUntilBirthday
            return daysUntil <= 30 && daysUntil >= 0
        }.sorted { $0.daysUntilBirthday < $1.daysUntilBirthday }
    }
    
    var birthdaysToday: [Friend] {
        return friends.filter { $0.isBirthdayToday }
    }
    
    private func formattedDate(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.locale = Locale(identifier: "ru_RU")
        return formatter.string(from: date)
    }
}
