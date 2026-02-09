import Foundation

protocol FriendRepositoryProtocol {

    func fetchFriends(userId: String) async throws -> [Friend]
    func fetchFriendById(_ id: String) async throws -> Friend?
    func searchUserByEmail(_ email: String) async throws -> AppUser?
    func searchUsersByName(_ name: String) async throws -> [AppUser]
    func addFriend(_ friend: Friend) async throws -> String
    func addFriendByEmail(email: String, name: String, birthDate: Date, userId: String) async throws -> String
    func updateFriend(_ friend: Friend) async throws
    func deleteFriend(_ friend: Friend) async throws
    func deleteFriends(at indices: IndexSet, from friends: [Friend]) async throws

    func fetchUserProfile(userId: String) async throws -> AppUser?
    func updateUserProfile(_ user: AppUser) async throws

    func fetchFriendsStatistics(userId: String) async throws -> FriendsStatistics

    func isUserFriend(userId: String, potentialFriendId: String) async throws -> Bool
    func fetchMutualFriends(userId: String, friendId: String) async throws -> [Friend]
}
