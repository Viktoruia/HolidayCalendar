import SwiftUI

struct AddWishItemView: View {
    let wishlist: Wishlist
    @EnvironmentObject var wishlistVM: WishlistViewModel
    @Environment(\.dismiss) var dismiss
    
    @State private var title = ""
    @State private var description = ""
    @State private var link = ""
    @State private var selectedPriority = WishItem.Priority.medium
    @State private var isSaving = false
    @State private var errorMessage: String?
    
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
                            Text(priority.rawValue).tag(priority)
                        }
                    }
                }
                
                Section(header: Text("Советы")) {
                    VStack(alignment: .leading, spacing: 8) {
                        HStack(spacing: 6) {
                            Image(systemName: "link.circle.fill")
                                .foregroundColor(.blue)
                            Text("Ссылка на товар")
                                .font(.caption)
                                .fontWeight(.medium)
                        }
                        
                        Text("Добавьте ссылку на конкретный товар, чтобы друзьям было легче выбрать подарок")
                            .font(.caption2)
                            .foregroundColor(.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    
                    VStack(alignment: .leading, spacing: 8) {
                        HStack(spacing: 6) {
                            Image(systemName: "exclamationmark.triangle.fill")
                                .foregroundColor(.orange)
                            Text("Описание")
                                .font(.caption)
                                .fontWeight(.medium)
                        }
                        
                        Text("Чем подробнее вы опишете желаемый подарок, тем больше шансов получить именно то, что хотели")
                            .font(.caption2)
                            .foregroundColor(.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    
                    VStack(alignment: .leading, spacing: 8) {
                        HStack(spacing: 6) {
                            Image(systemName: "flag.fill")
                                .foregroundColor(.purple)
                            Text("Приоритет")
                                .font(.caption)
                                .fontWeight(.medium)
                        }
                        
                        Text("Укажите приоритет, чтобы друзья понимали, насколько важен для вас этот подарок")
                            .font(.caption2)
                            .foregroundColor(.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                
                if let errorMessage = errorMessage {
                    Section {
                        Text(errorMessage)
                            .font(.caption)
                            .foregroundColor(.red)
                            .multilineTextAlignment(.center)
                    }
                }
            }
            .navigationTitle("Добавить желание")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Отмена") {
                        dismiss()
                    }
                }
                
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Сохранить") {
                        saveItem()
                    }
                    .disabled(title.isEmpty || isSaving)
                    .fontWeight(.semibold)
                }
            }
        }
    }
    
    private func saveItem() {
        guard !title.isEmpty else { return }
        
        isSaving = true
        errorMessage = nil
        
        Task {
            do {
                try await wishlistVM.addWishItem(
                    to: wishlist.id ?? "",
                    title: title,
                    description: description.isEmpty ? nil : description,
                    link: link.isEmpty ? nil : link,
                    priority: selectedPriority,
                    tags: nil
                )
                
                await MainActor.run {
                    dismiss()
                }
            } catch {
                errorMessage = "Ошибка добавления: \(error.localizedDescription)"
                isSaving = false
            }
        }
    }
}
