import SwiftUI

struct EditWishItemView: View {
    @EnvironmentObject var wishlistVM: WishlistViewModel
    @Environment(\.dismiss) var dismiss
    
    let wishItem: WishItem
    let wishlist: Wishlist
    @State private var title: String
    @State private var description: String
    @State private var link: String
    @State private var selectedPriority: WishItem.Priority
    @State private var isSaving = false
    @State private var errorMessage: String?
    @State private var showDeleteAlert = false
    @State private var showArchiveAlert = false
    
    init(wishItem: WishItem, wishlist: Wishlist) {
        self.wishItem = wishItem
        self.wishlist = wishlist
        _title = State(initialValue: wishItem.title)
        _description = State(initialValue: wishItem.description ?? "")
        _link = State(initialValue: wishItem.link ?? "")
        _selectedPriority = State(initialValue: wishItem.priority)
    }
    
    var body: some View {
        NavigationView {
            Form {
                Section(header: Text("Основная информация")) {
                    TextField("Название подарка", text: $title)
                        .textInputAutocapitalization(.sentences)
                    
                    TextField("Описание (необязательно)", text: $description, axis: .vertical)
                        .lineLimit(3...6)
                    
                    TextField("Ссылка на товар (необязательно)", text: $link)
                        .keyboardType(.URL)
                        .autocapitalization(.none)
                        .autocorrectionDisabled()
                        .onChange(of: link) { newValue in
                            if !newValue.isEmpty && !newValue.hasPrefix("http") {
                                link = "https://" + newValue
                            }
                        }
                }
                
                Section(header: Text("Дополнительно")) {
                    Picker("Приоритет", selection: $selectedPriority) {
                        ForEach(WishItem.Priority.allCases, id: \.self) { priority in
                            HStack {
                                Image(systemName: priority.icon)
                                    .foregroundColor(Color(priority.color))
                                Text(priority.rawValue)
                            }
                            .tag(priority)
                        }
                    }
                    .pickerStyle(MenuPickerStyle())
                }
                
                Section(header: Text("Статус")) {
                    HStack {
                        Text("Статус")
                        Spacer()
                        Text(wishItem.status.description)
                            .font(.caption)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(Color(wishItem.status.color).opacity(0.2))
                            .foregroundColor(Color(wishItem.status.color))
                            .cornerRadius(4)
                    }
                    
                    if wishItem.isReserved {
                        HStack {
                            Text("Забронирован")
                            Spacer()
                            Text(wishItem.reservedUserName ?? "")
                                .foregroundColor(.secondary)
                        }
                        
                        if let reservedAt = wishItem.reservedAt {
                            HStack {
                                Text("Дата бронирования")
                                Spacer()
                                Text(reservedAt, style: .date)
                                    .foregroundColor(.secondary)
                            }
                        }
                    }
                    
                    if wishItem.isGifted {
                        HStack {
                            Text("Подарен")
                            Spacer()
                            Text(wishItem.giftedAt ?? Date(), style: .date)
                                .foregroundColor(.secondary)
                        }
                    }
                    
                    if wishItem.isArchived {
                        HStack {
                            Text("Архивирован")
                                .foregroundColor(.brown)
                            Spacer()
                            Image(systemName: "archivebox")
                                .foregroundColor(.brown)
                        }
                    }
                }
                
                Section(header: Text("Детали")) {
                    HStack {
                        Text("Создан")
                        Spacer()
                        Text(wishItem.createdAt, style: .date)
                            .foregroundColor(.secondary)
                    }
                    
                    HStack {
                        Text("Обновлен")
                        Spacer()
                        Text(wishItem.updatedAt, style: .date)
                            .foregroundColor(.secondary)
                    }
                }
                
                Section(header: Text("Управление")) {
                    Button(role: .destructive) {
                        showDeleteAlert = true
                    } label: {
                        HStack {
                            Image(systemName: "trash")
                            Text("Удалить товар")
                        }
                    }
                    
                    if !wishItem.isArchived {
                        Button {
                            showArchiveAlert = true
                        } label: {
                            HStack {
                                Image(systemName: "archivebox")
                                Text("Архивировать товар")
                            }
                            .foregroundColor(.orange)
                        }
                    }
                }
            }
            .navigationTitle("Редактировать товар")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Отмена") {
                        dismiss()
                    }
                    .disabled(isSaving)
                }
                
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Сохранить") {
                        updateWishItem()
                    }
                    .disabled(title.isEmpty || isSaving)
                    .fontWeight(.semibold)
                }
            }
            .alert("Удалить товар?", isPresented: $showDeleteAlert) {
                Button("Отмена", role: .cancel) { }
                Button("Удалить", role: .destructive) {
                    Task {
                        await deleteWishItem()
                    }
                }
            } message: {
                Text("Это действие нельзя отменить. Товар будет удален навсегда.")
            }
            .alert("Архивировать товар?", isPresented: $showArchiveAlert) {
                Button("Отмена", role: .cancel) { }
                Button("Архивировать", role: .destructive) {
                    Task {
                        await archiveWishItem()
                    }
                }
            } message: {
                Text("Товар будет скрыт, но сохранен в архиве.")
            }
        }
    }
    
    private func updateWishItem() {
        guard !title.isEmpty else {
            errorMessage = "Введите название товара"
            return
        }
        
        isSaving = true
        errorMessage = nil
        
        Task {
            do {
                var updatedItem = wishItem
                updatedItem.title = title
                updatedItem.description = description.isEmpty ? nil : description
                updatedItem.link = link.isEmpty ? nil : link
                updatedItem.priority = selectedPriority
                updatedItem.updatedAt = Date()
                
                try await wishlistVM.updateWishItem(updatedItem)
  
                dismiss()
                
            } catch {
                errorMessage = "Ошибка обновления: \(error.localizedDescription)"
                isSaving = false
            }
        }
    }
    
    private func deleteWishItem() async {
        do {
            try await wishlistVM.deleteWishItemPermanently(wishItem)
            dismiss()
        } catch {
            errorMessage = "Ошибка удаления: \(error.localizedDescription)"
        }
    }
    
    private func archiveWishItem() async {
        do {
            try await wishlistVM.archiveWishItem(wishItem)
            dismiss()
        } catch {
            errorMessage = "Ошибка архивирования: \(error.localizedDescription)"
        }
    }
}
