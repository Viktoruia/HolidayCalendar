import SwiftUI

struct FriendRow: View {
    let friend: Friend
    
    var body: some View {
        HStack(spacing: 12) {
            ZStack {
                Circle()
                    .fill(avatarColor)
                    .frame(width: 44, height: 44)
                
                if friend.isBirthdayToday {
                    Text("🎂")
                        .font(.title3)
                } else {
                    Text(friend.initials)
                        .font(.headline)
                        .fontWeight(.semibold)
                        .foregroundColor(avatarTextColor)
                }
            }
            
            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 4) {
                    Text(friend.name)
                        .font(.body)
                        .fontWeight(.medium)
                        .lineLimit(1)
                    
                    if friend.isFavorite {
                        Image(systemName: "star.fill")
                            .font(.caption2)
                            .foregroundColor(.yellow)
                    }
                }
                
                if !friend.zodiacSign.isEmpty && friend.zodiacSign != "Неизвестно" {
                    Text(friend.zodiacSign)
                        .font(.caption2)
                        .foregroundColor(.purple)
                }
                
                HStack(spacing: 6) {
                    Image(systemName: friend.category.icon)
                        .font(.caption2)
                        .foregroundColor(.secondary)
                    
                    Text(friend.category.rawValue)
                        .font(.caption)
                        .foregroundColor(.secondary)
                    
                    if let email = friend.email {
                        Text("•")
                            .font(.caption)
                            .foregroundColor(.secondary)
                        Text(email)
                            .font(.caption)
                            .foregroundColor(.blue)
                            .lineLimit(1)
                    }
                }
            }
            
            Spacer()
            
            VStack(alignment: .trailing, spacing: 4) {
                Text(formattedBirthDate)
                    .font(.caption)
                    .foregroundColor(.secondary)
                
                birthdayCountdownBadge
            }
        }
        .padding(.vertical, 6)
        .contentShape(Rectangle())
    }
    
    private var avatarColor: Color {
        if friend.isBirthdayToday {
            return Color.red.opacity(0.2)
        } else if friend.daysUntilBirthday <= 7 {
            return Color.orange.opacity(0.2)
        } else {
            return friend.category.color.opacity(0.2)
        }
    }
    
    private var avatarTextColor: Color {
        if friend.isBirthdayToday {
            return .red
        } else if friend.daysUntilBirthday <= 7 {
            return .orange
        } else {
            return friend.category.color
        }
    }
    
    private var formattedBirthDate: String {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.locale = Locale(identifier: "ru_RU")
        return formatter.string(from: friend.birthDate)
    }
    
    private var birthdayCountdownBadge: some View {
        Group {
            if friend.isBirthdayToday {
                Text("🎂 Сегодня!")
                    .font(.caption2)
                    .foregroundColor(.red)
                    .fontWeight(.bold)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(Color.red.opacity(0.1))
                    .cornerRadius(4)
            } else if friend.daysUntilBirthday <= 7 {
                Text("Через \(friend.daysUntilBirthday) дн.")
                    .font(.caption2)
                    .foregroundColor(.orange)
                    .fontWeight(.medium)
            } else {
                Text("Через \(friend.daysUntilBirthday) дн.")
                    .font(.caption2)
                    .foregroundColor(.blue)
            }
        }
    }
}
