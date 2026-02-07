import SwiftUI

struct WishlistDetailView: View {
    let wishlist: Wishlist
    @EnvironmentObject var wishlistVM: WishlistViewModel
    @EnvironmentObject var friendVM: FriendViewModel
    @Environment(\.dismiss) var dismiss
    
    @State private var showingAddItem = false
    @State private var showingEditItem = false
    @State private var showingEditWishlist = false
    @State private var showingReserveDialog = false
    @State private var searchText = ""
    @State private var wishItemToEdit: WishItem?
    @State private var wishItemToReserve: WishItem?
    @State private var showDeleteWishlistAlert = false
    @State private var reserveMessage = ""
    @State private var ownerInfo: (name: String, email: String?, isAppUser: Bool)?
    @State private var isLoadingOwner = false
    
    private var isMyWishlist: Bool {
        wishlist.userId == FirebaseManager.shared.currentUserId
    }
    
    var filteredItems: [WishItem] {
        let activeItems = wishlistVM.wishItems.filter { !$0.isArchived }
        
        if searchText.isEmpty {
            return activeItems
        } else {
            return activeItems.filter { item in
                item.title.localizedCaseInsensitiveContains(searchText) ||
                (item.description?.localizedCaseInsensitiveContains(searchText) ?? false)
            }
        }
    }
    
    var availableItems: [WishItem] {
        filteredItems.filter { !$0.isReserved && !$0.isGifted }
    }
    
    var reservedItems: [WishItem] {
        filteredItems.filter { $0.isReserved && !$0.isGifted }
    }
    
    var giftedItems: [WishItem] {
        filteredItems.filter { $0.isGifted }
    }
    
    var body: some View {
        VStack {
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
                                .foregroundColor(Color(wishlist.theme.color))
                            Text(wishlist.theme.rawValue)
                                .font(.caption)
                                .foregroundColor(.secondary)
                            
                            Spacer()
                            
                            Image(systemName: wishlist.privacy.icon)
                                .foregroundColor(.secondary)
                                .font(.caption)
                                .help(wishlist.privacy.description)
                        }
                    }
                    
