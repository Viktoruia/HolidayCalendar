import Foundation
import FirebaseFirestore

struct WishItem: Identifiable, Codable, Hashable {
    @DocumentID var id: String?
    var wishlistId: String
    var title: String
    var description: String?
    var link: String?
    var priority: Priority
    var images: [String]?
    var isReserved: Bool
    var reservedBy: String?
    var reservedAt: Date?
    var reservedUserName: String?
    var isGifted: Bool
    var giftedAt: Date?
    var isArchived: Bool
    var createdAt: Date
    var updatedAt: Date
    
    enum Priority: String, Codable, CaseIterable {
        case low = "Низкий"
        case medium = "Средний"
        case high = "Высокий"
        case critical = "Очень важно"
        
        var color: Color {
            switch self {
            case .low: return .green
            case .medium: return .blue
            case .high: return .orange
            case .critical: return .red
            }
        }
        
        var colorName: String {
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
    
    enum Status {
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
        
        var color: Color {
            switch self {
            case .available: return .green
            case .reserved: return .orange
            case .gifted: return .gray
            case .archived: return .brown
            }
        }
        
        var colorName: String {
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
    
    init(
        wishlistId: String,
        title: String,
        description: String? = nil,
        link: String? = nil,
        priority: Priority = .medium
    ) {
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
    
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        
        id = try container.decodeIfPresent(String.self, forKey: .id)
        wishlistId = try container.decode(String.self, forKey: .wishlistId)
        title = try container.decode(String.self, forKey: .title)
        description = try container.decodeIfPresent(String.self, forKey: .description)
        link = try container.decodeIfPresent(String.self, forKey: .link)
        priority = try container.decode(Priority.self, forKey: .priority)
        images = try container.decodeIfPresent([String].self, forKey: .images) ?? []
        isReserved = try container.decodeIfPresent(Bool.self, forKey: .isReserved) ?? false
        reservedBy = try container.decodeIfPresent(String.self, forKey: .reservedBy)
        isGifted = try container.decodeIfPresent(Bool.self, forKey: .isGifted) ?? false
        giftedAt = try container.decodeIfPresent(Date.self, forKey: .giftedAt)
        isArchived = try container.decodeIfPresent(Bool.self, forKey: .isArchived) ?? false
        reservedUserName = try container.decodeIfPresent(String.self, forKey: .reservedUserName)
        
        do {
            if let timestamp = try container.decodeIfPresent(Timestamp.self, forKey: .reservedAt) {
                reservedAt = timestamp.dateValue()
            } else {
                reservedAt = try container.decodeIfPresent(Date.self, forKey: .reservedAt)
            }
        } catch {
            throw DecodingError.dataCorruptedError(forKey: .reservedAt, in: container, debugDescription: "Ошибка декодирования даты бронирования")
        }
        
        do {
            if let timestamp = try container.decodeIfPresent(Timestamp.self, forKey: .giftedAt) {
                giftedAt = timestamp.dateValue()
            } else {
                giftedAt = try container.decodeIfPresent(Date.self, forKey: .giftedAt)
            }
        } catch {
            throw DecodingError.dataCorruptedError(forKey: .giftedAt, in: container, debugDescription: "Ошибка декодирования даты дарения")
        }
        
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
        try container.encode(wishlistId, forKey: .wishlistId)
        try container.encode(title, forKey: .title)
        try container.encodeIfPresent(description, forKey: .description)
        try container.encodeIfPresent(link, forKey: .link)
        try container.encode(priority, forKey: .priority)
        try container.encodeIfPresent(images, forKey: .images)
        try container.encode(isReserved, forKey: .isReserved)
        try container.encodeIfPresent(reservedBy, forKey: .reservedBy)
        try container.encodeIfPresent(reservedUserName, forKey: .reservedUserName)
        try container.encode(isGifted, forKey: .isGifted)
        try container.encode(isArchived, forKey: .isArchived)
        
        if let reservedAt = reservedAt {
            try container.encode(Timestamp(date: reservedAt), forKey: .reservedAt)
        }
        
        if let giftedAt = giftedAt {
            try container.encode(Timestamp(date: giftedAt), forKey: .giftedAt)
        }
        
        try container.encode(Timestamp(date: createdAt), forKey: .createdAt)
        try container.encode(Timestamp(date: updatedAt), forKey: .updatedAt)
    }
    
    var status: Status {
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
    
    var isAvailable: Bool {
        return !isReserved && !isGifted && !isArchived
    }
    
    var hasLink: Bool {
        return link != nil && !link!.isEmpty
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
    
    var formattedReservedAt: String? {
        guard let reservedAt = reservedAt else { return nil }
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .short
        formatter.locale = Locale(identifier: "ru_RU")
        return formatter.string(from: reservedAt)
    }
    
    var formattedGiftedAt: String? {
        guard let giftedAt = giftedAt else { return nil }
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .short
        formatter.locale = Locale(identifier: "ru_RU")
        return formatter.string(from: giftedAt)
    }
    
    mutating func update(
        title: String? = nil,
        description: String? = nil,
        link: String? = nil,
        priority: Priority? = nil
    ) {
        if let title = title {
            self.title = title
        }
        
        if let description = description {
            self.description = description
        }
        
        if let link = link {
            self.link = link
        }
        
        if let priority = priority {
            self.priority = priority
        }
        
        self.updatedAt = Date()
    }
    
    mutating func reserve(by userId: String, userName: String) {
        isReserved = true
        reservedBy = userId
        reservedUserName = userName
        reservedAt = Date()
        updatedAt = Date()
    }
    
    mutating func unreserve() {
        isReserved = false
        reservedBy = nil
        reservedUserName = nil
        reservedAt = nil
        updatedAt = Date()
    }
    
    mutating func markAsGifted() {
        isGifted = true
        giftedAt = Date()
        updatedAt = Date()
    }
    
    mutating func archive() {
        isArchived = true
        updatedAt = Date()
    }
    
    mutating func restore() {
        isArchived = false
        updatedAt = Date()
    }
    
    mutating func addImage(_ imageUrl: String) {
        if images == nil {
            images = []
        }
        images?.append(imageUrl)
        updatedAt = Date()
    }
    
    mutating func removeImage(at index: Int) {
        images?.remove(at: index)
        updatedAt = Date()
    }
    
    var isValidURL: Bool {
        guard let link = link, !link.isEmpty else { return false }
        return link.hasPrefix("http://") || link.hasPrefix("https://")
    }
    
    func normalizedLink() -> String? {
        guard let link = link, !link.isEmpty else { return nil }
        if link.hasPrefix("http://") || link.hasPrefix("https://") {
            return link
        }
        return "https://\(link)"
    }
}

#if canImport(SwiftUI)
import SwiftUI
#endif
