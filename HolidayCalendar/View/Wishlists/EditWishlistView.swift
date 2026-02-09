import SwiftUI

struct EditWishlistView: View {
    @Environment(\.dismiss) var dismiss
    @StateObject private var viewModel: EditWishlistViewModel
    
    @State private var title: String
    @State private var description: String
    @State private var selectedTheme: Wishlist.WishlistTheme
    @State private var selectedPrivacy: Wishlist.WishlistPrivacy
    @State private var errorMessage: String?
    @State private var showDeleteAlert = false
    @State private var showPermanentDeleteAlert = false
    @State private var isUpdating = false
    @State private var isDeleting = false
    
    private let wishlist: Wishlist
    
    init(wishlist: Wishlist) {
        self.wishlist = wishlist
        _title = State(initialValue: wishlist.title)
        _description = State(initialValue: wishlist.description ?? "")
        _selectedTheme = State(initialValue: wishlist.theme)
        _selectedPrivacy = State(initialValue: wishlist.privacy)
        _viewModel = StateObject(wrappedValue: DIContainer.shared.makeEditWishlistViewModel(wishlist: wishlist))
    }
    
    var body: some View {
        NavigationView {
            VStack {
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
                                        .foregroundColor(theme.color)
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
                                if isDeleting {
                                    ProgressView()
                                        .scaleEffect(0.8)
                                }
                                Image(systemName: "archivebox")
                                Text("Удалить вишлист")
                            }
                        }
                        .disabled(!wishlist.isActive || isDeleting)
                        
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
                    
                    if let errorMessage = errorMessage {
                        Section {
                            Text(errorMessage)
                                .font(.caption)
                                .foregroundColor(.red)
                        }
                    }
                }
                
                Button(action: updateWishlist) {
                    if isUpdating {
                        ProgressView()
                            .tint(.white)
                    } else {
                        Text("Сохранить изменения")
                            .fontWeight(.semibold)
                            .frame(maxWidth: .infinity)
                    }
                }
                .disabled(title.isEmpty || isUpdating || viewModel.isLoading)
                .padding()
                .background(title.isEmpty ? Color.gray.opacity(0.3) : Color.blue)
                .foregroundColor(.white)
                .cornerRadius(10)
                .padding(.horizontal)
                .padding(.bottom)
            }
            .navigationTitle("Редактировать вишлист")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Отмена") {
                        dismiss()
                    }
                    .disabled(viewModel.isLoading || isUpdating || isDeleting)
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
        
        isUpdating = true
        errorMessage = nil
        
        Task {
            do {
                try await viewModel.updateWishlist(
                    title: title,
                    description: description.isEmpty ? nil : description,
                    theme: selectedTheme,
                    privacy: selectedPrivacy
                )
                
                await MainActor.run {
                    dismiss()
                }
            } catch {
                await MainActor.run {
                    errorMessage = "Ошибка обновления: \(error.localizedDescription)"
                }
            }
            
            await MainActor.run {
                isUpdating = false
            }
        }
    }
    
    private func deleteWishlist() async {
        isDeleting = true
        errorMessage = nil
        
        do {
            try await viewModel.deleteWishlist()
            
            await MainActor.run {
                dismiss()
            }
        } catch {
            await MainActor.run {
                errorMessage = "Ошибка удаления: \(error.localizedDescription)"
            }
        }
        
        await MainActor.run {
            isDeleting = false
        }
    }
    
    private func deleteWishlistPermanently() async {
        isDeleting = true
        errorMessage = nil
        
        do {
            try await viewModel.deleteWishlistPermanently()
            
            await MainActor.run {
                dismiss()
            }
        } catch {
            await MainActor.run {
                errorMessage = "Ошибка удаления: \(error.localizedDescription)"
            }
        }
        
        await MainActor.run {
            isDeleting = false
        }
    }
}
