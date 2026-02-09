import SwiftUI

struct WishItemDetailView: View {
    @StateObject private var viewModel: WishItemDetailViewModel
    @Environment(\.dismiss) var dismiss
    
    @State private var showingEditView = false
    @State private var showingDeleteAlert = false
    @State private var showingErrorAlert = false
    @State private var errorMessage: String?
    
    private let item: WishItem
    
    init(item: WishItem) {
        self.item = item
        _viewModel = StateObject(wrappedValue: WishItemDetailViewModel(
            item: item,
            wishlistRepository: DIContainer.shared.wishlistRepository,
            friendRepository: DIContainer.shared.friendRepository,
            authRepository: DIContainer.shared.authRepository
        ))
    }
    
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                VStack(alignment: .leading, spacing: 10) {
                    HStack {
                        Text(item.title)
                            .font(.title)
                            .fontWeight(.bold)
                        
                        Spacer()
                        
                        if viewModel.isMyWishlist {
                            Button {
                                showingEditView = true
                            } label: {
                                Image(systemName: "pencil")
                                    .foregroundColor(.blue)
                            }
                        }
                    }
                    
                    if let description = item.description, !description.isEmpty {
                        Text(description)
                            .font(.body)
                            .foregroundColor(.secondary)
                    }
                }
                .padding(.horizontal)
                
                HStack {
                    StatusBadge(status: item.status)
                    
                    Spacer()
                    
                    PriorityBadge(priority: item.priority)
                }
                .padding(.horizontal)
                
                if let link = item.link, !link.isEmpty, let url = URL(string: link) {
                    Link(destination: url) {
                        HStack {
                            Image(systemName: "link")
                            Text("Ссылка на товар")
                        }
                        .padding()
                        .frame(maxWidth: .infinity)
                        .background(Color.blue.opacity(0.1))
                        .cornerRadius(10)
                    }
                    .padding(.horizontal)
                }
                
                VStack(alignment: .leading, spacing: 10) {
                    InfoRow(title: "Создан", value: item.formattedCreatedAt)
                    
                    InfoRow(title: "Обновлен", value: item.formattedUpdatedAt)
                    
                    if item.isReserved, let reservedAt = item.formattedReservedAt {
                        InfoRow(title: "Забронирован", value: reservedAt)
                        
                        if let reservedBy = item.reservedUserName {
                            InfoRow(title: "Забронировал(а)", value: reservedBy)
                        }
                    }
                    
                    if item.isGifted, let giftedAt = item.formattedGiftedAt {
                        InfoRow(title: "Подарен", value: giftedAt)
                    }
                }
                .padding()
                .background(Color(.systemGray6))
                .cornerRadius(10)
                .padding(.horizontal)
                
                if viewModel.isMyWishlist {
                    VStack(spacing: 10) {
                        if item.isReserved && !item.isGifted {
                            Button {
                                Task {
                                    await viewModel.markAsGifted()
                                    dismiss()
                                }
                            } label: {
                                HStack {
                                    Image(systemName: "gift.fill")
                                    Text("Отметить как подаренное")
                                }
                                .frame(maxWidth: .infinity)
                                .padding()
                                .background(Color.purple)
                                .foregroundColor(.white)
                                .cornerRadius(10)
                            }
                        }
                        
                        Button(role: .destructive) {
                            showingDeleteAlert = true
                        } label: {
                            HStack {
                                Image(systemName: "trash")
                                Text("Удалить товар")
                            }
                            .frame(maxWidth: .infinity)
                            .padding()
                            .background(Color.red.opacity(0.1))
                            .foregroundColor(.red)
                            .cornerRadius(10)
                        }
                    }
                    .padding(.horizontal)
                }
            }
            .padding(.vertical)
        }
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            if viewModel.isMyWishlist {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button {
                        showingEditView = true
                    } label: {
                        Image(systemName: "pencil")
                    }
                }
            }
        }
        .sheet(isPresented: $showingEditView) {
            EditWishItemView(wishItem: item)
        }
        .alert("Удалить товар?", isPresented: $showingDeleteAlert) {
            Button("Отмена", role: .cancel) { }
            Button("Удалить", role: .destructive) {
                deleteWishItem()
            }
        } message: {
            Text("Это действие нельзя отменить. Товар будет удален навсегда.")
        }
        .alert("Ошибка", isPresented: $showingErrorAlert) {
            Button("OK") {
                errorMessage = nil
                showingErrorAlert = false
            }
        } message: {
            if let errorMessage = errorMessage {
                Text(errorMessage)
            }
        }
        .onAppear {
            Task {
                await viewModel.loadOwnerInfo()
            }
        }
    }
    
    private func deleteWishItem() {
        Task {
            do {
                try await viewModel.deleteItem()
                dismiss()
            } catch {
                errorMessage = "Ошибка удаления: \(error.localizedDescription)"
                showingErrorAlert = true
            }
        }
    }
}

struct StatusBadge: View {
    let status: WishItem.Status
    
    var body: some View {
        HStack(spacing: 4) {
            Image(systemName: status.icon)
                .font(.caption)
            
            Text(status.description)
                .font(.caption)
                .fontWeight(.medium)
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .background(Color(status.colorName).opacity(0.2))
        .foregroundColor(Color(status.colorName))
        .cornerRadius(4)
    }
}

struct PriorityBadge: View {
    let priority: WishItem.Priority
    
    var body: some View {
        HStack(spacing: 4) {
            Image(systemName: priority.icon)
                .font(.caption)
            
            Text(priority.rawValue)
                .font(.caption)
                .fontWeight(.medium)
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .background(Color(priority.colorName).opacity(0.2))
        .foregroundColor(Color(priority.colorName))
        .cornerRadius(4)
    }
}

struct InfoRow: View {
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
