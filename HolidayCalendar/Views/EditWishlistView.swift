import SwiftUI

struct EditWishlistView: View {
    @EnvironmentObject var wishlistVM: WishlistViewModel
    @Environment(\.dismiss) var dismiss
    
    let wishlist: Wishlist
    @State private var title: String
    @State private var description: String
    @State private var selectedTheme: Wishlist.WishlistTheme
    @State private var selectedPrivacy: Wishlist.WishlistPrivacy
    @State private var isSaving = false
    @State private var errorMessage: String?
    @State private var showDeleteAlert = false
    @State private var showPermanentDeleteAlert = false
    
    init(wishlist: Wishlist) {
        self.wishlist = wishlist
        _title = State(initialValue: wishlist.title)
        _description = State(initialValue: wishlist.description ?? "")
        _selectedTheme = State(initialValue: wishlist.theme)
        _selectedPrivacy = State(initialValue: wishlist.privacy)
    }
    
    var body: some View {
        NavigationView {
            Form {
                Section(header: Text("Основная информация")) {
                    TextField("Название вишлиста", text: $title)
                        .textInputAutocapitalization(.sentences)
                    
                    TextField("Описание (необязательно)", text: $description, axis: .vertical)
                        .lineLimit(3...6)
                }
                
                Section(header: Text("Тематика")) {
                    Picker("Тема", selection: $selectedTheme) {
                        ForEach(Wishlist.WishlistTheme.allCases, id: \.self) { theme in
                            HStack {
                                Image(systemName: theme.icon)
                                    .foregroundColor(Color(theme.color))
                                Text(theme.rawValue)
                            }
                            .tag(theme)
                        }
                    }
                    .pickerStyle(MenuPickerStyle())
                }
                
                Section(header: Text("Приватность")) {
                    Picker("Кто может видеть", selection: $selectedPrivacy) {
                        ForEach(Wishlist.WishlistPrivacy.allCases, id: \.self) { privacy in
                            HStack {
                                Image(systemName: privacy.icon)
                                Text(privacy.rawValue)
                            }
                            .tag(privacy)
                        }
                    }

                    VStack(alignment: .leading, spacing: 8) {
                        Text("Что это значит:")
                            .font(.caption)
                            .foregroundColor(.secondary)
                        
                        privacyDescriptionView
                    }
                    .padding(.top, 4)
                }

                if selectedPrivacy == .friendsOnly {
                    Section(header: Text("Доступ для друзей")) {
                        VStack(alignment: .leading, spacing: 8) {
                            HStack {
                                Image(systemName: "person.2.fill")
                                    .foregroundColor(.green)
                                Text("Ваши друзья смогут:")
                                    .font(.subheadline)
                            }
                            
                            VStack(alignment: .leading, spacing: 4) {
                                Text("• Просматривать этот вишлист")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                                
                                Text("• Бронировать товары")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                                
                                Text("• Видеть, что уже забронировано")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                                
                                Text("• Получать уведомления о бронировании")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                            }
                        }
                        .padding(.vertical, 4)
                    }
                }
                
                Section(header: Text("Статистика")) {
                    HStack {
                        Text("Создан")
                        Spacer()
                        Text(wishlist.createdAt, style: .date)
                            .foregroundColor(.secondary)
                    }
                    
                    HStack {
                        Text("Обновлен")
                        Spacer()
                        Text(wishlist.updatedAt, style: .date)
                            .foregroundColor(.secondary)
                    }
                    
                    HStack {
                        Text("Статус")
                        Spacer()
                        Text(wishlist.status)
                            .foregroundColor(wishlist.isActive ? .green : .red)
                    }
                }

                Section(header: Text("Опасные действия")) {
                    Button(role: .destructive) {
                        showDeleteAlert = true
                    } label: {
                        HStack {
                            Image(systemName: "archivebox")
                            Text("Удалить вишлист")
                        }
                    }
                    .disabled(!wishlist.isActive)
                    
                    if !wishlist.isActive {
                        Button(role: .destructive) {
                            showPermanentDeleteAlert = true
                        } label: {
                            HStack {
                                Image(systemName: "trash")
                                Text("Удалить навсегда")
                            }
                        }
                    }
                }
            }
            .navigationTitle("Редактировать вишлист")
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
                        updateWishlist()
                    }
                    .disabled(title.isEmpty || isSaving)
                    .bold()
                }
            }
            .alert("Удалить вишлист?", isPresented: $showDeleteAlert) {
                Button("Отмена", role: .cancel) { }
                Button("Удалить", role: .destructive) {
                    Task {
                        await deleteWishlist()
                    }
                }
            } message: {
                Text("Вишлист будет перемещен в корзину. Вы сможете восстановить его позже.")
            }
            .alert("Удалить навсегда?", isPresented: $showPermanentDeleteAlert) {
                Button("Отмена", role: .cancel) { }
                Button("Удалить навсегда", role: .destructive) {
                    Task {
                        await deleteWishlistPermanently()
                    }
                }
            } message: {
                Text("Это действие нельзя отменить. Все товары в вишлисте также будут удалены.")
            }
            .onChange(of: selectedPrivacy) { newValue in
                print("Выбрана приватность: \(newValue.rawValue)")
            }
        }
    }
    
    private var privacyDescriptionView: some View {
        Group {
            switch selectedPrivacy {
            case .private:
                Text("Только вы можете видеть этот вишлист")
                    .font(.caption2)
                    .foregroundColor(.secondary)
            case .friendsOnly:
                Text("Видно всем вашим друзьям в приложении")
                    .font(.caption2)
                    .foregroundColor(.secondary)
            }
        }
    }
    
    private func updateWishlist() {
        guard !title.isEmpty else {
            errorMessage = "Введите название вишлиста"
            return
        }
        
        isSaving = true
        errorMessage = nil
        
        Task {
            do {
                var updatedWishlist = wishlist
                updatedWishlist.title = title
                updatedWishlist.description = description.isEmpty ? nil : description
                updatedWishlist.theme = selectedTheme
                updatedWishlist.privacy = selectedPrivacy
                updatedWishlist.updatedAt = Date()
                
                try await wishlistVM.updateWishlist(updatedWishlist)
                dismiss()
                
            } catch {
                errorMessage = "Ошибка обновления: \(error.localizedDescription)"
                isSaving = false
            }
        }
    }
    
    private func deleteWishlist() async {
        do {
            try await wishlistVM.softDeleteWishlist(wishlist)
            dismiss()
        } catch {
            errorMessage = "Ошибка удаления: \(error.localizedDescription)"
        }
    }
    
    private func deleteWishlistPermanently() async {
        do {
            try await wishlistVM.deleteWishlistPermanently(wishlist)
            dismiss()
        } catch {
            errorMessage = "Ошибка удаления: \(error.localizedDescription)"
        }
    }
}
