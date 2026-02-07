import Foundation

extension AppUser {
    var initials: String {
        let names = name.trimmingCharacters(in: .whitespacesAndNewlines).split(separator: " ")
        
        if names.count >= 2 {
            if let firstName = names.first, let lastName = names.last,
               let firstChar = firstName.first, let lastChar = lastName.first {
                return "\(firstChar)\(lastChar)".uppercased()
            }
        }

        if !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
            let firstTwoChars = String(trimmedName.prefix(2))
            return firstTwoChars.uppercased()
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

    var formattedBirthDateString: String? {
        guard let birthDate = birthDate else { return nil }
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.locale = Locale(identifier: "ru_RU")
        return formatter.string(from: birthDate)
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
            let days = calendar.dateComponents([.day], from: now, to: nextYearBirthday).day
            return days
        } else {
            let days = calendar.dateComponents([.day], from: now, to: thisYearBirthday).day
            return days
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

