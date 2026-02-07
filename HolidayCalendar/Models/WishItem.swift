import Foundation
import FirebaseFirestore

struct WishItem: Identifiable, Codable {
    @DocumentID var id: String?
    var wishlistId: String
    var title: String
    var description: String?
    var link: String?
    var priority: Priority
    var isReserved: Bool
    var reservedBy: String?
    var reservedAt: Date?
    var reservedUserName: String?
    var isGifted: Bool
    var giftedAt: Date?
    var isArchived: Bool
    var createdAt: Date
    var updatedAt: Date
    var images: [String]?
    
    enum Priority: String, Codable, CaseIterable {
        case low = "Низкий"
        case medium = "Средний"
        case high = "Высокий"
        case critical = "Очень важно"
        
        var color: String {
            switch self {
            case .low: return "green"
            case .medium: return "blue"
            case .high: return "orange"
            case .critical: return "red"
            }
        }
        
        var icon: String {
            switch self {
            case .low: return "arrow.down.circle"
            case .medium: return "equal.circle"
            case .high: return "arrow.up.circle"
            case .critical: return "exclamationmark.circle"
            }
        }
    }
    
    init(wishlistId: String, title: String, description: String? = nil, link: String? = nil,
         priority: Priority = .medium) { 
        self.wishlistId = wishlistId
        self.title = title
        self.description = description
        self.link = link
        self.priority = priority
        self.isReserved = false
        self.reservedBy = nil
        self.reservedAt = nil
        self.reservedUserName = nil
        self.isGifted = false
        self.giftedAt = nil
        self.isArchived = false
        self.createdAt = Date()
        self.updatedAt = Date()
        self.images = []
    }
    
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        
        id = try container.decodeIfPresent(String.self, forKey: .id)
        wishlistId = try container.decode(String.self, forKey: .wishlistId)
        title = try container.decode(String.self, forKey: .title)
        description = try container.decodeIfPresent(String.self, forKey: .description)
        link = try container.decodeIfPresent(String.self, forKey: .link)
        priority = try container.decode(Priority.self, forKey: .priority)
        images = try container.decodeIfPresent([String].self, forKey: .images)
        isReserved = try container.decodeIfPresent(Bool.self, forKey: .isReserved) ?? false
        reservedBy = try container.decodeIfPresent(String.self, forKey: .reservedBy)
        isGifted = try container.decodeIfPresent(Bool.self, forKey: .isGifted) ?? false
        isArchived = try container.decodeIfPresent(Bool.self, forKey: .isArchived) ?? false
        
        if let timestamp = try? container.decode(Timestamp.self, forKey: .reservedAt) {
            reservedAt = timestamp.dateValue()
        } else {
            reservedAt = try container.decodeIfPresent(Date.self, forKey: .reservedAt)
        }
        
        if let timestamp = try? container.decode(Timestamp.self, forKey: .giftedAt) {
            giftedAt = timestamp.dateValue()
        } else {
            giftedAt = try container.decodeIfPresent(Date.self, forKey: .giftedAt)
        }
        
        reservedUserName = try container.decodeIfPresent(String.self, forKey: .reservedUserName)
        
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
    
    var status: ItemStatus {
        if isArchived {
            return .archived
        } else if isGifted {
            return .gifted
        } else if isReserved {
            return .reserved
        } else {
            return .available
        }
    }
    
    enum ItemStatus {
        case available
        case reserved
        case gifted
        case archived
        
        var description: String {
            switch self {
            case .available: return "Доступно"
            case .reserved: return "Забронировано"
            case .gifted: return "Подарено"
            case .archived: return "Архивировано"
            }
        }
        
        var color: String {
            switch self {
            case .available: return "green"
            case .reserved: return "orange"
            case .gifted: return "gray"
            case .archived: return "brown"
            }
        }
        
        var icon: String {
            switch self {
            case .available: return "checkmark.circle"
            case .reserved: return "hand.raised"
            case .gifted: return "gift.fill"
            case .archived: return "archivebox"
            }
        }
    }
    
    enum CodingKeys: String, CodingKey {
        case id
        case wishlistId
        case title
        case description
        case link
        case priority
        case images
        case isReserved
        case reservedBy
        case reservedAt
        case reservedUserName
        case isGifted
        case giftedAt
        case isArchived
        case createdAt
        case updatedAt
    }
}
