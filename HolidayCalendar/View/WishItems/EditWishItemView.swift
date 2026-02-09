import SwiftUI

struct EditWishItemView: View {
    @StateObject private var viewModel: EditWishItemViewModel
    @Environment(\.dismiss) private var dismiss
    
    @State private var title: String
    @State private var description: String
    @State private var link: String
    @State private var selectedPriority: WishItem.Priority
    @State private var showingDeleteAlert = false
    @State private var validationError: String?
    @State private var showingArchiveAlert = false
    
    private let wishItem: WishItem
    
    init(wishItem: WishItem) {
        self.wishItem = wishItem
        _title = State(initialValue: wishItem.title)
        _description = State(initialValue: wishItem.description ?? "")
        _link = State(initialValue: wishItem.link ?? "")
        _selectedPriority = State(initialValue: wishItem.priority)
        _viewModel = StateObject(wrappedValue: DIContainer.shared.makeEditWishItemViewModel(wishItem: wishItem))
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
                
                Section(header: Text("Статус")) {
                    HStack {
                        Text("Статус")
                        Spacer()
                        Text(wishItem.status.description)
                            .font(.caption)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(Color(wishItem.status.colorName).opacity(0.2))
                            .foregroundColor(Color(wishItem.status.colorName))
                            .cornerRadius(4)
                    }
                    
                    if wishItem.isReserved, let reservedAt = wishItem.reservedAt {
                        HStack {
                            Text("Забронирован")
                            Spacer()
                            Text(reservedAt, style: .date)
                                .foregroundColor(.secondary)
                        }
                    }
                }
                
                Section(header: Text("Действия")) {
                    Button(role: .destructive) {
                        showingDeleteAlert = true
                    } label: {
                        HStack {
                            Image(systemName: "trash")
                            Text("Удалить товар")
                        }
                    }
                    
                    if !wishItem.isArchived {
                        Button {
                            showingArchiveAlert = true
                        } label: {
                            HStack {
                                Image(systemName: "archivebox")
                                Text("Архивировать товар")
                            }
                            .foregroundColor(.orange)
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
            .navigationTitle("Редактировать товар")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Отмена") {
                        dismiss()
                    }
                    .disabled(viewModel.isLoading)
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
            .alert("Удалить товар?", isPresented: $showingDeleteAlert) {
                Button("Отмена", role: .cancel) { }
                Button("Удалить", role: .destructive) {
                    Task {
                        await viewModel.deleteItem()
                        dismiss()
                    }
                }
            } message: {
                Text("Это действие нельзя отменить.")
            }
            .alert("Архивировать товар?", isPresented: $showingArchiveAlert) {
                Button("Отмена", role: .cancel) { }
                Button("Архивировать") {
                    Task {
                        await viewModel.archiveItem()
                        dismiss()
                    }
                }
            } message: {
                Text("Товар будет перемещен в архив.")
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
        
        await viewModel.updateItem(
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
