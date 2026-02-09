import SwiftUI

struct MainTabView: View {
    @StateObject private var friendVM: FriendViewModel
    @StateObject private var wishlistVM: WishlistViewModel
    @State private var selectedTab = 0
    @State private var errorMessage: String?
    @State private var showError = false
    
    init() {
        _friendVM = StateObject(wrappedValue: DIContainer.shared.makeFriendViewModel())
        _wishlistVM = StateObject(wrappedValue: DIContainer.shared.makeWishlistViewModel())
    }
    
    var body: some View {
        TabView(selection: $selectedTab) {
            CalendarView()
                .environmentObject(friendVM)
                .tabItem {
                    Label("Календарь", systemImage: "calendar")
                }
                .tag(0)
            
            FriendsView(viewModel: friendVM)
                .tabItem {
                    Label("Друзья", systemImage: "person.2")
                }
                .tag(1)
            
            WishlistsView()
                .environmentObject(wishlistVM)
                .tabItem {
                    Label("Вишлисты", systemImage: "gift")
                }
                .tag(2)
            
            ProfileView()
                .tabItem {
                    Label("Профиль", systemImage: "person.circle")
                }
                .tag(3)
        }
        .onAppear {
            let appearance = UITabBarAppearance()
            appearance.configureWithOpaqueBackground()
            UITabBar.appearance().scrollEdgeAppearance = appearance
            
            Task {
                await loadInitialData()
            }
        }
        .onChange(of: selectedTab) { newTab in
            Task {
                await handleTabChange(to: newTab)
            }
        }
        .alert("Ошибка", isPresented: $showError) {
            Button("OK") {
                errorMessage = nil
                showError = false
            }
        } message: {
            if let errorMessage = errorMessage {
                Text(errorMessage)
            }
        }
    }
    
    private func loadInitialData() async {
        do {
            async let friendsTask = friendVM.loadFriends()
            async let wishlistsTask = wishlistVM.loadMyWishlists()
            
            _ = try await (friendsTask, wishlistsTask)
        } catch {
            errorMessage = "Ошибка загрузки данных: \(error.localizedDescription)"
            showError = true
        }
    }
    
    private func handleTabChange(to newTab: Int) async {
        errorMessage = nil
        
        do {
            if newTab == 0 || newTab == 1 {
                try await friendVM.loadFriends()
            } else if newTab == 2 {
                try await wishlistVM.loadMyWishlists()
            }
        } catch {
            errorMessage = "Ошибка загрузки данных: \(error.localizedDescription)"
            showError = true
        }
    }
}
