import SwiftUI

struct WishlistDetailView: View {
    @StateObject private var viewModel: WishlistDetailViewModel
    @Environment(\.dismiss) private var dismiss
    
    @State private var showingAddItem = false
    @State private var showingEditView = false
    @State private var showingReserveDialog = false
    @State private var searchText = ""
    @State private var selectedItem: WishItem?
    @State private var reserveMessage = ""
    @State private var showingErrorAlert = false
    
    private let wishlist: Wishlist
    
    init(wishlist: Wishlist) {
        self.wishlist = wishlist
        _viewModel = StateObject(wrappedValue: DIContainer.shared.makeWishlistDetailViewModel(wishlist: wishlist))
    }
    
    var body: some View {
        VStack(spacing: 0) {
            WishlistHeaderView(
                wishlist: viewModel.wishlist,
                ownerName: viewModel.ownerName,
                isMyWishlist: viewModel.isMyWishlist,
                onEdit: { showingEditView = true }
            )
            
            if !viewModel.wishItems.isEmpty {
                WishlistStatsView(
                    available: viewModel.availableItems.count,
                    reserved: viewModel.reservedItems.count,
                    gifted: viewModel.giftedItems.count
                )
                .padding(.horizontal)
                .padding(.top)
            }
            
            if viewModel.isLoading {
                ProgressView("Загрузка товаров...")
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else if viewModel.wishItems.isEmpty {
                EmptyWishlistView(
                    isMyWishlist: viewModel.isMyWishlist,
                    onAddItem: { showingAddItem = true }
                )
            } else {
                WishlistItemsListView(
                    wishlist: viewModel.wishlist,
                    items: viewModel.filteredItems(searchText),
                    isMyWishlist: viewModel.isMyWishlist,
                    onReserve: { item in
                        selectedItem = item
                        showingReserveDialog = true
                    },
                    onEdit: { item in
                        selectedItem = item
                        showingEditView = true
                    },
                    onDelete: { item in
                        Task {
                            await viewModel.deleteItem(item)
                        }
                    },
                    onArchive: { item in
                        Task {
                            await viewModel.archiveItem(item)
                        }
                    },
                    onMarkAsGifted: { item in
                        Task {
                            await viewModel.markAsGifted(item)
                        }
                    }
                )
            }
        }
        .navigationBarTitleDisplayMode(.inline)
        .searchable(text: $searchText, prompt: "Поиск товаров")
        .toolbar {
            if viewModel.isMyWishlist {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button {
                        showingAddItem = true
                    } label: {
                        Image(systemName: "plus")
                    }
                }
            }
        }
        .sheet(isPresented: $showingAddItem) {
            if let wishlistId = viewModel.wishlist.id {
                AddWishItemView(wishlistId: wishlistId)
            }
        }
        .sheet(isPresented: $showingEditView) {
            EditWishlistView(wishlist: viewModel.wishlist)
                .onDisappear {
                    Task {
                        await viewModel.loadItems()
                        await viewModel.loadOwnerInfo()
                    }
                }
        }
        .sheet(item: $selectedItem) { item in
            if viewModel.isMyWishlist {
                EditWishItemView(wishItem: item)
            }
        }
        .alert("Забронировать товар", isPresented: $showingReserveDialog) {
            TextField("Сообщение (опционально)", text: $reserveMessage)
            
            Button("Отмена", role: .cancel) {
                reserveMessage = ""
                selectedItem = nil
            }
            Button("Забронировать") {
                if let item = selectedItem {
                    Task {
                        await viewModel.reserveItem(item, message: reserveMessage)
                        reserveMessage = ""
                        selectedItem = nil
                    }
                }
            }
        } message: {
            if let item = selectedItem {
                Text("Вы собираетесь забронировать \"\(item.title)\". Владелец получит уведомление.")
            }
        }
        .alert("Ошибка", isPresented: $showingErrorAlert) {
            Button("OK") {
                viewModel.error = nil
                showingErrorAlert = false
            }
        } message: {
            if let error = viewModel.error {
                Text(error.localizedDescription)
            }
        }
        .onChange(of: viewModel.error) { error in
            showingErrorAlert = error != nil
        }
        .onAppear {
            Task {
                await viewModel.loadItems()
                await viewModel.loadOwnerInfo()
            }
        }
        .refreshable {
            await viewModel.loadItems()
        }
    }
}

struct WishlistHeaderView: View {
    let wishlist: Wishlist
    let ownerName: String?
    let isMyWishlist: Bool
    let onEdit: () -> Void
    
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                VStack(alignment: .leading, spacing: 4) {
                    HStack {
                        Text(wishlist.title)
                            .font(.title2)
                            .fontWeight(.bold)
                        
                        if !isMyWishlist {
                            ownerBadge
                        }
                    }
                    
                    if let description = wishlist.description, !description.isEmpty {
                        Text(description)
                            .font(.body)
                            .foregroundColor(.secondary)
                    }
                    
                    HStack {
                        Image(systemName: wishlist.theme.icon)
                            .foregroundColor(wishlist.theme.color)
                        Text(wishlist.theme.rawValue)
                            .font(.caption)
                            .foregroundColor(.secondary)
                        
                        Spacer()
                        
                        Image(systemName: wishlist.privacy.icon)
                            .foregroundColor(.secondary)
                            .font(.caption)
                    }
                }
                
                if isMyWishlist {
                    Button(action: onEdit) {
                        Image(systemName: "pencil")
                            .foregroundColor(.blue)
                    }
                }
            }
            .padding()
            .background(Color(.systemBackground))
        }
    }
    
    private var ownerBadge: some View {
        HStack(spacing: 4) {
            Image(systemName: "person.fill")
                .font(.caption2)
            
            if let ownerName = ownerName {
                Text(ownerName)
                    .font(.caption2)
            } else {
                Text("Друг")
                    .font(.caption2)
            }
        }
        .padding(.horizontal, 6)
        .padding(.vertical, 2)
        .background(Color.green.opacity(0.1))
        .cornerRadius(4)
    }
}

