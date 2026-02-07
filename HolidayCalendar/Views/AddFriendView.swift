import SwiftUI

struct AddFriendView: View {
    @EnvironmentObject var friendVM: FriendViewModel
    @Environment(\.dismiss) var dismiss
    
    @State private var name = ""
    @State private var email = ""
    @State private var birthDate = Date()
    @State private var selectedCategory = Friend.FriendCategory.friends
    @State private var notes = ""
    @State private var isFavorite = false
    @State private var isSaving = false
    @State private var showEmailField = false
    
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
                    
                    Toggle("Избранный", isOn: $isFavorite)
                    
                    Button(showEmailField ? "Скрыть email" : "Добавить email") {
                        withAnimation {
                            showEmailField.toggle()
                        }
                    }
                    .font(.caption)
                    .foregroundColor(.blue)
                }
                
                Section(header: Text("Дополнительно")) {
                    TextField("Заметки (необязательно)", text: $notes, axis: .vertical)
                        .lineLimit(3...6)
                }
                
                Section {
                    Button(action: saveFriend) {
                        if isSaving {
                            ProgressView()
                                .frame(maxWidth: .infinity)
                        } else {
                            Text("Добавить друга")
                                .frame(maxWidth: .infinity)
                        }
                    }
                    .disabled(name.isEmpty || isSaving)
                    .foregroundColor(.white)
                    .listRowBackground(
                        name.isEmpty || isSaving ?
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
    
    private func saveFriend() {
        guard !name.isEmpty else { return }
        
        isSaving = true
        
        Task {
            do {
                try await friendVM.addFriend(
                    name: name,
                    birthDate: birthDate,
                    category: selectedCategory,
                    email: email.isEmpty ? nil : email
                )
                
                DispatchQueue.main.async {
                    dismiss()
                }
            } catch {
                isSaving = false
            }
        }
    }
}
