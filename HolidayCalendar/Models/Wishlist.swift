import Foundation
import FirebaseFirestore

struct Wishlist: Identifiable, Codable, Hashable{
    @DocumentID var id: String?
    let userId: String
    var title: String
    var description: String?
    var theme: WishlistTheme
    var privacy: WishlistPrivacy
    var createdAt: Date
    var updatedAt: Date
    var sharedWith: [String]
    var isActive: Bool

    var status: String {
        if isActive {
            return "Активный"
        } else {
            return "Удален"
        }
    }

    var canEdit: Bool {
        return isActive
    }
    
    enum WishlistTheme: String, Codable, CaseIterable {
        case birthday = "День рождения"
        case wedding = "Свадьба"
        case anniversary = "Годовщина"
        case newYear = "Новый год"
        case christmas = "Рождество"
        case housewarming = "Новоселье"
        case travel = "Путешествие"
        case hobbies = "Хобби"
        case other = "Другое"
        
        var icon: String {
            switch self {
            case .birthday: return "gift.fill"
            case .wedding: return "heart.fill"
            case .anniversary: return "calendar.badge.clock"
            case .newYear: return "snowflake"
            case .christmas: return "tree.fill"
            case .housewarming: return "house.fill"
            case .travel: return "airplane"
            case .hobbies: return "paintbrush.fill"
            case .other: return "tag.fill"
            }
        }
        
        var color: String {
            switch self {
            case .birthday: return "red"
            case .wedding: return "pink"
            case .anniversary: return "purple"
            case .newYear: return "blue"
            case .christmas: return "green"
            case .housewarming: return "orange"
            case .travel: return "cyan"
            case .hobbies: return "yellow"
            case .other: return "gray"
            }
        }
    }
    
    enum WishlistPrivacy: String, Codable, CaseIterable {
        case `private` = "Приватный"
        case friendsOnly = "Только для друзей"
        
        var description: String {
            switch self {
            case .private: return "Только вы можете видеть"
            case .friendsOnly: return "Видно всем вашим друзьям"
            }
        }
        
        var icon: String {
            switch self {
            case .private: return "lock.fill"
            case .friendsOnly: return "person.2.fill"
            }
        }
    }
    
    init(userId: String, title: String, theme: WishlistTheme = .birthday,
         privacy: WishlistPrivacy = .private, description: String? = nil) {
        self.userId = userId
        self.title = title
        self.theme = theme
        self.privacy = privacy
        self.description = description
        self.sharedWith = []
        self.isActive = true
        self.createdAt = Date()
        self.updatedAt = Date()
    }
    
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        
        id = try container.decodeIfPresent(String.self, forKey: .id)
        userId = try container.decode(String.self, forKey: .userId)
        title = try container.decode(String.self, forKey: .title)
        description = try container.decodeIfPresent(String.self, forKey: .description)
        theme = try container.decode(WishlistTheme.self, forKey: .theme)
        privacy = try container.decode(WishlistPrivacy.self, forKey: .privacy)
        sharedWith = try container.decodeIfPresent([String].self, forKey: .sharedWith) ?? []
        isActive = try container.decodeIfPresent(Bool.self, forKey: .isActive) ?? true
        
        if let timestamp = try? container.decode(Timestamp.self, forKey: .createdAt) {
            createdAt = timestamp.dateValue()
        } else {
            createdAt = try container.decode(Date.self, forKey: .createdAt)
        }
        
        if let timestamp = try? container.decode(Timestamp.self, forKey: .updatedAt) {
            updatedAt = timestamp.dateValue()
        } else {
            updatedAt = try container.decode(Date.self, forKey: .updatedAt)
        }
    }
    
    enum CodingKeys: String, CodingKey {
        case id
        case userId
        case title
        case description
        case theme
        case privacy
        case sharedWith
        case isActive
        case createdAt
        case updatedAt
    }
}
