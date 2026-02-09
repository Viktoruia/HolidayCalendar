import SwiftUI

struct MyReservedItemsView: View {
    @Environment(\.dismiss) var dismiss
    @StateObject private var viewModel: WishlistViewModel
    @State private var errorMessage: String?
    @State private var showErrorAlert = false
    
    init() {
        _viewModel = StateObject(wrappedValue: DIContainer.shared.makeWishlistViewModel())
    }
    
    var body: some View {
        NavigationView {
            Group {
                if viewModel.reservedItems.isEmpty {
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
                        ForEach(viewModel.reservedItems) { item in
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
                await loadMyReservedItems()
            }
            .onAppear {
                Task {
                    await loadMyReservedItems()
                }
            }
            .alert("Ошибка", isPresented: $showErrorAlert) {
                Button("OK") {
                    errorMessage = nil
                    showErrorAlert = false
                }
            } message: {
                if let errorMessage = errorMessage {
                    Text(errorMessage)
                }
            }
        }
    }
    
    private func loadMyReservedItems() async {
        do {
            await viewModel.loadMyReservedItems()
        } catch {
            errorMessage = "Ошибка загрузки забронированных товаров: \(error.localizedDescription)"
            showErrorAlert = true
        }
    }
}

struct ReservedItemRow: View {
    let item: WishItem
    @StateObject private var viewModel: WishlistViewModel
    @State private var showingUnreserveAlert = false
    @State private var isProcessing = false
    @State private var errorMessage: String?
    @State private var showErrorAlert = false
    
    init(item: WishItem) {
        self.item = item
        _viewModel = StateObject(wrappedValue: DIContainer.shared.makeWishlistViewModel())
    }
    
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
                    .foregroundColor(Color(item.priority.colorName))
                
                Text(item.priority.rawValue)
                    .font(.caption2)
                    .foregroundColor(Color(item.priority.colorName))
                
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
        .alert("Ошибка", isPresented: $showErrorAlert) {
            Button("OK") {
                errorMessage = nil
                showErrorAlert = false
            }
        } message: {
            if let errorMessage = errorMessage {
                Text(errorMessage)
            }
        }
    }
    
    private func unreserveItem() async {
        isProcessing = true
        errorMessage = nil
        
        do {
            try await viewModel.unreserveWishItem(item)
        } catch {
            errorMessage = "Ошибка отмены бронирования: \(error.localizedDescription)"
            showErrorAlert = true
        }
        
        isProcessing = false
    }
}
