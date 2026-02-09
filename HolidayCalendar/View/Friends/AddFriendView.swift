import SwiftUI

struct AddFriendView: View {
    @Environment(\.dismiss) private var dismiss
    @StateObject private var viewModel: FriendViewModel
    
    @State private var name = ""
    @State private var email = ""
    @State private var birthDate = Date()
    @State private var selectedCategory = Friend.FriendCategory.friends
    @State private var notes = ""
    @State private var showEmailField = false
    @State private var validationError: String?
    
    let onFriendAdded: (() -> Void)?
    
    init(onFriendAdded: (() -> Void)? = nil) {
        _viewModel = StateObject(wrappedValue: DIContainer.shared.makeFriendViewModel())
        self.onFriendAdded = onFriendAdded
    }
    
    var body: some View {
        NavigationView {
            Form {
                Section(header: Text("Основная информация")) {
                    TextField("Имя друга", text: $name)
                        .textInputAutocapitalization(.words)
                    
                    if showEmailField {
                        TextField("Email (необязательно)", text: $email)
                            .keyboardType(.emailAddress)
                            .autocapitalization(.none)
                            .autocorrectionDisabled()
                    }
                    
                    DatePicker(
                        "Дата рождения",
                        selection: $birthDate,
                        displayedComponents: .date
                    )
                    .datePickerStyle(.compact)
                    
                    Picker("Категория", selection: $selectedCategory) {
                        ForEach(Friend.FriendCategory.allCases, id: \.self) { category in
                            HStack {
                                Image(systemName: category.icon)
                                Text(category.rawValue)
                            }
                            .tag(category)
                        }
                    }
                    
                    Button(showEmailField ? "Скрыть email" : "Добавить email") {
                        withAnimation {
                            showEmailField.toggle()
                        }
                    }
                    .font(.caption)
                    .foregroundColor(.blue)
                }
                
                Section(header: Text("Заметки")) {
                    TextField("Заметки (необязательно)", text: $notes, axis: .vertical)
                        .lineLimit(3...6)
                }
                
                if let error = validationError {
                    Section {
                        Text(error)
                            .font(.caption)
                            .foregroundColor(.red)
                    }
                }
                
                if let error = viewModel.error {
                    Section {
                        Text(error.localizedDescription)
                            .font(.caption)
                            .foregroundColor(.red)
                    }
                }
                
                Section {
                    Button(action: {
                        Task {
                            await saveFriend()
                        }
                    }) {
                        if viewModel.isLoading {
                            ProgressView()
                                .frame(maxWidth: .infinity)
                        } else {
                            Text("Добавить друга")
                                .frame(maxWidth: .infinity)
                        }
                    }
                    .disabled(name.isEmpty || viewModel.isLoading)
                    .foregroundColor(.white)
                    .listRowBackground(
                        name.isEmpty || viewModel.isLoading ?
                        Color.blue.opacity(0.5) : Color.blue
                    )
                }
            }
            .navigationTitle("Новый друг")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Отмена") {
                        dismiss()
                    }
                }
            }
        }
    }
    
    private func saveFriend() async {
        guard !name.isEmpty else {
            validationError = "Введите имя друга"
            return
        }
        
        if !email.isEmpty {
            let emailRegex = "[A-Z0-9a-z._%+-]+@[A-Za-z0-9.-]+\\.[A-Za-z]{2,64}"
            let emailPredicate = NSPredicate(format: "SELF MATCHES %@", emailRegex)
            if !emailPredicate.evaluate(with: email) {
                validationError = "Введите корректный email адрес"
                return
            }
        }
        
        validationError = nil
        
        do {
            try await viewModel.addFriend(
                name: name,
                birthDate: birthDate,
                category: selectedCategory,
                email: email.isEmpty ? nil : email
            )
            
            onFriendAdded?()
            
            dismiss()
        } catch {
            validationError = error.localizedDescription
        }
    }
}
