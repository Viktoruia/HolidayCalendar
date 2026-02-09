import Foundation
import FirebaseFirestore

struct Wishlist: Identifiable, Codable, Hashable {
    @DocumentID var id: String?
    let userId: String
    var title: String
    var description: String?
    var theme: WishlistTheme
    var privacy: WishlistPrivacy
    var sharedWith: [String]
    var isActive: Bool
    var createdAt: Date
    var updatedAt: Date
    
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
        
        var color: Color {
            switch self {
            case .birthday: return .red
            case .wedding: return .pink
            case .anniversary: return .purple
            case .newYear: return .blue
            case .christmas: return .green
            case .housewarming: return .orange
            case .travel: return .cyan
            case .hobbies: return .yellow
            case .other: return .gray
            }
        }
        
        var colorName: String {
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
    
    init(
        userId: String,
        title: String,
        theme: WishlistTheme = .birthday,
        privacy: WishlistPrivacy = .private,
        description: String? = nil
    ) {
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
        
        do {
            if let timestamp = try container.decodeIfPresent(Timestamp.self, forKey: .createdAt) {
                createdAt = timestamp.dateValue()
            } else {
                createdAt = try container.decode(Date.self, forKey: .createdAt)
            }
        } catch {
            throw DecodingError.dataCorruptedError(forKey: .createdAt, in: container, debugDescription: "Ошибка декодирования даты создания")
        }
        
        do {
            if let timestamp = try container.decodeIfPresent(Timestamp.self, forKey: .updatedAt) {
                updatedAt = timestamp.dateValue()
            } else {
                updatedAt = try container.decode(Date.self, forKey: .updatedAt)
            }
        } catch {
            throw DecodingError.dataCorruptedError(forKey: .updatedAt, in: container, debugDescription: "Ошибка декодирования даты обновления")
        }
    }
    
    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        
        try container.encodeIfPresent(id, forKey: .id)
        try container.encode(userId, forKey: .userId)
        try container.encode(title, forKey: .title)
        try container.encodeIfPresent(description, forKey: .description)
        try container.encode(theme, forKey: .theme)
        try container.encode(privacy, forKey: .privacy)
        try container.encode(sharedWith, forKey: .sharedWith)
        try container.encode(isActive, forKey: .isActive)
        try container.encode(Timestamp(date: createdAt), forKey: .createdAt)
        try container.encode(Timestamp(date: updatedAt), forKey: .updatedAt)
    }
    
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
    
    var formattedCreatedAt: String {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .short
        formatter.locale = Locale(identifier: "ru_RU")
        return formatter.string(from: createdAt)
    }
    
    var formattedUpdatedAt: String {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .short
        formatter.locale = Locale(identifier: "ru_RU")
        return formatter.string(from: updatedAt)
    }
    
    mutating func update(
        title: String? = nil,
        description: String? = nil,
        theme: WishlistTheme? = nil,
        privacy: WishlistPrivacy? = nil
    ) {
        if let title = title {
            self.title = title
        }
        
        if let description = description {
            self.description = description
        }
        
        if let theme = theme {
            self.theme = theme
        }
        
        if let privacy = privacy {
            self.privacy = privacy
        }
        
        self.updatedAt = Date()
    }
    
    mutating func softDelete() {
        isActive = false
        updatedAt = Date()
    }
    
    mutating func restore() {
        isActive = true
        updatedAt = Date()
    }
    
    mutating func addToSharedWith(_ userId: String) {
        if !sharedWith.contains(userId) {
            sharedWith.append(userId)
            updatedAt = Date()
        }
    }
    
    mutating func removeFromSharedWith(_ userId: String) {
        sharedWith.removeAll { $0 == userId }
        updatedAt = Date()
    }
    
    func isSharedWith(_ userId: String) -> Bool {
        return sharedWith.contains(userId)
    }
}

#if canImport(SwiftUI)
import SwiftUI
#endif
