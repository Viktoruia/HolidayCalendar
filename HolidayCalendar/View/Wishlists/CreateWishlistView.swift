import SwiftUI

struct CreateWishlistView: View {
    @Environment(\.dismiss) var dismiss
    @StateObject private var viewModel: WishlistViewModel
    @State private var title = ""
    @State private var description = ""
    @State private var selectedTheme = Wishlist.WishlistTheme.birthday
    @State private var selectedPrivacy = Wishlist.WishlistPrivacy.friendsOnly
    @State private var isSaving = false
    @State private var errorMessage: String?
    
    let onWishlistCreated: (() -> Void)?
    
    init(onWishlistCreated: (() -> Void)? = nil) {
        _viewModel = StateObject(wrappedValue: DIContainer.shared.makeWishlistViewModel())
        self.onWishlistCreated = onWishlistCreated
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
                                    Spacer()
                                    Text(privacy.description)
                                        .font(.caption)
                                        .foregroundColor(.secondary)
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
                                    Text("• Просматривать ваш вишлист")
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
                    
                    if let errorMessage = errorMessage {
                        Section {
                            Text(errorMessage)
                                .font(.caption)
                                .foregroundColor(.red)
                        }
                    }
                }
                
                Button(action: createWishlist) {
                    if isSaving {
                        ProgressView()
                            .progressViewStyle(CircularProgressViewStyle())
                    } else {
                        Text("Создать вишлист")
                            .fontWeight(.semibold)
                            .frame(maxWidth: .infinity)
                    }
                }
                .disabled(title.isEmpty || isSaving)
                .padding()
                .background(title.isEmpty ? Color.gray.opacity(0.3) : Color.blue)
                .foregroundColor(.white)
                .cornerRadius(10)
                .padding(.horizontal)
                .padding(.bottom)
            }
            .navigationTitle("Новый вишлист")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Отмена") {
                        dismiss()
                    }
                    .disabled(isSaving)
                }
            }
        }
    }
    
    private var privacyDescriptionView: some View {
        Group {
            switch selectedPrivacy {
            case .private:
                VStack(alignment: .leading, spacing: 4) {
                    Text("Только вы будете видеть этот вишлист")
                        .font(.caption2)
                        .foregroundColor(.secondary)
                    Text("Друзья не смогут найти или просмотреть его")
                        .font(.caption2)
                        .foregroundColor(.secondary)
                }
            case .friendsOnly:
                VStack(alignment: .leading, spacing: 4) {
                    Text("Все ваши друзья в приложении смогут видеть вишлист")
                        .font(.caption2)
                        .foregroundColor(.secondary)
                    Text("Идеально для совместного использования с близкими")
                        .font(.caption2)
                        .foregroundColor(.secondary)
                }
            }
        }
    }
    
    private func createWishlist() {
        guard !title.isEmpty else {
            errorMessage = "Введите название вишлиста"
            return
        }
        
        isSaving = true
        errorMessage = nil
        
        Task {
            do {
                _ = try await viewModel.createWishlist(
                    title: title,
                    theme: selectedTheme,
                    privacy: selectedPrivacy,
                    description: description.isEmpty ? nil : description
                )
                
                onWishlistCreated?()
                
                try? await Task.sleep(nanoseconds: 500_000_000)
                
                await MainActor.run {
                    dismiss()
                }
                
            } catch {
                await MainActor.run {
                    errorMessage = "Ошибка создания: \(error.localizedDescription)"
                    isSaving = false
                }
            }
        }
    }
}
