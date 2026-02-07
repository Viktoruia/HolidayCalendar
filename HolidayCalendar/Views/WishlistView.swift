import SwiftUI

struct WishlistsView: View {
    @EnvironmentObject var wishlistVM: WishlistViewModel
    @EnvironmentObject var friendVM: FriendViewModel
    
    @State private var showingCreateWishlist = false
    @State private var showingEditWishlist = false
    @State private var showingDeletedWishlists = false
    @State private var showingMyReservedItems = false
    @State private var searchText = ""
    @State private var isRefreshing = false
    @State private var wishlistToEdit: Wishlist?
    @State private var showDeleteAlert = false
    @State private var wishlistToDelete: Wishlist?
    @State private var filterOption: FilterOption = .all
    
    enum FilterOption: String, CaseIterable {
        case all = "Все"
        case mine = "Мои"
        case friends = "Друзей"
        
        var icon: String {
            switch self {
            case .all: return "square.grid.2x2"
            case .mine: return "person"
            case .friends: return "person.2"
            }
        }
    }
    
    var filteredWishlists: [Wishlist] {
        let wishlists = wishlistVM.visibleWishlists
        
        var filtered: [Wishlist]
        switch filterOption {
        case .all:
            filtered = wishlists
        case .mine:
            filtered = wishlistVM.wishlists
        case .friends:
            filtered = wishlists.filter { $0.userId != FirebaseManager.shared.currentUserId }
        }
        
        if !searchText.isEmpty {
            filtered = filtered.filter { wishlist in
                wishlist.title.localizedCaseInsensitiveContains(searchText) ||
                (wishlist.description?.localizedCaseInsensitiveContains(searchText) ?? false)
            }
        }
        
        return filtered
    }
    
    var body: some View {
        NavigationView {
            Group {
                if wishlistVM.isLoading && wishlistVM.visibleWishlists.isEmpty && !isRefreshing {
                    VStack(spacing: 20) {
                        ProgressView("Загрузка вишлистов...")
                            .padding()
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else if filteredWishlists.isEmpty {
                    EmptyWishlistsView(filterOption: filterOption)
                } else {
                    List {
                        ForEach(filteredWishlists) { wishlist in
                            NavigationLink(destination: WishlistDetailView(wishlist: wishlist)) {
                                WishlistRow(wishlist: wishlist)
                            }
                            .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                                if wishlist.userId == FirebaseManager.shared.currentUserId {
                                    Button {
                                        wishlistToEdit = wishlist
                                        showingEditWishlist = true
                                    } label: {
                                        Label("Редактировать", systemImage: "pencil")
                                    }
                                    .tint(.blue)
                                    
                                    Button(role: .destructive) {
                                        wishlistToDelete = wishlist
                                        showDeleteAlert = true
                                    } label: {
                                        Label("Удалить", systemImage: "trash")
                                    }
                                }
                            }
                            .swipeActions(edge: .leading, allowsFullSwipe: false) {
                                if wishlist.userId != FirebaseManager.shared.currentUserId {
                                    Button {
                                    } label: {
                                        Label("Поделиться", systemImage: "square.and.arrow.up")
                                    }
                                    .tint(.green)
                                }
                            }
                            .contextMenu {
                                if wishlist.userId == FirebaseManager.shared.currentUserId {
                                    Button {
                                        wishlistToEdit = wishlist
                                        showingEditWishlist = true
                                    } label: {
                                        Label("Редактировать", systemImage: "pencil")
                                    }
                                    
                                    Button(role: .destructive) {
                                        wishlistToDelete = wishlist
                                        showDeleteAlert = true
                                    } label: {
                                        Label("Удалить", systemImage: "trash")
                                    }
                                }
                                
                                Divider()
                                
                                Button {
                                } label: {
                                    Label("Поделиться", systemImage: "square.and.arrow.up")
                                }
                            }
                        }
                    }
                    .listStyle(InsetGroupedListStyle())
                }
            }
            .navigationTitle("Вишлисты")
            .searchable(text: $searchText, prompt: "Поиск вишлистов")
            .toolbar {
                ToolbarItemGroup(placement: .navigationBarTrailing) {
                    Menu {
                        Section("Фильтры") {
                            ForEach(FilterOption.allCases, id: \.self) { option in
                                Button {
                                    filterOption = option
                                } label: {
                                    HStack {
                                        Image(systemName: option.icon)
                                        Text(option.rawValue)
                                        Spacer()
                                        if filterOption == option {
                                            Image(systemName: "checkmark")
                                        }
                                    }
                                }
                            }
                        }
                        
                        Divider()
                        
                        Button {
                            showingCreateWishlist = true
                        } label: {
                            Label("Создать вишлист", systemImage: "plus")
                        }
                        
                        if wishlistVM.myReservedItemsCount > 0 {
                            Button {
                                showingMyReservedItems = true
                            } label: {
                                Label("Мои бронирования (\(wishlistVM.myReservedItemsCount))", systemImage: "hand.raised")
                            }
                        }
                        
                        Divider()
                        
                        Button {
                            showingDeletedWishlists = true
                        } label: {
                            Label("Корзина", systemImage: "archivebox")
                        }
                    } label: {
                        Image(systemName: "ellipsis.circle")
                    }
                }
            }
            .sheet(isPresented: $showingCreateWishlist) {
                CreateWishlistView()
                    .environmentObject(wishlistVM)
            }
            .sheet(isPresented: $showingEditWishlist) {
                if let wishlistToEdit = wishlistToEdit {
                    EditWishlistView(wishlist: wishlistToEdit)
                        .environmentObject(wishlistVM)
                }
            }
            .sheet(isPresented: $showingDeletedWishlists) {
                DeletedWishlistsView()
                    .environmentObject(wishlistVM)
            }
            .sheet(isPresented: $showingMyReservedItems) {
                MyReservedItemsView()
                    .environmentObject(wishlistVM)
            }
            .alert("Удалить вишлист?", isPresented: $showDeleteAlert) {
                Button("Отмена", role: .cancel) { }
                Button("Удалить", role: .destructive) {
                    if let wishlist = wishlistToDelete {
                        Task {
                            await deleteWishlist(wishlist)
                        }
                    }
                }
            } message: {
                Text("Вишлист будет перемещен в корзину. Вы сможете восстановить его в течение 30 дней.")
            }
            .refreshable {
                isRefreshing = true
                await wishlistVM.loadUserWishlists()
                isRefreshing = false
            }
            .onAppear {
                Task {
                    await wishlistVM.loadUserWishlists()
                }
            }
        }
    }
    
    private func deleteWishlist(_ wishlist: Wishlist) async {
        do {
            try await wishlistVM.softDeleteWishlist(wishlist)
        } catch {
        }
    }
}

struct EmptyWishlistsView: View {
    let filterOption: WishlistsView.FilterOption
    @EnvironmentObject var friendVM: FriendViewModel
    @EnvironmentObject var wishlistVM: WishlistViewModel
    
