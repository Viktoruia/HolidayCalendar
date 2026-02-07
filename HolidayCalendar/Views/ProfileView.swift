import SwiftUI

struct ProfileView: View {
    @ObservedObject private var firebaseManager = FirebaseManager.shared
    @State private var showEditProfile = false
    @State private var showLogoutAlert = false
    @State private var isRefreshing = false
    
    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 20) {
                    if let user = firebaseManager.userProfile {
                        profileContentView(for: user)
                    } else {
                        loadingView
                    }
                }
                .padding(.vertical, 20)
            }
            .navigationTitle("Профиль")
            .navigationBarTitleDisplayMode(.inline)
            .background(Color(.systemGroupedBackground).edgesIgnoringSafeArea(.all))
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Menu {
                        Button(action: {
                            showEditProfile = true
                        }) {
                            Label("Редактировать", systemImage: "pencil")
                        }
                        
                        Button(role: .destructive, action: {
                            showLogoutAlert = true
                        }) {
                            Label("Выйти", systemImage: "rectangle.portrait.and.arrow.right")
                        }
                    } label: {
                        Image(systemName: "ellipsis.circle")
                            .font(.title2)
                    }
                }
            }
            .sheet(isPresented: $showEditProfile) {
                if let currentUser = firebaseManager.userProfile {
                    EditProfileView(currentUser: currentUser)
                }
            }
            .alert("Выход", isPresented: $showLogoutAlert) {
                Button("Отмена", role: .cancel) {}
                Button("Выйти", role: .destructive) {
                    logout()
                }
            } message: {
                Text("Вы уверены, что хотите выйти из аккаунта?")
            }
            .refreshable {
                await refreshProfile()
            }
        }
    }
    
    private func profileContentView(for user: AppUser) -> some View {
        VStack(spacing: 24) {
            VStack(spacing: 16) {
                profileImageView(for: user)
                userInfoView(for: user)
            }
            .padding(.horizontal, 20)
            
            if user.birthDate != nil || !user.friends.isEmpty {
                additionalInfoView(for: user)
                    .padding(.horizontal, 20)
            }
        }
    }
    
    private var loadingView: some View {
        VStack {
            Spacer()
            ProgressView("Загрузка профиля...")
                .padding(.top, 100)
            Spacer()
        }
    }
    
    private func profileImageView(for user: AppUser) -> some View {
        Group {
            if let imageUrl = user.profileImageUrl, !imageUrl.isEmpty,
               let url = URL(string: imageUrl) {
                AsyncImage(url: url) { phase in
                    switch phase {
                    case .empty:
                        Circle()
                            .fill(Color.blue.opacity(0.1))
                            .frame(width: 120, height: 120)
                            .overlay(
                                ProgressView()
                            )
                    case .success(let image):
                        image
                            .resizable()
                            .scaledToFill()
                            .frame(width: 120, height: 120)
                            .clipShape(Circle())
                            .overlay(
                                Circle()
                                    .stroke(Color.blue.opacity(0.3), lineWidth: 3)
                            )
                    case .failure:
                        fallbackAvatar(for: user)
                    @unknown default:
                        fallbackAvatar(for: user)
                    }
                }
            } else {
                fallbackAvatar(for: user)
            }
        }
        .frame(width: 120, height: 120)
    }
    
    private func fallbackAvatar(for user: AppUser) -> some View {
        Circle()
            .fill(Color.blue.opacity(0.1))
            .frame(width: 120, height: 120)
            .overlay(
                VStack(spacing: 4) {
                    Text(user.initials)
                        .font(.system(size: 40, weight: .bold))
                        .foregroundColor(.blue)
                    
                    Text("Аватар")
                        .font(.caption2)
                        .foregroundColor(.blue.opacity(0.7))
                }
            )
            .overlay(
                Circle()
                    .stroke(Color.blue.opacity(0.3), lineWidth: 2)
            )
    }
    
    private func userInfoView(for user: AppUser) -> some View {
        VStack(spacing: 8) {
            Text(user.name)
                .font(.title2)
                .fontWeight(.bold)
                .multilineTextAlignment(.center)
            
            Text(user.email)
                .font(.subheadline)
                .foregroundColor(.gray)
                .multilineTextAlignment(.center)
            
            if user.isBirthdayToday {
                birthdayBadge
            }
        }
    }
    
    private var birthdayBadge: some View {
        HStack {
            Image(systemName: "gift.fill")
                .foregroundColor(.red)
            
            Text("Сегодня день рождения!")
                .font(.caption)
                .fontWeight(.semibold)
                .foregroundColor(.red)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 6)
        .background(
            Capsule()
                .fill(Color.red.opacity(0.1))
        )
    }
    
    private func additionalInfoView(for user: AppUser) -> some View {
        VStack(spacing: 12) {
            if let age = user.age {
                infoRow(title: "Возраст", value: "\(age) лет")
            }
            
            if let formattedBirthDate = user.formattedBirthDateString {
                infoRow(title: "Дата рождения", value: formattedBirthDate)
            }
            
            if let daysUntilBirthday = user.daysUntilBirthday {
                infoRow(title: "До дня рождения", value: "\(daysUntilBirthday) дней")
            }
            
            if !user.friends.isEmpty {
                infoRow(title: "Друзей", value: "\(user.friends.count)")
            }
        }
        .padding()
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(Color(.systemBackground))
                .shadow(color: Color.black.opacity(0.05), radius: 8, x: 0, y: 4)
        )
    }
    
    private func infoRow(title: String, value: String) -> some View {
        HStack {
            Text(title)
                .foregroundColor(.gray)
                .font(.subheadline)
            
            Spacer()
            
            Text(value)
                .font(.body)
                .fontWeight(.medium)
        }
    }

    private func refreshProfile() async {
        isRefreshing = true
        await firebaseManager.refreshUserProfile()
        try? await Task.sleep(nanoseconds: 500_000_000)
        isRefreshing = false
    }
    
    private func logout() {
        do {
            try firebaseManager.signOut()
        } catch {
        }
    }
}

struct ProfileStatCard: View {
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
                .font(.title3)
                .fontWeight(.bold)
                .foregroundColor(color)
            
            Text(title)
                .font(.caption)
                .foregroundColor(.gray)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 12)
        .background(
            RoundedRectangle(cornerRadius: 10)
                .fill(color.opacity(0.1))
        )
    }
}

struct ProfileView_Previews: PreviewProvider {
    static var previews: some View {
        ProfileView()
    }
}
