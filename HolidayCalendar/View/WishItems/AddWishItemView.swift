import SwiftUI

struct AddWishItemView: View {
    @StateObject private var viewModel: AddWishItemViewModel
    @Environment(\.dismiss) private var dismiss
    
    @State private var title = ""
    @State private var description = ""
    @State private var link = ""
    @State private var selectedPriority = WishItem.Priority.medium
    @State private var validationError: String?
    
    private let wishlistId: String
    
    init(wishlistId: String) {
        self.wishlistId = wishlistId
        _viewModel = StateObject(wrappedValue: DIContainer.shared.makeAddWishItemViewModel(wishlistId: wishlistId))
    }
    
    var body: some View {
        NavigationView {
            Form {
                Section(header: Text("Информация о товаре")) {
                    TextField("Название", text: $title)
                        .textInputAutocapitalization(.sentences)
                    
                    TextField("Описание (необязательно)", text: $description, axis: .vertical)
                        .lineLimit(3...6)
                    
                    TextField("Ссылка (необязательно)", text: $link)
                        .keyboardType(.URL)
                        .autocapitalization(.none)
                        .autocorrectionDisabled()
                }
                
                Section(header: Text("Приоритет")) {
                    Picker("Приоритет", selection: $selectedPriority) {
                        ForEach(WishItem.Priority.allCases, id: \.self) { priority in
                            Text(priority.rawValue).tag(priority)
                        }
                    }
                }
                
                if let error = validationError {
                    Section {
                        Text(error)
                            .font(.caption)
                            .foregroundColor(.red)
                    }
                }
                
                if let error = viewModel.errorMessage {
                    Section {
                        Text(error)
                            .font(.caption)
                            .foregroundColor(.red)
                    }
                }
            }
            .navigationTitle("Добавить товар")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Отмена") {
                        dismiss()
                    }
                }
                
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Сохранить") {
                        Task {
                            await saveItem()
                        }
                    }
                    .disabled(title.isEmpty || viewModel.isLoading)
                    .fontWeight(.semibold)
                }
            }
        }
    }
    
    private func saveItem() async {
        validationError = nil
        
        guard !title.isEmpty else {
            validationError = "Введите название товара"
            return
        }
        
        if !link.isEmpty {
            if !link.hasPrefix("http://") && !link.hasPrefix("https://") {
                validationError = "Ссылка должна начинаться с http:// или https://"
                return
            }
            
            guard let url = URL(string: link), UIApplication.shared.canOpenURL(url) else {
                validationError = "Введите корректную ссылку"
                return
            }
        }
        
        await viewModel.addItem(
            title: title,
            description: description.isEmpty ? nil : description,
            link: link.isEmpty ? nil : link,
            priority: selectedPriority
        )
        
        if viewModel.errorMessage == nil {
            dismiss()
        }
    }
}
