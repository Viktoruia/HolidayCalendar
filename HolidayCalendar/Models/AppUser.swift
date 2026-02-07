import Foundation
import FirebaseFirestore

struct AppUser: Identifiable, Codable {
    @DocumentID var id: String?
    let uid: String
    let email: String
    var name: String
    var profileImageUrl: String?
    var birthDate: Date?
    var friends: [String] = []
    var createdAt: Date = Date()
    var isProfileSetup: Bool = false
    var updatedAt: Date = Date()
    
    enum CodingKeys: String, CodingKey {
        case id
        case uid
        case email
        case name
        case profileImageUrl
        case birthDate
        case friends
        case createdAt
        case isProfileSetup
        case updatedAt
    }
    
    init(uid: String, email: String, name: String, profileImageUrl: String? = nil, birthDate: Date? = nil) {
        self.uid = uid
        self.email = email
        self.name = name
        self.profileImageUrl = profileImageUrl
        self.birthDate = birthDate
    }
    
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decodeIfPresent(String.self, forKey: .id)
        uid = try container.decode(String.self, forKey: .uid)
        email = try container.decode(String.self, forKey: .email)
        name = try container.decode(String.self, forKey: .name)
        profileImageUrl = try container.decodeIfPresent(String.self, forKey: .profileImageUrl)
        
        if let timestamp = try container.decodeIfPresent(Timestamp.self, forKey: .birthDate) {
            birthDate = timestamp.dateValue()
        } else {
            birthDate = nil
        }
        
        friends = try container.decodeIfPresent([String].self, forKey: .friends) ?? []
        
        if let timestamp = try container.decodeIfPresent(Timestamp.self, forKey: .createdAt) {
            createdAt = timestamp.dateValue()
        }
        
        if let timestamp = try container.decodeIfPresent(Timestamp.self, forKey: .updatedAt) {
            updatedAt = timestamp.dateValue()
        }
        
        isProfileSetup = try container.decodeIfPresent(Bool.self, forKey: .isProfileSetup) ?? false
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
}