                    Spacer()
                }
                .padding()
                .background(Color(.systemBackground))
                .cornerRadius(10)
                .padding(.horizontal)
                .padding(.top)
            }
            
            if !isMyWishlist, let owner = ownerInfo {
                ownerInfoView(owner: owner)
                    .padding(.horizontal)
            }
            
            if !isMyWishlist && wishlist.privacy == .friendsOnly {
                friendAccessInfoView
                    .padding(.horizontal)
            }
            
            if !wishlistVM.wishItems.isEmpty {
                StatsView(
                    available: availableItems.count,
                    reserved: reservedItems.count,
                    gifted: giftedItems.count,
                    total: filteredItems.count
                )
                .padding(.horizontal)
            }
            
            if wishlistVM.isLoading {
                ProgressView("Загрузка желаний...")
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else if filteredItems.isEmpty {
                VStack(spacing: 20) {
                    Image(systemName: isMyWishlist ? "gift" : "hand.raised.slash")
                        .font(.system(size: 60))
                        .foregroundColor(.secondary)
                    
                    Text(isMyWishlist ? "В этом вишлисте пока нет желаний" : "В этом вишлисте пока нет доступных товаров")
                        .font(.title2)
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 40)
                    
                    if isMyWishlist {
                        Button("Добавить первое желание") {
                            showingAddItem = true
                        }
                        .padding()
                        .background(Color.blue)
                        .foregroundColor(.white)
                        .cornerRadius(10)
                    } else {
                        Text("Когда владелец добавит товары, они появятся здесь")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                List {
                    if !availableItems.isEmpty {
                        Section(header: Text("Доступно (\(availableItems.count))")) {
                            ForEach(availableItems) { item in
                                WishItemRow(item: item)
                                    .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                                        if isMyWishlist {
                                            Button {
                                                wishItemToEdit = item
                                                showingEditItem = true
                                            } label: {
                                                Label("Редактировать", systemImage: "pencil")
                                            }
                                            .tint(.blue)
                                            
                                            Button(role: .destructive) {
                                                deleteWishItem(item)
                                            } label: {
                                                Label("Удалить", systemImage: "trash")
                                            }
                                        } else {
                                            if wishlistVM.canReserveItem(item) {
                                                Button {
                                                    wishItemToReserve = item
                                                    showingReserveDialog = true
                                                } label: {
                                                    Label("Забронировать", systemImage: "hand.raised")
                                                }
                                                .tint(.green)
                                            }
                                        }
                                    }
                                    .swipeActions(edge: .leading, allowsFullSwipe: false) {
                                        if isMyWishlist {
                                            Button {
                                                archiveWishItem(item)
                                            } label: {
                                                Label("Архивировать", systemImage: "archivebox")
                                            }
                                            .tint(.orange)
                                        }
                                    }
                                    .contextMenu {
                                        if isMyWishlist {
                                            Button {
                                                wishItemToEdit = item
                                                showingEditItem = true
                                            } label: {
                                                Label("Редактировать", systemImage: "pencil")
                                            }
                                            
                                            Button(role: .destructive) {
                                                deleteWishItem(item)
                                            } label: {
                                                Label("Удалить", systemImage: "trash")
                                            }
                                            
                                            Divider()
                                            
                                            Button {
                                                archiveWishItem(item)
                                            } label: {
                                                Label("Архивировать", systemImage: "archivebox")
                                            }
                                        } else if wishlistVM.canReserveItem(item) {
                                            Button {
                                                wishItemToReserve = item
                                                showingReserveDialog = true
                                            } label: {
                                                Label("Забронировать", systemImage: "hand.raised")
                                            }
                                        }
                                    }
                            }
                        }
                    }
                    
                    if !reservedItems.isEmpty {
                        Section(header: Text("Забронировано (\(reservedItems.count))")) {
                            ForEach(reservedItems) { item in
                                ReservedItemDetailRow(item: item, isMyWishlist: isMyWishlist)
                                    .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                                        if isMyWishlist {
                                            Button {
                                                markAsGifted(item)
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
                                GiftedItemRow(item: item)
                            }
                        }
                    }
                }
                .listStyle(InsetGroupedListStyle())
            }
        }
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Menu {
                    if isMyWishlist {
                        Button {
                            showingAddItem = true
                        } label: {
                            Label("Добавить желание", systemImage: "plus")
                        }
                        
                        Button {
                            showingEditWishlist = true
                        } label: {
                            Label("Редактировать вишлист", systemImage: "pencil")
                        }
                        
                        Divider()
                        
                        Button(role: .destructive) {
                            showDeleteWishlistAlert = true
                        } label: {
                            Label("Удалить вишлист", systemImage: "trash")
                        }
                    } else {
                        Button {
                        } label: {
                            Label("Поделиться", systemImage: "square.and.arrow.up")
                        }
                    }
                } label: {
                    Image(systemName: "ellipsis.circle")
                }
            }
        }
        .searchable(text: $searchText, prompt: "Поиск желаний")
        .sheet(isPresented: $showingAddItem) {
            AddWishItemView(wishlist: wishlist)
                .environmentObject(wishlistVM)
        }
        .sheet(isPresented: $showingEditItem) {
            if let wishItemToEdit = wishItemToEdit {
                EditWishItemView(wishItem: wishItemToEdit, wishlist: wishlist)
                    .environmentObject(wishlistVM)
            }
        }
        .sheet(isPresented: $showingEditWishlist) {
            EditWishlistView(wishlist: wishlist)
                .environmentObject(wishlistVM)
        }
        .alert("Удалить вишлист?", isPresented: $showDeleteWishlistAlert) {
            Button("Отмена", role: .cancel) { }
            Button("Удалить", role: .destructive) {
                deleteWishlist()
            }
        } message: {
            Text("Вишлист будет перемещен в корзину. Все товары останутся в архиве.")
        }
        .alert("Бронирование товара", isPresented: $showingReserveDialog) {
            TextField("Сообщение владельцу (необязательно)", text: $reserveMessage)
            
            Button("Отмена", role: .cancel) {
                reserveMessage = ""
            }
            Button("Забронировать") {
                if let item = wishItemToReserve {
                    Task {
                        await reserveWishItem(item)
                    }
                }
            }
        } message: {
            if let item = wishItemToReserve {
                Text("Вы собираетесь забронировать товар '\(item.title)'. Владелец вишлиста получит уведомление.")
            }
        }
        .onAppear {
            Task {
                await wishlistVM.loadWishItems(for: wishlist.id ?? "")
                await loadOwnerInfo()
            }
        }
    }
    
    private var ownerBadge: some View {
        Group {
            if isLoadingOwner {
                ProgressView()
                    .scaleEffect(0.7)
            } else if let owner = ownerInfo {
                HStack(spacing: 4) {
                    Image(systemName: "person.fill")
                        .font(.caption2)
                    
                    Text(owner.name)
                        .font(.caption2)
                        .foregroundColor(.secondary)
                }
                .padding(.horizontal, 6)
                .padding(.vertical, 2)
                .background(Color.green.opacity(0.1))
                .cornerRadius(4)
            } else {
                Text("Друг")
                    .font(.caption2)
                    .foregroundColor(.secondary)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 2)
                    .background(Color.gray.opacity(0.1))
                    .cornerRadius(4)
            }
        }
    }
    
    private func ownerInfoView(owner: (name: String, email: String?, isAppUser: Bool)) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Image(systemName: "person.circle")
                    .foregroundColor(.blue)
                
                Text("Владелец вишлиста")
                    .font(.subheadline)
                    .fontWeight(.medium)
            }
            
            VStack(alignment: .leading, spacing: 4) {
                HStack {
                    Text(owner.name)
                        .font(.body)
                        .fontWeight(.medium)
                    
                    if owner.isAppUser {
                        Image(systemName: "checkmark.seal.fill")
                            .font(.caption)
                            .foregroundColor(.green)
                            .help("Пользователь приложения")
                    }
                }
                
                if let email = owner.email {
                    Text(email)
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                
                Text("Вы можете просматривать этот вишлист, так как вы друзья")
                    .font(.caption2)
                    .foregroundColor(.secondary)
                    .padding(.top, 2)
            }
        }
        .padding()
        .background(Color.blue.opacity(0.1))
        .cornerRadius(10)
    }
    
    private var friendAccessInfoView: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Image(systemName: "hand.raised.fill")
                    .foregroundColor(.orange)
                
                Text("Вы можете бронировать товары")
                    .font(.subheadline)
                    .fontWeight(.medium)
            }
            
            Text("Нажмите на товар или проведите вправо, чтобы забронировать его. Владелец получит уведомление.")
                .font(.caption)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.leading)
        }
        .padding()
        .background(Color.orange.opacity(0.1))
        .cornerRadius(10)
    }
    
    private func loadOwnerInfo() async {
        if !isMyWishlist {
            isLoadingOwner = true
            ownerInfo = await wishlistVM.getWishlistOwner(for: wishlist)
            isLoadingOwner = false
        }
    }
    
    private func deleteWishlist() {
        Task {
            do {
                try await wishlistVM.softDeleteWishlist(wishlist)
                dismiss()
            } catch {
            }
        }
    }
    
    private func deleteWishItem(_ item: WishItem) {
        Task {
            do {
                try await wishlistVM.deleteWishItemPermanently(item)
            } catch {
            }
        }
    }
    
    private func archiveWishItem(_ item: WishItem) {
        Task {
            do {
                try await wishlistVM.archiveWishItem(item)
            } catch {
            }
        }
    }
    
    private func markAsGifted(_ item: WishItem) {
        Task {
            do {
                try await wishlistVM.markAsGifted(item)
            } catch {
            }
        }
    }
    
    private func reserveWishItem(_ item: WishItem) async {
        do {
            try await wishlistVM.reserveWishItem(item, message: reserveMessage.isEmpty ? nil : reserveMessage)
            reserveMessage = ""
        } catch {
        }
    }
}

struct StatsView: View {
    let available: Int
    let reserved: Int
    let gifted: Int
    let total: Int
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Статистика")
                .font(.headline)
                .foregroundColor(.primary)
            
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
        .padding()
        .background(Color(.systemBackground))
        .cornerRadius(10)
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

struct ReservedItemDetailRow: View {
    let item: WishItem
    let isMyWishlist: Bool
    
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
                Text("Забронировано: \(reservedByName)")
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

struct GiftedItemRow: View {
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
                Text("Подарено: \(giftedAt, style: .date)")
                    .font(.caption2)
                    .foregroundColor(.secondary)
            }
        }
        .padding(.vertical, 4)
    }
}
