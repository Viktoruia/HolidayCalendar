import Foundation
import FirebaseFirestore

struct AppUser: Identifiable, Codable, Equatable {
    @DocumentID var id: String?
    let uid: String
    let email: String
    var name: String
    var profileImageUrl: String?
    var birthDate: Date?
    var friends: [String] = []
    var createdAt: Date
    var updatedAt: Date
    var isProfileSetup: Bool
    
    init(uid: String, email: String, name: String, profileImageUrl: String? = nil, birthDate: Date? = nil) {
        self.uid = uid
        self.email = email
        self.name = name
        self.profileImageUrl = profileImageUrl
        self.birthDate = birthDate
        self.createdAt = Date()
        self.updatedAt = Date()
        self.isProfileSetup = false
    }
    
    enum CodingKeys: String, CodingKey {
        case id
        case uid
        case email
        case name
        case profileImageUrl
        case birthDate
        case friends
        case createdAt
        case updatedAt
        case isProfileSetup
    }
    
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        
        id = try container.decodeIfPresent(String.self, forKey: .id)
        uid = try container.decode(String.self, forKey: .uid)
        email = try container.decode(String.self, forKey: .email)
        name = try container.decode(String.self, forKey: .name)
        profileImageUrl = try container.decodeIfPresent(String.self, forKey: .profileImageUrl)
        friends = try container.decodeIfPresent([String].self, forKey: .friends) ?? []
        isProfileSetup = try container.decodeIfPresent(Bool.self, forKey: .isProfileSetup) ?? false
        
        do {
            if let timestamp = try container.decodeIfPresent(Timestamp.self, forKey: .birthDate) {
                birthDate = timestamp.dateValue()
            } else {
                birthDate = try container.decodeIfPresent(Date.self, forKey: .birthDate)
            }
        } catch {
            throw DecodingError.dataCorruptedError(forKey: .birthDate, in: container, debugDescription: "Ошибка декодирования даты рождения")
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
        try container.encode(uid, forKey: .uid)
        try container.encode(email, forKey: .email)
        try container.encode(name, forKey: .name)
        try container.encodeIfPresent(profileImageUrl, forKey: .profileImageUrl)
        
        if let birthDate = birthDate {
            try container.encode(Timestamp(date: birthDate), forKey: .birthDate)
        }
        
        try container.encode(friends, forKey: .friends)
        try container.encode(Timestamp(date: createdAt), forKey: .createdAt)
        try container.encode(Timestamp(date: updatedAt), forKey: .updatedAt)
        try container.encode(isProfileSetup, forKey: .isProfileSetup)
    }
}

extension AppUser {
    var formattedBirthDate: String {
        guard let birthDate = birthDate else {
            return "Дата рождения не указана"
        }
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.locale = Locale(identifier: "ru_RU")
        return formatter.string(from: birthDate)
    }
    
    var hasBirthDate: Bool {
        return birthDate != nil
    }
    
    var initials: String {
        let names = name.trimmingCharacters(in: .whitespacesAndNewlines).split(separator: " ")
        
        if names.count >= 2 {
            let firstChar = names.first?.first ?? Character("?")
            let lastChar = names.last?.first ?? Character("?")
            return "\(firstChar)\(lastChar)".uppercased()
        }
        
        if let firstChar = name.trimmingCharacters(in: .whitespacesAndNewlines).first {
            return String(firstChar).uppercased()
        }
        
        return "??"
    }
    
    var age: Int? {
        guard let birthDate = birthDate else { return nil }
        let calendar = Calendar.current
        let now = Date()
        let ageComponents = calendar.dateComponents([.year], from: birthDate, to: now)
        return ageComponents.year
    }
    
    var isBirthdayToday: Bool {
        guard let birthDate = birthDate else { return false }
        let calendar = Calendar.current
        let now = Date()
        
        let birthComponents = calendar.dateComponents([.month, .day], from: birthDate)
        let nowComponents = calendar.dateComponents([.month, .day], from: now)
        
        return birthComponents.month == nowComponents.month &&
               birthComponents.day == nowComponents.day
    }
    
    var daysUntilBirthday: Int? {
        guard let birthDate = birthDate else { return nil }
        
        let calendar = Calendar.current
        let now = Date()
        
        let birthDay = calendar.component(.day, from: birthDate)
        let birthMonth = calendar.component(.month, from: birthDate)
        let currentYear = calendar.component(.year, from: now)
        
        var components = DateComponents()
        components.year = currentYear
        components.month = birthMonth
        components.day = birthDay
        
        guard let thisYearBirthday = calendar.date(from: components) else { return nil }
        
        if thisYearBirthday < now {
            components.year = currentYear + 1
            guard let nextYearBirthday = calendar.date(from: components) else { return nil }
            return calendar.dateComponents([.day], from: now, to: nextYearBirthday).day
        } else {
            return calendar.dateComponents([.day], from: now, to: thisYearBirthday).day
        }
    }
    
    var shortInfo: String {
        var info = ""
        
        if let age = age {
            info += "\(age) лет"
        }
        
        if let daysUntilBirthday = daysUntilBirthday {
            if !info.isEmpty { info += " • " }
            info += "ДР через \(daysUntilBirthday) дн."
        }
        
        return info.isEmpty ? "Информация не указана" : info
    }
}

extension AppUser {
    mutating func updateProfile(name: String? = nil, birthDate: Date? = nil, profileImageUrl: String? = nil) {
        if let name = name {
            self.name = name
        }
        
        if let birthDate = birthDate {
            self.birthDate = birthDate
        }
        
        if let profileImageUrl = profileImageUrl {
            self.profileImageUrl = profileImageUrl
        }
        
        self.updatedAt = Date()
        self.isProfileSetup = true
    }
    
    mutating func addFriend(_ friendId: String) {
        if !friends.contains(friendId) {
            friends.append(friendId)
            updatedAt = Date()
        }
    }
    
    mutating func removeFriend(_ friendId: String) {
        friends.removeAll { $0 == friendId }
        updatedAt = Date()
    }
}

extension AppUser: Hashable {
    func hash(into hasher: inout Hasher) {
        hasher.combine(uid)
    }
}
