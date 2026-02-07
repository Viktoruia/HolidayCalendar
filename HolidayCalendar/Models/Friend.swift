    import Foundation
    import FirebaseFirestore

    struct Friend: Identifiable, Codable, Hashable {
        var id: String?
        let userId: String
        var name: String
        var birthDate: Date
        var photoURL: String?
        var notes: String?
        var category: FriendCategory
        var isFavorite: Bool
        var createdAt: Date
        var email: String?
        var friendUserId: String?
        var isAppUser: Bool { return friendUserId != nil }

        var initials: String {
            guard let firstChar = name.first else { return "?" }
            return String(firstChar).uppercased()
        }
        
        var daysUntilBirthday: Int {
            let calendar = Calendar.current
            let today = Date()
            
            let todayComponents = calendar.dateComponents([.year, .month, .day], from: today)
            var birthdayComponents = calendar.dateComponents([.month, .day], from: birthDate)
            birthdayComponents.year = todayComponents.year
            
            guard let thisYearBirthday = calendar.date(from: birthdayComponents) else {
                return 365
            }
            
            let nextBirthday = thisYearBirthday < today ?
                calendar.date(byAdding: .year, value: 1, to: thisYearBirthday)! :
                thisYearBirthday
            
            let difference = calendar.dateComponents([.day], from: today, to: nextBirthday)
            return difference.day ?? 0
        }
        
        var isBirthdayToday: Bool {
            let calendar = Calendar.current
            let today = Date()
            return calendar.isDate(birthDate, equalTo: today, toGranularity: .day)
        }

        enum FriendCategory: String, Codable, CaseIterable {
            case family = "Семья"
            case friends = "Друзья"
            case colleagues = "Коллеги"
            case other = "Другие"
            
            var icon: String {
                switch self {
                case .family: return "house.fill"
                case .friends: return "person.2.fill"
                case .colleagues: return "briefcase.fill"
                case .other: return "person.fill"
                }
            }
        }

        init(userId: String, name: String, birthDate: Date, photoURL: String? = nil,
             notes: String? = nil, category: FriendCategory = .friends,
             isFavorite: Bool = false, email: String? = nil,
             friendUserId: String? = nil) {
            self.id = nil
            self.userId = userId
            self.name = name
            self.birthDate = birthDate
            self.photoURL = photoURL
            self.notes = notes
            self.category = category
            self.isFavorite = isFavorite
            self.email = email
            self.friendUserId = friendUserId
            self.createdAt = Date()
        }

        init(from decoder: Decoder) throws {
            let container = try decoder.container(keyedBy: CodingKeys.self)
            
            id = try container.decodeIfPresent(String.self, forKey: .id)
            userId = try container.decode(String.self, forKey: .userId)
            name = try container.decode(String.self, forKey: .name)
     
            if let timestamp = try? container.decode(Timestamp.self, forKey: .birthDate) {
                birthDate = timestamp.dateValue()
            } else {
                birthDate = try container.decode(Date.self, forKey: .birthDate)
            }
            
            photoURL = try container.decodeIfPresent(String.self, forKey: .photoURL)
            notes = try container.decodeIfPresent(String.self, forKey: .notes)
            category = try container.decode(FriendCategory.self, forKey: .category)
            isFavorite = try container.decodeIfPresent(Bool.self, forKey: .isFavorite) ?? false
            
            email = try container.decodeIfPresent(String.self, forKey: .email)
            friendUserId = try container.decodeIfPresent(String.self, forKey: .friendUserId)

            if let timestamp = try? container.decode(Timestamp.self, forKey: .createdAt) {
                createdAt = timestamp.dateValue()
            } else {
                createdAt = try container.decode(Date.self, forKey: .createdAt)
            }
        }

        enum CodingKeys: String, CodingKey {
            case id
            case userId
            case name
            case birthDate
            case photoURL
            case notes
            case category
            case isFavorite
            case email
            case friendUserId
            case createdAt
        }
    }

