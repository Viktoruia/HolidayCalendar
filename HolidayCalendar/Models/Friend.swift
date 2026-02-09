import Foundation
import FirebaseFirestore

struct Friend: Identifiable, Codable, Hashable {
    @DocumentID var id: String?
    let userId: String
    var name: String
    var birthDate: Date
    var photoURL: String?
    var notes: String?
    var category: FriendCategory
    var isFavorite: Bool
    var email: String?
    var friendUserId: String?
    var phoneNumber: String?
    var createdAt: Date
    var updatedAt: Date
    var lastContactDate: Date?
    var isArchived: Bool
    
    enum FriendCategory: String, Codable, CaseIterable {
        case family = "Семья"
        case friends = "Друзья"
        case colleagues = "Коллеги"
        case classmates = "Одноклассники"
        case relatives = "Родственники"
        case other = "Другие"
        
        var icon: String {
            switch self {
            case .family: return "house.fill"
            case .friends: return "person.2.fill"
            case .colleagues: return "briefcase.fill"
            case .classmates: return "graduationcap.fill"
            case .relatives: return "person.3.fill"
            case .other: return "person.fill"
            }
        }
        
        var color: Color {
            switch self {
            case .family: return .red
            case .friends: return .blue
            case .colleagues: return .green
            case .classmates: return .purple
            case .relatives: return .orange
            case .other: return .gray
            }
        }
        
        var colorName: String {
            switch self {
            case .family: return "red"
            case .friends: return "blue"
            case .colleagues: return "green"
            case .classmates: return "purple"
            case .relatives: return "orange"
            case .other: return "gray"
            }
        }
    }
    
    init(
        userId: String,
        name: String,
        birthDate: Date,
        photoURL: String? = nil,
        notes: String? = nil,
        category: FriendCategory = .friends,
        isFavorite: Bool = false,
        email: String? = nil,
        friendUserId: String? = nil,
        phoneNumber: String? = nil,
        isArchived: Bool = false
    ) {
        self.userId = userId
        self.name = name
        self.birthDate = birthDate
        self.photoURL = photoURL
        self.notes = notes
        self.category = category
        self.isFavorite = isFavorite
        self.email = email
        self.friendUserId = friendUserId
        self.phoneNumber = phoneNumber
        self.createdAt = Date()
        self.updatedAt = Date()
        self.isArchived = isArchived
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
        case phoneNumber
        case createdAt
        case updatedAt
        case lastContactDate
        case isArchived
    }
    
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        
        id = try container.decodeIfPresent(String.self, forKey: .id)
        userId = try container.decode(String.self, forKey: .userId)
        name = try container.decode(String.self, forKey: .name)
        photoURL = try container.decodeIfPresent(String.self, forKey: .photoURL)
        notes = try container.decodeIfPresent(String.self, forKey: .notes)
        category = try container.decode(FriendCategory.self, forKey: .category)
        isFavorite = try container.decodeIfPresent(Bool.self, forKey: .isFavorite) ?? false
        email = try container.decodeIfPresent(String.self, forKey: .email)
        friendUserId = try container.decodeIfPresent(String.self, forKey: .friendUserId)
        phoneNumber = try container.decodeIfPresent(String.self, forKey: .phoneNumber)
        lastContactDate = try container.decodeIfPresent(Date.self, forKey: .lastContactDate)
        isArchived = try container.decodeIfPresent(Bool.self, forKey: .isArchived) ?? false
        
