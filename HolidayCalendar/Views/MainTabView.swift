import SwiftUI

struct MainTabView: View {
    @EnvironmentObject var firebaseManager: FirebaseManager
    @StateObject private var friendVM = FriendViewModel()
    @StateObject private var wishlistVM = WishlistViewModel()
    @State private var showingError = false
    @State private var errorMessage = ""
    @State private var selectedTab = 0
    
    var body: some View {
        TabView(selection: $selectedTab) {
            CalendarView()
                .tabItem {
                    Label("Календарь", systemImage: "calendar")
                }
                .tag(0)
                .environmentObject(friendVM)
            
            FriendsView()
                .tabItem {
                    Label("Друзья", systemImage: "person.2")
                }
                .tag(1)
                .environmentObject(friendVM)
            
            WishlistsView()
                .tabItem {
                    Label("Вишлисты", systemImage: "gift")
                }
                .tag(2)
                .environmentObject(wishlistVM)
                .environmentObject(friendVM)
            
            ProfileView()
                .tabItem {
                    Label("Профиль", systemImage: "person.circle")
                }
                .tag(3)
                .environmentObject(firebaseManager)
                .environmentObject(friendVM)
                .environmentObject(wishlistVM)
        }
        .onAppear {
            let appearance = UITabBarAppearance()
            appearance.configureWithOpaqueBackground()
            UITabBar.appearance().scrollEdgeAppearance = appearance

            DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
                Task {
                    await loadData()
                }
            }
        }
        .alert("Ошибка", isPresented: $showingError) {
            Button("OK", role: .cancel) { }
        } message: {
            Text(errorMessage)
        }
        .onChange(of: selectedTab) { newTab in
            if newTab == 1 {
                Task {
                    await friendVM.loadFriends()
                }
            } else if newTab == 2 {
                Task {
                    await wishlistVM.loadUserWishlists()
                }
            }
        }
    }
    
    private func loadData() async {
        guard firebaseManager.isUserLoggedIn else {
            return
        }
        
        do {
            await friendVM.loadFriends()
            await wishlistVM.loadUserWishlists()
        } catch {
            errorMessage = "Ошибка загрузки данных: \(error.localizedDescription)"
            showingError = true
        }
    }
}
