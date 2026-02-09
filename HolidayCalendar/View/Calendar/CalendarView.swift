import SwiftUI

struct CalendarView: View {
    @EnvironmentObject private var viewModel: FriendViewModel
    @State private var selectedDate = Date()
    @State private var errorMessage: String?
    @State private var isLoading = false
    
    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 20) {
                    if !viewModel.friends.isEmpty {
                        upcomingBirthdaysSection
                    }
                    
                    if !viewModel.birthdaysToday.isEmpty {
                        birthdaysTodaySection
                    }
                    
                    calendarSection
                    
                    statisticsSection
                }
                .padding(.vertical)
            }
            .navigationTitle("Календарь")
            .refreshable {
                await loadData()
            }
            .onAppear {
                Task {
                    await loadData()
                }
            }
            .alert("Ошибка", isPresented: .constant(errorMessage != nil)) {
                Button("OK") {
                    errorMessage = nil
                }
            } message: {
                if let errorMessage = errorMessage {
                    Text(errorMessage)
                }
            }
        }
    }
    
    private var upcomingBirthdaysSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Ближайшие дни рождения")
                .font(.headline)
                .padding(.horizontal)
            
            if viewModel.upcomingBirthdays.isEmpty {
                Text("Ближайшие дни рождения не найдены")
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .padding(.horizontal)
            } else {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 15) {
                        ForEach(viewModel.upcomingBirthdays.prefix(5)) { friend in
                            BirthdayCard(friend: friend)
                        }
                    }
                    .padding(.horizontal)
                }
            }
        }
    }
    
    private var birthdaysTodaySection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("🎉 Сегодня празднуют")
                .font(.headline)
                .foregroundColor(.red)
                .padding(.horizontal)
            
            ForEach(viewModel.birthdaysToday) { friend in
                BirthdayTodayRow(friend: friend)
                    .padding(.horizontal)
            }
        }
    }
    
    private var calendarSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Календарь")
                .font(.headline)
                .padding(.horizontal)
            
            DatePicker(
                "Выберите дату",
                selection: $selectedDate,
                displayedComponents: .date
            )
            .datePickerStyle(GraphicalDatePickerStyle())
            .padding(.horizontal)
        }
    }
    
    private var statisticsSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Статистика")
                .font(.headline)
                .padding(.horizontal)
            
            HStack(spacing: 15) {
                CalendarStatCard(
                    title: "Всего друзей",
                    value: "\(viewModel.friends.count)",
                    icon: "person.2",
                    color: .blue
                )
                
                CalendarStatCard(
                    title: "Ближайшие",
                    value: "\(viewModel.upcomingBirthdays.count)",
                    icon: "clock",
                    color: .orange
                )
                
                CalendarStatCard(
                    title: "Сегодня",
                    value: "\(viewModel.birthdaysToday.count)",
                    icon: "gift",
                    color: .red
                )
            }
            .padding(.horizontal)
        }
    }
    
    private func loadData() async {
        isLoading = true
        errorMessage = nil
        
        do {
            await viewModel.loadFriends()
        } catch {
            errorMessage = "Не удалось загрузить данные: \(error.localizedDescription)"
        }
        
        isLoading = false
    }
}

struct BirthdayCard: View {
    let friend: Friend
    
    var body: some View {
        VStack(spacing: 8) {
            ZStack {
                Circle()
                    .fill(friend.isBirthdayToday ? Color.red.opacity(0.2) : Color.blue.opacity(0.2))
                    .frame(width: 60, height: 60)
                
                if friend.isBirthdayToday {
                    Text("🎂")
                        .font(.title2)
                } else {
                    Text(friend.initials)
                        .font(.headline)
                        .foregroundColor(.blue)
                }
            }

            Text(friend.name)
                .font(.caption)
                .fontWeight(.medium)
                .lineLimit(1)
                .frame(width: 80)

            if friend.isBirthdayToday {
                Text("Сегодня!")
                    .font(.caption2)
                    .foregroundColor(.red)
                    .fontWeight(.bold)
            } else {
                Text("Через \(friend.daysUntilBirthday) дн.")
                    .font(.caption2)
                    .foregroundColor(.secondary)
            }
        }
        .padding(10)
        .background(Color(.systemBackground))
        .cornerRadius(15)
        .shadow(color: .black.opacity(0.1), radius: 3, y: 2)
    }
}

struct BirthdayTodayRow: View {
    let friend: Friend
    
    var body: some View {
        HStack {
            ZStack {
                Circle()
                    .fill(Color.red.opacity(0.2))
                    .frame(width: 50, height: 50)
                
                Text("🎉")
                    .font(.title3)
            }
            
            VStack(alignment: .leading, spacing: 4) {
                Text(friend.name)
                    .font(.body)
                    .fontWeight(.medium)
                
                Text("Сегодня день рождения!")
                    .font(.caption)
                    .foregroundColor(.red)
            }
            
            Spacer()
            
            Image(systemName: "chevron.right")
                .foregroundColor(.secondary)
                .font(.caption)
        }
        .padding(.horizontal)
        .padding(.vertical, 8)
        .background(Color.red.opacity(0.05))
        .cornerRadius(10)
    }
}

struct CalendarStatCard: View {
    let title: String
    let value: String
    let icon: String
    let color: Color
    
    var body: some View {
        VStack(spacing: 8) {
            Image(systemName: icon)
                .font(.title2)
                .foregroundColor(color)
            
            Text(value)
                .font(.title)
                .fontWeight(.bold)
                .foregroundColor(color)
            
            Text(title)
                .font(.caption)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding()
        .background(color.opacity(0.1))
        .cornerRadius(12)
    }
}
