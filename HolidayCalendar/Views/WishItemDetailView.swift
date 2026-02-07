import SwiftUI

struct WishItemDetailView: View {
    let item: WishItem
    let wishlist: Wishlist
    @EnvironmentObject var wishlistVM: WishlistViewModel
    @Environment(\.dismiss) var dismiss
    
    @State private var showingEditView = false
    @State private var showingDeleteAlert = false
    
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                VStack(alignment: .leading, spacing: 10) {
                    Text(item.title)
                        .font(.title)
                        .fontWeight(.bold)
                    
                    if let description = item.description, !description.isEmpty {
                        Text(description)
                            .font(.body)
                            .foregroundColor(.secondary)
                    }
                }
                .padding()
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color(.systemBackground))
                .cornerRadius(10)
                .padding(.horizontal)
                .padding(.top)
                
                VStack(alignment: .leading, spacing: 10) {
                    Text("Информация")
                        .font(.headline)
                    
                    HStack {
                        Image(systemName: item.priority.icon)
                            .foregroundColor(Color(item.priority.color))
                        
                        Text("Приоритет: \(item.priority.rawValue)")
                            .font(.body)
                        
                        Spacer()
                        
                        Text(item.status.description)
                            .font(.caption)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(Color(item.status.color).opacity(0.2))
                            .foregroundColor(Color(item.status.color))
                            .cornerRadius(4)
                    }
                    
                    if item.isReserved {
                        VStack(alignment: .leading, spacing: 8) {
                            HStack {
                                Image(systemName: "hand.raised.fill")
                                    .foregroundColor(.orange)
                                Text("Забронировано")
                                    .font(.subheadline)
                                    .fontWeight(.medium)
                            }
                            
                            if let reservedByName = item.reservedUserName {
                                HStack {
                                    Text("Пользователем:")
                                        .font(.caption)
                                        .foregroundColor(.secondary)
                                    Text(reservedByName)
                                        .font(.body)
                                }
                            }
                            
                            if let reservedAt = item.reservedAt {
                                HStack {
                                    Text("Дата:")
                                        .font(.caption)
                                        .foregroundColor(.secondary)
                                    Text(reservedAt, style: .date)
                                        .font(.body)
                                }
                            }
                        }
                        .padding()
                        .background(Color.orange.opacity(0.1))
                        .cornerRadius(8)
                    } else if item.isGifted {
                        VStack(alignment: .leading, spacing: 8) {
                            HStack {
                                Image(systemName: "gift.fill")
                                    .foregroundColor(.purple)
                                Text("Подарено")
                                    .font(.subheadline)
                                    .fontWeight(.medium)
                            }
                            
                            if let giftedAt = item.giftedAt {
                                HStack {
                                    Text("Дата:")
                                        .font(.caption)
                                        .foregroundColor(.secondary)
                                    Text(giftedAt, style: .date)
                                        .font(.body)
                                }
                            }
                        }
                        .padding()
                        .background(Color.purple.opacity(0.1))
                        .cornerRadius(8)
                    } else if item.isArchived {
                        VStack(alignment: .leading, spacing: 8) {
                            HStack {
                                Image(systemName: "archivebox.fill")
                                    .foregroundColor(.brown)
                                Text("Архивировано")
                                    .font(.subheadline)
                                    .fontWeight(.medium)
                            }
                            
                            Text("Товар скрыт из основного списка")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                        .padding()
                        .background(Color.brown.opacity(0.1))
                        .cornerRadius(8)
                    }
                }
                .padding()
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color(.systemBackground))
                .cornerRadius(10)
                .padding(.horizontal)
                
                if let link = item.link, !link.isEmpty, let url = URL(string: link) {
                    VStack(alignment: .leading, spacing: 10) {
                        Text("Ссылка на товар")
                            .font(.headline)
                        
                        Link(destination: url) {
                            HStack {
                                Image(systemName: "link")
                                    .foregroundColor(.blue)
                                Text("Открыть ссылку")
                                    .foregroundColor(.blue)
                                    .underline()
                                Spacer()
                                Image(systemName: "arrow.up.right")
                                    .font(.caption)
                                    .foregroundColor(.blue)
                            }
                            .padding()
                            .background(Color.blue.opacity(0.1))
                            .cornerRadius(10)
                        }
                    }
                    .padding()
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color(.systemBackground))
                    .cornerRadius(10)
                    .padding(.horizontal)
                }
                
                VStack(alignment: .leading, spacing: 10) {
                    Text("Детали")
                        .font(.headline)
                    
                    HStack {
                        Text("Создано:")
                            .foregroundColor(.secondary)
                            .font(.caption)
                        Spacer()
                        Text(item.createdAt, style: .date)
                            .font(.caption)
                    }
                    
                    HStack {
                        Text("Обновлено:")
                            .foregroundColor(.secondary)
                            .font(.caption)
                        Spacer()
                        Text(item.updatedAt, style: .date)
                            .font(.caption)
                    }
                }
                .padding()
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color(.systemBackground))
                .cornerRadius(10)
                .padding(.horizontal)
                
                VStack(spacing: 12) {
                    Button {
                        showingEditView = true
                    } label: {
                        HStack {
                            Image(systemName: "pencil")
                            Text("Редактировать товар")
                                .fontWeight(.semibold)
                        }
                        .frame(maxWidth: .infinity)
                    }
                    .padding()
                    .background(Color.blue)
                    .foregroundColor(.white)
                    .cornerRadius(10)
                    
                    Button(role: .destructive) {
                        showingDeleteAlert = true
                    } label: {
                        HStack {
                            Image(systemName: "trash")
                            Text("Удалить товар")
                                .fontWeight(.semibold)
                        }
                        .frame(maxWidth: .infinity)
                    }
                    .padding()
                    .background(Color.red.opacity(0.9))
                    .foregroundColor(.white)
                    .cornerRadius(10)
                }
                .padding(.horizontal)
                .padding(.bottom, 30)
            }
        }
        .background(Color(.systemGroupedBackground))
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Button {
                    showingEditView = true
                } label: {
                    Image(systemName: "pencil")
                }
            }
        }
        .sheet(isPresented: $showingEditView) {
            EditWishItemView(wishItem: item, wishlist: wishlist)
                .environmentObject(wishlistVM)
        }
        .alert("Удалить товар?", isPresented: $showingDeleteAlert) {
            Button("Отмена", role: .cancel) { }
            Button("Удалить", role: .destructive) {
                deleteWishItem()
            }
        } message: {
            Text("Это действие нельзя отменить. Товар будет удален навсегда.")
        }
    }
    
    private func deleteWishItem() {
        Task {
            do {
                try await wishlistVM.deleteWishItemPermanently(item)
                dismiss()
            } catch {
            }
        }
    }
}