    var body: some View {
        VStack(spacing: 25) {
            Image(systemName: filterOptionIcon)
                .font(.system(size: 70))
                .foregroundColor(.secondary)
            
            VStack(spacing: 8) {
                Text(emptyTitle)
                    .font(.title2)
                    .fontWeight(.semibold)
                    .foregroundColor(.primary)
                
                Text(emptyMessage)
                    .font(.body)
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 40)
            }
            
            if filterOption == .friends && friendVM.friends.isEmpty {
                noFriendsView
            } else if filterOption == .friends && !friendVM.friends.isEmpty && wishlistVM.friendsWishlists.isEmpty {
                noFriendWishlistsView
            }
            
            if filterOption == .mine {
                createFirstWishlistButton
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding(.bottom, 50)
    }
    
    private var noFriendsView: some View {
        VStack(spacing: 12) {
            Text("Как добавить друзей:")
                .font(.headline)
                .foregroundColor(.primary)
            
            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 12) {
                    Image(systemName: "person.badge.plus")
                        .foregroundColor(.blue)
                        .font(.title3)
                    
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Добавьте друзей")
                            .font(.subheadline)
                            .fontWeight(.medium)
                        
                        Text("В разделе 'Друзья' добавьте пользователей")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }
                
                HStack(spacing: 12) {
                    Image(systemName: "envelope.badge")
                        .foregroundColor(.blue)
                        .font(.title3)
                    
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Добавьте по email")
                            .font(.subheadline)
                            .fontWeight(.medium)
                        
                        Text("Найдите друзей по их email")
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
    }
    
    private var noFriendWishlistsView: some View {
        VStack(spacing: 12) {
            Text("Как увидеть вишлисты друзей:")
                .font(.headline)
                .foregroundColor(.primary)
            
            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 12) {
                    Image(systemName: "checkmark.circle")
                        .foregroundColor(.green)
                        .font(.title3)
                    
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Друзья уже добавлены")
                            .font(.subheadline)
                            .fontWeight(.medium)
                        
                        Text("У вас есть \(friendVM.friends.count) друзей")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }
                
                HStack(spacing: 12) {
                    Image(systemName: "gift")
                        .foregroundColor(.orange)
                        .font(.title3)
                    
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Ожидайте вишлисты")
                            .font(.subheadline)
                            .fontWeight(.medium)
                        
                        Text("Ваши друзья еще не создали вишлисты или их вишлисты приватные")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }
                
                HStack(spacing: 12) {
                    Image(systemName: "person.2.fill")
                        .foregroundColor(.blue)
                        .font(.title3)
                    
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Попросите друзей")
                            .font(.subheadline)
                            .fontWeight(.medium)
                        
                        Text("Попросите друзей создать вишлист и открыть его для друзей")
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
    }
    
    private var createFirstWishlistButton: some View {
        Button(action: {
        }) {
            Text("Создать первый вишлист")
                .font(.headline)
                .foregroundColor(.white)
                .frame(maxWidth: .infinity)
                .padding()
                .background(Color.blue)
                .cornerRadius(10)
        }
        .padding(.horizontal, 40)
        .padding(.top, 10)
    }
    
    private var filterOptionIcon: String {
        switch filterOption {
        case .all: return "square.grid.2x2"
        case .mine: return "gift"
        case .friends: return "person.2"
        }
    }
    
    private var emptyTitle: String {
        switch filterOption {
        case .all: return "Нет доступных вишлистов"
        case .mine: return "Вишлистов пока нет"
        case .friends: return "Нет вишлистов друзей"
        }
    }
    
    private var emptyMessage: String {
        switch filterOption {
        case .all:
            return "Создайте вишлист или добавьте друзей, чтобы видеть их вишлисты"
        case .mine:
            return "Создайте вишлист для разных событий и поделитесь с друзьями"
        case .friends:
            return friendVM.friends.isEmpty ?
                "У вас пока нет друзей. Добавьте друзей, чтобы видеть их вишлисты." :
                "У ваших друзей пока нет вишлистов или их вишлисты приватные."
        }
    }
}
