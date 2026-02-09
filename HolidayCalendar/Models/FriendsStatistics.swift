import Foundation

struct FriendsStatistics {
    let totalFriends: Int
    let birthdaysToday: Int
    let upcomingBirthdays: Int
    let categoriesCount: [Friend.FriendCategory: Int]
}
