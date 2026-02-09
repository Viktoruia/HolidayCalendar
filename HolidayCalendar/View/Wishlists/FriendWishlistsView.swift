import SwiftUI

struct FriendWishlistsView: View {
    @StateObject private var viewModel: FriendWishlistsViewModel
    @Environment(\.dismiss) private var dismiss
    
    @State private var hasAppeared = false
    
    init(friend: Friend) {
        _viewModel = StateObject(wrappedValue: DIContainer.shared.makeFriendWishlistsViewModel(friend: friend))
    }
    
    var body: some View {
        Group {
            if viewModel.isLoading && viewModel.friendWishlists.isEmpty {
                loadingView
            } else if let error = viewModel.error {
                errorView(error: error)
            } else if !viewModel.isFriendRegistered {
                friendNotRegisteredView
            } else if viewModel.friendWishlists.isEmpty {
                emptyWishlistsView
            } else {
                wishlistsListView
            }
        }
        .navigationTitle("Вишлисты \(viewModel.friendName)")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            if !hasAppeared {
                hasAppeared = true
                loadData()
            }
        }
        .refreshable {
            await refreshData()
        }
    }
    
    private var loadingView: some View {
        ProgressView("Загрузка вишлистов друга...")
            .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
    
    private var friendNotRegisteredView: some View {
        VStack(spacing: 20) {
            Image(systemName: "person.crop.circle.badge.xmark")
                .font(.system(size: 70))
                .foregroundColor(.orange)
            
            VStack(spacing: 8) {
                Text("Друг не зарегистрирован")
                    .font(.title2)
                    .fontWeight(.semibold)
                
                Text("\(viewModel.friendName) не зарегистрирован(а) в приложении, поэтому его вишлисты недоступны.")
                    .font(.body)
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 40)
                
                if let email = viewModel.friendEmail {
                    Text("Email: \(email)")
                        .font(.caption)
                        .foregroundColor(.blue)
                        .padding(.top, 8)
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding(.bottom, 50)
    }
    
    private var emptyWishlistsView: some View {
        VStack(spacing: 20) {
            Image(systemName: "gift")
                .font(.system(size: 70))
                .foregroundColor(.secondary)
            
            VStack(spacing: 8) {
                Text("Нет вишлистов")
                    .font(.title2)
                    .fontWeight(.semibold)
                
                Text("У \(viewModel.friendName) пока нет вишлистов или они скрыты.")
                    .font(.body)
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 40)
            }
            
            VStack(spacing: 15) {
                Text("Информация о друге:")
                    .font(.headline)
                    .foregroundColor(.primary)
                
                VStack(alignment: .leading, spacing: 12) {
                    FriendWishlistInfoRow(title: "Дата рождения", value: viewModel.formattedBirthDate)
                    
                    FriendWishlistInfoRow(title: "Знак зодиака", value: viewModel.zodiacSign)
                    
                    if viewModel.isBirthdayToday {
                        HStack {
                            Image(systemName: "gift.fill")
                                .foregroundColor(.red)
                            Text("🎉 Сегодня день рождения!")
                                .foregroundColor(.red)
                                .fontWeight(.bold)
                        }
                    } else {
                        FriendWishlistInfoRow(title: "До дня рождения", value: "\(viewModel.daysUntilBirthday) дн.")
                    }
                    
                    if let email = viewModel.friendEmail {
                        FriendWishlistInfoRow(title: "Email", value: email)
                    }
                }
                .padding()
                .background(Color(.systemGray6))
                .cornerRadius(12)
            }
            .padding(.horizontal, 30)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding(.bottom, 50)
    }
    
    private var wishlistsListView: some View {
        ScrollView {
            VStack(spacing: 20) {
                friendInfoCard
                    .padding(.horizontal)
                    .padding(.top)
                
                VStack(alignment: .leading, spacing: 10) {
                    Text("Вишлисты (\(viewModel.friendWishlists.count))")
                        .font(.headline)
                        .padding(.horizontal)
                    
                    ForEach(viewModel.friendWishlists) { wishlist in
                        NavigationLink(destination: WishlistDetailView(wishlist: wishlist)) {
                            FriendWishlistRow(wishlist: wishlist, friendName: viewModel.friendName)
                                .padding(.horizontal)
                        }
                    }
                }
            }
            .padding(.vertical)
        }
    }
    
    private var friendInfoCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Circle()
                    .fill(Color.blue.opacity(0.2))
                    .frame(width: 60, height: 60)
                    .overlay(
                        Text(viewModel.friendInitials)
                            .font(.headline)
                            .foregroundColor(.blue)
                    )
                
                VStack(alignment: .leading, spacing: 4) {
                    Text(viewModel.friendName)
                        .font(.title3)
                        .fontWeight(.bold)
                    
                    if viewModel.isBirthdayToday {
                        Text("🎉 Сегодня день рождения!")
                            .font(.caption)
                            .foregroundColor(.red)
                            .fontWeight(.bold)
                    }
                }
                
                Spacer()
            }
            
            Divider()
            
            VStack(alignment: .leading, spacing: 8) {
                FriendWishlistInfoRow(title: "Дата рождения", value: viewModel.formattedBirthDate)
                
                FriendWishlistInfoRow(title: "Знак зодиака", value: viewModel.zodiacSign)
                
                if !viewModel.isBirthdayToday {
                    FriendWishlistInfoRow(title: "До дня рождения", value: "\(viewModel.daysUntilBirthday) дн.")
                }
                
                if let email = viewModel.friendEmail {
                    FriendWishlistInfoRow(title: "Email", value: email)
                }
            }
        }
        .padding()
        .background(Color(.systemBackground))
        .cornerRadius(15)
        .shadow(color: Color.black.opacity(0.1), radius: 5, y: 2)
    }
    
    private func errorView(error: AppError) -> some View {
        VStack(spacing: 20) {
            Image(systemName: "exclamationmark.triangle")
                .font(.system(size: 70))
                .foregroundColor(.red)
            
            Text("Ошибка загрузки")
                .font(.title2)
                .fontWeight(.semibold)
            
            Text(error.localizedDescription)
                .font(.body)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 40)
            
            Button("Повторить") {
                loadData(forceRefresh: true)
            }
            .padding()
            .background(Color.blue)
            .foregroundColor(.white)
            .cornerRadius(10)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
    
    private func loadData(forceRefresh: Bool = false) {
        Task {
            await viewModel.loadFriendWishlists(forceRefresh: forceRefresh)
        }
    }
    
    private func refreshData() async {
        await viewModel.loadFriendWishlists(forceRefresh: true)
    }
}