struct WishlistStatsView: View {
    let available: Int
    let reserved: Int
    let gifted: Int
    
    var body: some View {
        HStack(spacing: 15) {
            WishlistStatCard(
                title: "Доступно",
                value: "\(available)",
                icon: "checkmark.circle",
                color: .green
            )
            
            WishlistStatCard(
                title: "Забронировано",
                value: "\(reserved)",
                icon: "hand.raised",
                color: .orange
            )
            
            WishlistStatCard(
                title: "Подарено",
                value: "\(gifted)",
                icon: "gift.fill",
                color: .purple
            )
        }
    }
}

struct WishlistStatCard: View {
    let title: String
    let value: String
    let icon: String
    let color: Color
    
    var body: some View {
        VStack(spacing: 6) {
            Image(systemName: icon)
                .font(.title3)
                .foregroundColor(color)
            
            Text(value)
                .font(.title2)
                .fontWeight(.bold)
                .foregroundColor(color)
            
            Text(title)
                .font(.caption2)
                .foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 10)
        .background(color.opacity(0.1))
        .cornerRadius(8)
    }
}

struct EmptyWishlistView: View {
    let isMyWishlist: Bool
    let onAddItem: () -> Void
    
    var body: some View {
        VStack(spacing: 20) {
            Image(systemName: isMyWishlist ? "gift" : "hand.raised.slash")
                .font(.system(size: 60))
                .foregroundColor(.secondary)
            
            Text(isMyWishlist ? "Вишлист пуст" : "Нет доступных товаров")
                .font(.title2)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 40)
            
            if isMyWishlist {
                Button("Добавить первый товар") {
                    onAddItem()
                }
                .padding()
                .background(Color.blue)
                .foregroundColor(.white)
                .cornerRadius(10)
            } else {
                Text("Товары появятся здесь, когда владелец их добавит")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

struct WishlistItemsListView: View {
    let wishlist: Wishlist
    let items: [WishItem]
    let isMyWishlist: Bool
    let onReserve: (WishItem) -> Void
    let onEdit: (WishItem) -> Void
    let onDelete: (WishItem) -> Void
    let onArchive: (WishItem) -> Void
    let onMarkAsGifted: (WishItem) -> Void
    
    var availableItems: [WishItem] {
        items.filter { !$0.isReserved && !$0.isGifted }
    }
    
    var reservedItems: [WishItem] {
        items.filter { $0.isReserved && !$0.isGifted }
    }
    
    var giftedItems: [WishItem] {
        items.filter { $0.isGifted }
    }
    
    var body: some View {
        List {
            if !availableItems.isEmpty {
                Section(header: Text("Доступно (\(availableItems.count))")) {
                    ForEach(availableItems) { item in
                        WishItemRow(item: item)
                            .swipeActions(edge: .trailing) {
                                if isMyWishlist {
                                    Button {
                                        onEdit(item)
                                    } label: {
                                        Label("Редактировать", systemImage: "pencil")
                                    }
                                    .tint(.blue)
                                } else {
                                    Button {
                                        onReserve(item)
                                    } label: {
                                        Label("Забронировать", systemImage: "hand.raised")
                                    }
                                    .tint(.green)
                                }
                            }
                            .swipeActions(edge: .leading) {
                                if isMyWishlist {
                                    Button(role: .destructive) {
                                        onDelete(item)
                                    } label: {
                                        Label("Удалить", systemImage: "trash")
                                    }
                                }
                            }
                    }
                }
            }
            
            if !reservedItems.isEmpty {
                Section(header: Text("Забронировано (\(reservedItems.count))")) {
                    ForEach(reservedItems) { item in
                        WishlistReservedItemRow(item: item)
                            .swipeActions {
                                if isMyWishlist {
                                    Button {
                                        onMarkAsGifted(item)
                                    } label: {
                                        Label("Подарено", systemImage: "gift.fill")
                                    }
                                    .tint(.purple)
                                }
                            }
                    }
                }
            }
            
            if !giftedItems.isEmpty {
                Section(header: Text("Подарено (\(giftedItems.count))")) {
                    ForEach(giftedItems) { item in
                        WishlistGiftedItemRow(item: item)
                    }
                }
            }
        }
        .listStyle(InsetGroupedListStyle())
    }
}

struct WishlistReservedItemRow: View {
    let item: WishItem
    
    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(item.title)
                    .font(.body)
                    .fontWeight(.medium)
                    .foregroundColor(.orange)
                
                Spacer()
                
                Image(systemName: "hand.raised.fill")
                    .foregroundColor(.orange)
                    .font(.caption)
            }
            
            if let reservedByName = item.reservedUserName {
                Text("Забронировал(а): \(reservedByName)")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            
            if let reservedAt = item.reservedAt {
                Text("Дата: \(reservedAt, style: .date)")
                    .font(.caption2)
                    .foregroundColor(.secondary)
            }
        }
        .padding(.vertical, 4)
    }
}

struct WishlistGiftedItemRow: View {
    let item: WishItem
    
    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(item.title)
                    .font(.body)
                    .strikethrough()
                    .foregroundColor(.gray)
                
                Spacer()
                
                Image(systemName: "gift.fill")
                    .foregroundColor(.purple)
                    .font(.caption)
            }
            
            if let giftedAt = item.giftedAt {
                Text("Подарен: \(giftedAt, style: .date)")
                    .font(.caption2)
                    .foregroundColor(.secondary)
            }
        }
        .padding(.vertical, 4)
    }
}
