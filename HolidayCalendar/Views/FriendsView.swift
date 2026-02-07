import SwiftUI

struct FriendsView: View {
    @EnvironmentObject var friendVM: FriendViewModel
    @State private var showingAddFriend = false
    @State private var showingAddFriendByEmail = false
    @State private var searchText = ""
    @State private var selectedCategory: Friend.FriendCategory? = nil
    @State private var isRefreshing = false
    
    var filteredFriends: [Friend] {
        var friends = friendVM.friends

        if !searchText.isEmpty {
            friends = friends.filter { friend in
                friend.name.localizedCaseInsensitiveContains(searchText) ||
                (friend.email?.localizedCaseInsensitiveContains(searchText) ?? false)
            }
        }

        if let category = selectedCategory {
            friends = friends.filter { $0.category == category }
        }
        
        return friends
    }
    
    var body: some View {
        NavigationView {
            Group {
                if friendVM.isLoading && friendVM.friends.isEmpty && !isRefreshing {
                    VStack(spacing: 20) {
                        ProgressView("Загрузка друзей...")
                        Text("Пожалуйста, подождите")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else if filteredFriends.isEmpty {
                    EmptyFriendsView()
                } else {
                    List {
                        Section(header: Text("Мои друзья (\(filteredFriends.count))")) {
                            ForEach(filteredFriends) { friend in
                                FriendRow(friend: friend)
                                    .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                                        Button(role: .destructive) {
                                            Task {
                                                if let index = filteredFriends.firstIndex(where: { $0.id == friend.id }) {
                                                    friendVM.deleteFriend(at: IndexSet(integer: index))
                                                }
                                            }
                                        } label: {
                                            Label("Удалить", systemImage: "trash")
                                        }
                                    }
                                    .contextMenu {
                                        Button {
                                            Task {
                                                await toggleFavorite(friend: friend)
                                            }
                                        } label: {
                                            Label(friend.isFavorite ? "Убрать из избранного" : "Добавить в избранное",
                                                  systemImage: friend.isFavorite ? "star.slash" : "star")
                                        }
                                    }
                            }
                        }
                    }
                    .listStyle(InsetGroupedListStyle())
                }
            }
            .navigationTitle("Друзья")
            .searchable(text: $searchText, prompt: "Поиск друзей по имени или email")
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Menu {
                        Button {
                            showingAddFriend = true
                        } label: {
                            Label("Добавить вручную", systemImage: "person.badge.plus")
                        }
                        
                        Button {
                            showingAddFriendByEmail = true
                        } label: {
                            Label("Добавить по email", systemImage: "envelope.badge")
                        }
                        
                        Divider()
                        
                        Menu {
                            ForEach(Friend.FriendCategory.allCases, id: \.self) { category in
                                Button {
                                    selectedCategory = selectedCategory == category ? nil : category
                                } label: {
                                    HStack {
                                        Image(systemName: category.icon)
                                            .foregroundColor(.secondary)
                                        Text(category.rawValue)
                                        Spacer()
                                        if selectedCategory == category {
                                            Image(systemName: "checkmark")
                                        }
                                    }
                                }
                            }
                            
                            Button {
                                selectedCategory = nil
                            } label: {
                                HStack {
                                    Text("Сбросить фильтр")
                                    Spacer()
                                    if selectedCategory == nil {
                                        Image(systemName: "checkmark")
                                    }
                                }
                            }
                        } label: {
                            Label("Фильтр по категории", systemImage: "line.3.horizontal.decrease.circle")
                        }
                    } label: {
                        Image(systemName: "ellipsis.circle")
                            .font(.title2)
                    }
                }
            }
            .sheet(isPresented: $showingAddFriend) {
                AddFriendView()
                    .environmentObject(friendVM)
            }
            .sheet(isPresented: $showingAddFriendByEmail) {
                AddFriendByEmailView()
                    .environmentObject(friendVM)
            }
            .refreshable {
                await refreshFriends()
            }
            .onAppear {
                if friendVM.friends.isEmpty {
                    Task {
                        await refreshFriends()
                    }
                }
            }
        }
    }
    
    private func refreshFriends() async {
        isRefreshing = true
        await friendVM.loadFriends()

        try? await Task.sleep(nanoseconds: 500_000_000)
        
        isRefreshing = false
    }
    
    private func toggleFavorite(friend: Friend) async {
        do {
            var updatedFriend = friend
            updatedFriend.isFavorite.toggle()
            try await friendVM.updateFriend(updatedFriend)
        } catch {
        }
    }
}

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
                            .help("Избранный")
                    }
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
        .padding(.vertical, 6)
        .contentShape(Rectangle())
    }
    
    private var avatarColor: Color {
        if friend.isBirthdayToday {
            return Color.red.opacity(0.2)
        } else if friend.daysUntilBirthday <= 7 {
            return Color.orange.opacity(0.2)
        } else {
            return friend.category == .family ? Color.red.opacity(0.2) :
                   friend.category == .friends ? Color.blue.opacity(0.2) :
                   friend.category == .colleagues ? Color.green.opacity(0.2) :
                   Color.gray.opacity(0.2)
        }
    }
    
    private var avatarTextColor: Color {
        if friend.isBirthdayToday {
            return .red
        } else if friend.daysUntilBirthday <= 7 {
            return .orange
        } else {
            return friend.category == .family ? .red :
                   friend.category == .friends ? .blue :
                   friend.category == .colleagues ? .green :
                   .gray
        }
    }
    
    private var formattedBirthDate: String {
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.locale = Locale(identifier: "ru_RU")
        return formatter.string(from: friend.birthDate)
    }
}

struct EmptyFriendsView: View {
    var body: some View {
        VStack(spacing: 25) {
            Image(systemName: "person.2.slash")
                .font(.system(size: 70))
                .foregroundColor(.secondary)
                .padding(.top, 50)
            
            VStack(spacing: 8) {
                Text("Друзей пока нет")
                    .font(.title2)
                    .fontWeight(.semibold)
                    .foregroundColor(.primary)
                
                Text("Добавьте друзей, чтобы отслеживать их дни рождения")
                    .font(.body)
                    .foregroundColor(.secondary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 40)
                }
                
                VStack(spacing: 15) {
                    Text("Вы можете добавить друга:")
                        .font(.headline)
                        .foregroundColor(.primary)
                    
                    VStack(alignment: .leading, spacing: 12) {
                        HStack(spacing: 12) {
                            Image(systemName: "person.badge.plus")
                                .foregroundColor(.blue)
                                .font(.title3)
                            
                            VStack(alignment: .leading, spacing: 2) {
                                Text("Вручную")
                                    .font(.subheadline)
                                    .fontWeight(.medium)
                                
                                Text("Заполните все данные вручную")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            }
                        }
                        
                        HStack(spacing: 12) {
                            Image(systemName: "envelope.badge")
                                .foregroundColor(.blue)
                                .font(.title3)
                            
                            VStack(alignment: .leading, spacing: 2) {
                                Text("По email")
                                    .font(.subheadline)
                                    .fontWeight(.medium)
                                
                                Text("Найдите друга по email в системе")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            }
                        }
                    }
                    .padding()
                    .background(Color(.systemGray6))
                    .cornerRadius(12)
                }
                .padding(.horizontal, 30)
                
                Spacer()
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .padding(.bottom, 50)
        }
    }