        do {
            if let timestamp = try container.decodeIfPresent(Timestamp.self, forKey: .birthDate) {
                birthDate = timestamp.dateValue()
            } else {
                birthDate = try container.decode(Date.self, forKey: .birthDate)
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
        try container.encode(userId, forKey: .userId)
        try container.encode(name, forKey: .name)
        try container.encode(Timestamp(date: birthDate), forKey: .birthDate)
        try container.encodeIfPresent(photoURL, forKey: .photoURL)
        try container.encodeIfPresent(notes, forKey: .notes)
        try container.encode(category, forKey: .category)
        try container.encode(isFavorite, forKey: .isFavorite)
        try container.encodeIfPresent(email, forKey: .email)
        try container.encodeIfPresent(friendUserId, forKey: .friendUserId)
        try container.encodeIfPresent(phoneNumber, forKey: .phoneNumber)
        try container.encode(Timestamp(date: createdAt), forKey: .createdAt)
        try container.encode(Timestamp(date: updatedAt), forKey: .updatedAt)
        try container.encodeIfPresent(lastContactDate, forKey: .lastContactDate)
        try container.encode(isArchived, forKey: .isArchived)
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
    
    var isAppUser: Bool {
        return friendUserId != nil
    }
    
    var isRegisteredUser: Bool {
        return friendUserId != nil
    }
    
    var age: Int? {
        let calendar = Calendar.current
        let now = Date()
        let ageComponents = calendar.dateComponents([.year], from: birthDate, to: now)
        return ageComponents.year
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
        return max(0, difference.day ?? 0)
    }
    
    var isBirthdayToday: Bool {
        let calendar = Calendar.current
        let today = Date()
        
        let todayComponents = calendar.dateComponents([.month, .day], from: today)
        let birthdayComponents = calendar.dateComponents([.month, .day], from: birthDate)
        
        return todayComponents.month == birthdayComponents.month &&
               todayComponents.day == birthdayComponents.day
    }
    
    var isBirthdaySoon: Bool {
        return daysUntilBirthday <= 30
    }
    
    var formattedBirthDate: String {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.locale = Locale(identifier: "ru_RU")
        return formatter.string(from: birthDate)
    }
    
    var birthDayAndMonth: String {
        let calendar = Calendar.current
        let components = calendar.dateComponents([.day, .month], from: birthDate)
        
        let day = components.day ?? 1
        let month = components.month ?? 1
        
        let monthFormatter = DateFormatter()
        monthFormatter.locale = Locale(identifier: "ru_RU")
        let monthName = monthFormatter.monthSymbols[month - 1]
        
        return "\(day) \(monthName)"
    }
    
    var zodiacSign: String {
        let calendar = Calendar.current
        let components = calendar.dateComponents([.month, .day], from: birthDate)
        guard let month = components.month, let day = components.day else {
            return "Неизвестно"
        }
        
        switch (month, day) {
        case (3, 21...31), (4, 1...19):
            return "♈ Овен"
        case (4, 20...30), (5, 1...20):
            return "♉ Телец"
        case (5, 21...31), (6, 1...20):
            return "♊ Близнецы"
        case (6, 21...30), (7, 1...22):
            return "♋ Рак"
        case (7, 23...31), (8, 1...22):
            return "♌ Лев"
        case (8, 23...31), (9, 1...22):
            return "♍ Дева"
        case (9, 23...30), (10, 1...22):
            return "♎ Весы"
        case (10, 23...31), (11, 1...21):
            return "♏ Скорпион"
        case (11, 22...30), (12, 1...21):
            return "♐ Стрелец"
        case (12, 22...31), (1, 1...19):
            return "♑ Козерог"
        case (1, 20...31), (2, 1...18):
            return "♒ Водолей"
        case (2, 19...29), (3, 1...20):
            return "♓ Рыбы"
        default:
            return "Неизвестно"
        }
    }
    
    var daysSinceLastContact: Int? {
        guard let lastContactDate = lastContactDate else { return nil }
        let calendar = Calendar.current
        let today = Date()
        let difference = calendar.dateComponents([.day], from: lastContactDate, to: today)
        return difference.day ?? 0
    }
    
    var shouldContact: Bool {
        guard let daysSince = daysSinceLastContact else { return true }
        return daysSince > 30
    }
    
    var shortInfo: String {
        var info = [String]()
        
        if let age = age {
            info.append("\(age) лет")
        }
        
        info.append("ДР через \(daysUntilBirthday) дн.")
        
        if isBirthdayToday {
            info.append("🎂 Сегодня!")
        }
        
        return info.joined(separator: " • ")
    }
    
    mutating func update(
        name: String? = nil,
        birthDate: Date? = nil,
        photoURL: String? = nil,
        notes: String? = nil,
        category: FriendCategory? = nil,
        isFavorite: Bool? = nil,
        email: String? = nil,
        phoneNumber: String? = nil
    ) {
        if let name = name {
            self.name = name
        }
        
        if let birthDate = birthDate {
            self.birthDate = birthDate
        }
        
        if let photoURL = photoURL {
            self.photoURL = photoURL
        }
        
        if let notes = notes {
            self.notes = notes
        }
        
        if let category = category {
            self.category = category
        }
        
        if let isFavorite = isFavorite {
            self.isFavorite = isFavorite
        }
        
        if let email = email {
            self.email = email
        }
        
        if let phoneNumber = phoneNumber {
            self.phoneNumber = phoneNumber
        }
        
        self.updatedAt = Date()
    }
    
    mutating func markAsContacted() {
        lastContactDate = Date()
        updatedAt = Date()
    }
    
    mutating func toggleFavorite() {
        isFavorite.toggle()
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
    
    static func sortByBirthday(_ friends: [Friend]) -> [Friend] {
        let today = Date()
        let calendar = Calendar.current
        
        return friends.sorted { friend1, friend2 in
            if friend1.isBirthdayToday && !friend2.isBirthdayToday {
                return true
            } else if !friend1.isBirthdayToday && friend2.isBirthdayToday {
                return false
            }
            
            if friend1.daysUntilBirthday != friend2.daysUntilBirthday {
                return friend1.daysUntilBirthday < friend2.daysUntilBirthday
            }
            
            return friend1.name < friend2.name
        }
    }
    
    static func filterByCategory(_ friends: [Friend], category: FriendCategory) -> [Friend] {
        return friends.filter { $0.category == category }
    }
    
    static func filterBySearchText(_ friends: [Friend], searchText: String) -> [Friend] {
        guard !searchText.isEmpty else { return friends }
        
        let searchLower = searchText.lowercased()
        
        return friends.filter { friend in
            friend.name.lowercased().contains(searchLower) ||
            (friend.email?.lowercased().contains(searchLower) ?? false) ||
            (friend.phoneNumber?.lowercased().contains(searchLower) ?? false) ||
            (friend.notes?.lowercased().contains(searchLower) ?? false)
        }
    }
}

extension Friend {
    var calendarInfo: (date: Date, title: String, color: String) {
        let currentYear = Calendar.current.component(.year, from: Date())
        var components = Calendar.current.dateComponents([.month, .day], from: birthDate)
        components.year = currentYear
        let birthdayThisYear = Calendar.current.date(from: components) ?? birthDate
        
        return (
            date: birthdayThisYear,
            title: "🎂 \(name)",
            color: category.colorName
        )
    }
}

#if canImport(SwiftUI)
import SwiftUI
#endif
