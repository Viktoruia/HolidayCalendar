import SwiftUI

struct ProfileView: View {
    @EnvironmentObject private var container: DIContainer
    @StateObject private var viewModel: ProfileViewModel
    @State private var showEditProfile = false
    @State private var showLogoutAlert = false
    @State private var showErrorAlert = false
    
    init() {
        _viewModel = StateObject(wrappedValue: DIContainer.shared.makeProfileViewModel())
    }
    
    var body: some View {
        NavigationView {
            Group {
                if viewModel.isLoading {
                    loadingView
                } else if viewModel.userProfile != nil {
                    profileContentView
                } else if let error = viewModel.error {
                    errorView(error: error)
                } else {
                    emptyStateView
                }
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
                if let userProfile = viewModel.userProfile {
                    EditProfileView(userProfile: userProfile, viewModel: viewModel)
                }
            }
            .alert("Выход", isPresented: $showLogoutAlert) {
                Button("Отмена", role: .cancel) {}
                Button("Выйти", role: .destructive) {
                    performLogout()
                }
            } message: {
                Text("Вы уверены, что хотите выйти из аккаунта?")
            }
            .alert("Ошибка", isPresented: $showErrorAlert) {
                Button("OK", role: .cancel) {}
            } message: {
                if let error = viewModel.error {
                    Text(error.localizedDescription)
                }
            }
            .refreshable {
                await refreshProfile()
            }
            .onAppear {
                loadProfile()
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
    
    private var profileContentView: some View {
        ScrollView {
            VStack(spacing: 24) {
                if let user = viewModel.userProfile {
                    VStack(spacing: 16) {
                        profileImageView(for: user)
                        userInfoView(for: user)
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 20)
                    
                    additionalInfoView(for: user)
                        .padding(.horizontal, 20)
                }
            }
            .padding(.vertical, 20)
        }
    }
    
    private func errorView(error: AppError) -> some View {
        VStack(spacing: 20) {
            Image(systemName: "exclamationmark.triangle")
                .font(.system(size: 70))
                .foregroundColor(.red)
            
            Text("Ошибка загрузки профиля")
                .font(.title2)
                .fontWeight(.semibold)
            
            Text(error.localizedDescription)
                .font(.body)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 40)
            
            Button("Повторить") {
                loadProfile()
            }
            .padding()
            .background(Color.blue)
            .foregroundColor(.white)
            .cornerRadius(10)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
    
    private var emptyStateView: some View {
        VStack(spacing: 20) {
            Image(systemName: "person.circle")
                .font(.system(size: 70))
                .foregroundColor(.secondary)
            
            Text("Профиль не загружен")
                .font(.title2)
                .fontWeight(.semibold)
            
            Text("Не удалось загрузить данные профиля")
                .font(.body)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 40)
            
            Button("Обновить") {
                loadProfile()
            }
            .padding()
            .background(Color.blue)
            .foregroundColor(.white)
            .cornerRadius(10)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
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
                VStack(spacing: 8) {
                    Text(user.initials)
                        .font(.system(size: 40, weight: .bold))
                        .foregroundColor(.blue)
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
            
            if viewModel.isBirthdayToday {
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
            if let age = viewModel.age {
                infoRow(title: "Возраст", value: "\(age) лет")
            }
            
            if let formattedBirthDate = viewModel.formattedBirthDate {
                infoRow(title: "Дата рождения", value: formattedBirthDate)
            }
            
            if let birthDate = user.birthDate {
                let friend = Friend(
                    userId: user.uid,
                    name: user.name,
                    birthDate: birthDate
                )
                infoRow(title: "Знак зодиака", value: friend.zodiacSign)
            }
            
            if let daysUntilBirthday = viewModel.daysUntilBirthday {
                infoRow(title: "До дня рождения", value: "\(daysUntilBirthday) дней")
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

    private func loadProfile() {
        Task {
            await viewModel.loadUserProfile()
        }
    }
    
    private func refreshProfile() async {
        await viewModel.loadUserProfile()
    }
    
    private func performLogout() {
        do {
            try viewModel.signOut()
        } catch {
            viewModel.error = AppError.authenticationError("Ошибка выхода: \(error.localizedDescription)")
            showErrorAlert = true
        }
    }
}
