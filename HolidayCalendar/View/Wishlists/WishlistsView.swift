import SwiftUI

struct WishlistsView: View {
    @StateObject private var viewModel: WishlistViewModel
    @State private var showingCreateWishlist = false
    @State private var showingDeletedWishlists = false
    @State private var showingMyReservedItems = false
    @State private var searchText = ""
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
    
    init() {
        _viewModel = StateObject(wrappedValue: DIContainer.shared.makeWishlistViewModel())
    }
    
    var filteredWishlists: [Wishlist] {
        let wishlists: [Wishlist]
        switch filterOption {
        case .all:
            wishlists = viewModel.visibleWishlists
        case .mine:
            wishlists = viewModel.myWishlists
        case .friends:
            wishlists = viewModel.friendsWishlists
        }
        
        if searchText.isEmpty {
            return wishlists
        } else {
            return wishlists.filter { wishlist in
                wishlist.title.localizedCaseInsensitiveContains(searchText) ||
                (wishlist.description?.localizedCaseInsensitiveContains(searchText) ?? false)
            }
        }
    }
    
    private var mainContent: some View {
        Group {
            if viewModel.isLoading && viewModel.visibleWishlists.isEmpty {
                loadingView
            } else if filteredWishlists.isEmpty {
                EmptyWishlistsView(filterOption: filterOption)
            } else {
                wishlistsListView
            }
        }
    }
    
    private var loadingView: some View {
        ProgressView("Загрузка вишлистов...")
            .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
    
    private var wishlistsListView: some View {
        List {
            ForEach(filteredWishlists) { wishlist in
                NavigationLink(destination: WishlistDetailView(wishlist: wishlist)) {
                    WishlistRow(wishlist: wishlist,
                               ownerName: getOwnerName(for: wishlist),
                               isMyWishlist: wishlist.userId == viewModel.currentUserId)
                }
            }
        }
        .listStyle(InsetGroupedListStyle())
    }
    
    var body: some View {
        NavigationView {
            mainContent
                .navigationTitle("Вишлисты")
                .searchable(text: $searchText, prompt: "Поиск вишлистов")
                .toolbar {
                    ToolbarItemGroup(placement: .navigationBarTrailing) {
                        menuButton
                    }
                }
                .sheet(isPresented: $showingCreateWishlist) {
                    CreateWishlistView(onWishlistCreated: {
                        Task {
                            await viewModel.loadMyWishlists()
                        }
                    })
                }
                .sheet(isPresented: $showingDeletedWishlists) {
                    DeletedWishlistsView()
                }
                .sheet(isPresented: $showingMyReservedItems) {
                    MyReservedItemsView()
                }
                .alert("Ошибка", isPresented: .constant(viewModel.error != nil)) {
                    Button("OK") {
                        viewModel.error = nil
                    }
                } message: {
                    if let error = viewModel.error {
                        Text(error.localizedDescription)
                    }
                }
                .refreshable {
                    await viewModel.loadMyWishlists()
                }
                .onAppear {
                    Task {
                        await viewModel.loadMyWishlists()
                    }
                }
        }
    }
    
    private var menuButton: some View {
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
            
            if viewModel.myReservedItemsCount > 0 {
                Button {
                    showingMyReservedItems = true
                } label: {
                    Label("Мои бронирования (\(viewModel.myReservedItemsCount))", systemImage: "hand.raised")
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
    
    private func getOwnerName(for wishlist: Wishlist) -> String? {
        if wishlist.userId == viewModel.currentUserId {
            return "Вы"
        }
        
        return nil
    }
}