struct FriendWishlistRow: View {
    let wishlist: Wishlist
    let friendName: String
    
    var body: some View {
        HStack(spacing: 12) {
            ZStack {
                Circle()
                    .fill(wishlist.theme.color.opacity(0.2))
                    .frame(width: 40, height: 40)
                
                Image(systemName: wishlist.theme.icon)
                    .font(.system(size: 16))
                    .foregroundColor(wishlist.theme.color)
            }
            
            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text(wishlist.title)
                        .font(.body)
                        .fontWeight(.medium)
                    
                    Spacer()
                    
                    Image(systemName: wishlist.privacy.icon)
                        .font(.caption2)
                        .foregroundColor(.secondary)
                }
                
                if let description = wishlist.description, !description.isEmpty {
                    Text(description)
                        .font(.caption)
                        .foregroundColor(.secondary)
                        .lineLimit(1)
                }
                
                HStack {
                    Text(wishlist.theme.rawValue)
                        .font(.caption2)
                        .foregroundColor(.secondary)
                    
                    Spacer()
                    
                    Text(friendName)
                        .font(.caption2)
                        .foregroundColor(.green)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(Color.green.opacity(0.1))
                        .cornerRadius(4)
                }
            }
        }
        .padding()
        .background(Color(.systemBackground))
        .cornerRadius(10)
        .shadow(color: Color.black.opacity(0.05), radius: 3, y: 1)
    }
}

private struct FriendWishlistInfoRow: View {
    let title: String
    let value: String
    
    var body: some View {
        HStack {
            Text(title)
                .font(.caption)
                .foregroundColor(.secondary)
            
            Spacer()
            
            Text(value)
                .font(.body)
                .fontWeight(.medium)
        }
    }
}
