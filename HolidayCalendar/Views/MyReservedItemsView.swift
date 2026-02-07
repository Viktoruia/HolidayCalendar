import SwiftUI

struct MyReservedItemsView: View {
    @EnvironmentObject var wishlistVM: WishlistViewModel
    @Environment(\.dismiss) var dismiss
    
    var body: some View {
        NavigationView {
            Group {
                if wishlistVM.reservedItems.isEmpty {
                    VStack(spacing: 25) {
                        Image(systemName: "hand.raised.slash")
                            .font(.system(size: 70))
                            .foregroundColor(.secondary)
                        
                        VStack(spacing: 8) {
                            Text("Нет забронированных товаров")
                                .font(.title2)
                                .fontWeight(.semibold)
                                .foregroundColor(.primary)
                            
                            Text("Вы еще не забронировали ни одного товара из вишлистов друзей")
                                .font(.body)
                                .foregroundColor(.secondary)
                                .multilineTextAlignment(.center)
                                .padding(.horizontal, 40)
                        }
                        
                        VStack(spacing: 12) {
                            Text("Как забронировать товар:")
                                .font(.headline)
                            
                            VStack(alignment: .leading, spacing: 10) {
                                HStack(spacing: 12) {
                                    Image(systemName: "person.2.fill")
                                        .foregroundColor(.blue)
                                        .font(.title3)
                                    
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text("Найдите друга")
                                            .font(.subheadline)
                                            .fontWeight(.medium)
                                        
                                        Text("Добавьте друзей или примите запросы в друзья")
                                            .font(.caption)
                                            .foregroundColor(.secondary)
                                    }
                                }
                                
                                HStack(spacing: 12) {
                                    Image(systemName: "gift")
                                        .foregroundColor(.green)
                                        .font(.title3)
                                    
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text("Просмотрите вишлисты")
                                            .font(.subheadline)
                                            .fontWeight(.medium)
                                        
                                        Text("Зайдите в вишлисты друзей и выберите понравившийся товар")
                                            .font(.caption)
                                            .foregroundColor(.secondary)
                                    }
                                }
                                
                                HStack(spacing: 12) {
                                    Image(systemName: "hand.raised.fill")
                                        .foregroundColor(.orange)
                                        .font(.title3)
                                    
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text("Забронируйте товар")
                                            .font(.subheadline)
                                            .fontWeight(.medium)
                                        
                                        Text("Нажмите кнопку 'Забронировать' рядом с товаром")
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
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .padding(.bottom, 50)
                } else {
                    List {
                        ForEach(wishlistVM.reservedItems) { item in
                            ReservedItemRow(item: item)
                        }
                    }
                    .listStyle(InsetGroupedListStyle())
                }
            }
            .navigationTitle("Мои бронирования")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Готово") {
                        dismiss()
                    }
                }
            }
            .refreshable {
                await wishlistVM.loadMyReservedItems()
            }
        }
    }
}

struct ReservedItemRow: View {
    let item: WishItem
    @EnvironmentObject var wishlistVM: WishlistViewModel
    @State private var showingUnreserveAlert = false
    @State private var isProcessing = false
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(item.title)
                    .font(.body)
                    .fontWeight(.medium)
                
                Spacer()
                
                if isProcessing {
                    ProgressView()
                        .scaleEffect(0.8)
                } else {
                    Button(role: .destructive) {
                        showingUnreserveAlert = true
                    } label: {
                        Text("Отменить")
                            .font(.caption)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(Color.red.opacity(0.1))
                            .foregroundColor(.red)
                            .cornerRadius(4)
                    }
                }
            }
            
            if let description = item.description {
                Text(description)
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .lineLimit(2)
            }
            
            HStack {
                Image(systemName: item.priority.icon)
                    .font(.caption2)
                    .foregroundColor(Color(item.priority.color))
                
                Text(item.priority.rawValue)
                    .font(.caption2)
                    .foregroundColor(Color(item.priority.color))
                
                Spacer()
                
                if let reservedAt = item.reservedAt {
                    Text("Забронировано: \(reservedAt, style: .date)")
                        .font(.caption2)
                        .foregroundColor(.secondary)
                }
            }
            
            if let link = item.link, !link.isEmpty {
                Link(destination: URL(string: link) ?? URL(string: "https://apple.com")!) {
                    HStack(spacing: 4) {
                        Image(systemName: "link")
                            .font(.caption2)
                        Text("Ссылка на товар")
                            .font(.caption2)
                            .foregroundColor(.blue)
                    }
                }
            }
        }
        .padding(.vertical, 4)
        .alert("Отменить бронирование?", isPresented: $showingUnreserveAlert) {
            Button("Нет", role: .cancel) { }
            Button("Да, отменить", role: .destructive) {
                Task {
                    await unreserveItem()
                }
            }
        } message: {
            Text("Вы уверены, что хотите отменить бронирование этого товара? Владелец вишлиста получит уведомление.")
        }
    }
    
    private func unreserveItem() async {
        isProcessing = true
        do {
            try await wishlistVM.unreserveWishItem(item)
        } catch {
        }
        isProcessing = false
    }
}
