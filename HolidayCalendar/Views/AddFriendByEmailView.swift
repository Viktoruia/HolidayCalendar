import SwiftUI

struct AddFriendByEmailView: View {
    @EnvironmentObject var friendVM: FriendViewModel
    @Environment(\.dismiss) var dismiss
    
    @State private var email = ""
    @State private var name = ""
    @State private var birthDate = Date()
    @State private var selectedCategory = Friend.FriendCategory.friends
    @State private var isSearching = false
    @State private var isSaving = false
    @State private var searchError: String?
    @State private var showSuccessMessage = false
    @State private var successMessage = ""
    @State private var showingCustomDatePicker = false
    @State private var customDate = Date()
    @State private var usingProfileBirthDate = false
    @State private var showProfileBirthDateInfo = false
    
    var body: some View {
        NavigationView {
            Form {
                Section(header: Text("Поиск по email")) {
                    TextField("Введите email друга", text: $email)
                        .keyboardType(.emailAddress)
                        .autocapitalization(.none)
                        .autocorrectionDisabled()
                        .disabled(isSearching || isSaving)
                        .onChange(of: email) { newValue in
                            if newValue != friendVM.foundUser?.email {
                                friendVM.foundUser = nil
                                showProfileBirthDateInfo = false
                            }
                        }
                    
                    if !email.isEmpty {
                        Button(action: searchUser) {
                            if isSearching {
                                HStack {
                                    ProgressView()
                                        .scaleEffect(0.8)
                                    Text("Поиск...")
                                }
                                .frame(maxWidth: .infinity)
                            } else {
                                Text("Найти пользователя")
                                    .frame(maxWidth: .infinity)
                            }
                        }
                        .disabled(isSearching || isSaving)
                        .buttonStyle(.borderedProminent)
                        .listRowInsets(EdgeInsets())
                    }
                }
                
                if let foundUser = friendVM.foundUser {
                    Section(header: Text("Пользователь найден")) {
                        VStack(alignment: .leading, spacing: 12) {
                            HStack {
                                Circle()
                                    .fill(Color.green.opacity(0.2))
                                    .frame(width: 50, height: 50)
                                    .overlay(
                                        Text(foundUser.initials)
                                            .font(.headline)
                                            .foregroundColor(.green)
                                    )
                                
                                VStack(alignment: .leading, spacing: 4) {
                                    Text(foundUser.name)
                                        .font(.headline)
                                    
                                    Text(foundUser.email)
                                        .font(.caption)
                                        .foregroundColor(.secondary)
                                }
                            }
                            
                            if foundUser.hasBirthDate {
                                VStack(alignment: .leading, spacing: 4) {
                                    HStack {
                                        Text("Дата рождения:")
                                            .font(.caption)
                                            .foregroundColor(.secondary)
                                        
                                        Spacer()
                                        
                                        Text("Из профиля")
                                            .font(.caption2)
                                            .foregroundColor(.green)
                                            .padding(.horizontal, 6)
                                            .padding(.vertical, 2)
                                            .background(Color.green.opacity(0.1))
                                            .cornerRadius(4)
                                    }
                                    
                                    Text(foundUser.formattedBirthDate)
                                        .font(.body)
                                        .foregroundColor(.green)
                                        .fontWeight(.medium)
                                    
                                    Text("Дата автоматически взята из профиля пользователя")
                                        .font(.caption2)
                                        .foregroundColor(.secondary)
                                        .padding(.top, 2)
                                }
                                .onAppear {
                                    usingProfileBirthDate = true
                                    showProfileBirthDateInfo = true
                                }
                            } else {
                                Text("В профиле нет даты рождения")
                                    .font(.caption)
                                    .foregroundColor(.orange)
                            }
                            
                            Text("Это пользователь приложения")
                                .font(.caption)
                                .foregroundColor(.green)
                                .padding(.top, 4)
                        }
                        .padding(.vertical, 8)
                    }
                }
                
                Section(header: Text("Информация о друге")) {
                    TextField("Имя друга", text: $name)
                        .disabled(isSaving)
                        .onChange(of: name) { _ in
                            if friendVM.foundUser?.name != name {
                                showProfileBirthDateInfo = false
                            }
                        }
                    
                    if showProfileBirthDateInfo && friendVM.foundUser?.hasBirthDate == true {
                        HStack {
                            VStack(alignment: .leading, spacing: 4) {
                                HStack {
                                    Text("Дата рождения")
                                        .font(.caption)
                                        .foregroundColor(.secondary)
                                    
                                    Text("(из профиля)")
                                        .font(.caption2)
                                        .foregroundColor(.green)
                                }
                                
                                Text(friendVM.foundUser!.formattedBirthDate)
                                    .font(.body)
                                    .foregroundColor(.primary)
                            }
                            
                            Spacer()
                            
                            Button("Изменить") {
                                customDate = birthDate
                                showingCustomDatePicker = true
                            }
                            .font(.caption)
                            .foregroundColor(.blue)
                        }
                    } else {
                        DatePicker(
                            "Дата рождения",
                            selection: $birthDate,
                            in: ...Date(),
                            displayedComponents: .date
                        )
                        .disabled(isSaving)
                        .onAppear {
                            if let foundUser = friendVM.foundUser,
                               let userBirthDate = foundUser.birthDate {
                                birthDate = userBirthDate
                            }
                        }
                    }
                    
                    Picker("Категория", selection: $selectedCategory) {
                        ForEach(Friend.FriendCategory.allCases, id: \.self) { category in
                            Text(category.rawValue).tag(category)
                        }
                    }
                    .disabled(isSaving)
                }
                
                if showSuccessMessage {
                    Section {
                        HStack {
                            Image(systemName: "checkmark.circle.fill")
                                .foregroundColor(.green)
                            Text(successMessage)
                                .foregroundColor(.green)
                        }
                    }
                }
                
                if let error = searchError {
                    Section {
                        HStack {
                            Image(systemName: "exclamationmark.triangle.fill")
                                .foregroundColor(.red)
                            Text(error)
                                .foregroundColor(.red)
                                .font(.caption)
                        }
                    }
                }
                
                Section {
                    Button(action: addFriend) {
                        if isSaving {
                            HStack {
                                ProgressView()
                                    .scaleEffect(0.8)
                                Text("Добавление...")
                            }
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
            .navigationTitle("Добавить друга")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Отмена") {
                        dismiss()
                    }
                    .disabled(isSaving)
                }
            }
            .onAppear {
                if let foundUser = friendVM.foundUser {
                    name = foundUser.name
                    if let userBirthDate = foundUser.birthDate {
                        birthDate = userBirthDate
                        showProfileBirthDateInfo = true
                    }
                }
            }
            .sheet(isPresented: $showingCustomDatePicker) {
                NavigationView {
                    Form {
                        DatePicker(
                            "Выберите дату рождения",
                            selection: $customDate,
                            in: ...Date(),
                            displayedComponents: .date
                        )
                        .datePickerStyle(.graphical)
                    }
                    .navigationTitle("Изменить дату рождения")
                    .navigationBarTitleDisplayMode(.inline)
                    .toolbar {
                        ToolbarItem(placement: .cancellationAction) {
                            Button("Отмена") {
                                showingCustomDatePicker = false
                            }
                        }
                        ToolbarItem(placement: .confirmationAction) {
                            Button("Сохранить") {
                                birthDate = customDate
                                showProfileBirthDateInfo = false
                                showingCustomDatePicker = false
                            }
                        }
                    }
                }
            }
        }
    }
    
    private func searchUser() {
        Task {
            await performSearch()
        }
    }
    
    private func performSearch() async {
        guard !email.isEmpty else {
            searchError = "Введите email для поиска"
            return
        }
        
        guard email.contains("@") && email.contains(".") else {
            searchError = "Введите корректный email"
            return
        }
        
        searchError = nil
        isSearching = true
        
        do {
            _ = try await friendVM.searchUserByEmail(email)
            
            if let foundUser = friendVM.foundUser {
                await MainActor.run {
                    name = foundUser.name
                    if let userBirthDate = foundUser.birthDate {
                        birthDate = userBirthDate
                        showProfileBirthDateInfo = true
                    } else {
                        showProfileBirthDateInfo = false
                    }
                }
            }
        } catch {
            await MainActor.run {
                searchError = "Пользователь не найден"
                showProfileBirthDateInfo = false
            }
        }
        
        isSearching = false
    }
    
    private func addFriend() {
        Task {
            await performAddFriend()
        }
    }
    
    private func performAddFriend() async {
        guard !name.isEmpty else {
            searchError = "Введите имя друга"
            return
        }
        
        isSaving = true
        searchError = nil
        showSuccessMessage = false
        
        do {
            let finalBirthDate: Date
            
            if let foundUser = friendVM.foundUser,
               let userBirthDate = foundUser.birthDate,
               showProfileBirthDateInfo {
                finalBirthDate = userBirthDate
            } else {
                finalBirthDate = birthDate
            }
            
            try await friendVM.addFriendByEmail(
                email: email,
                name: name,
                birthDate: finalBirthDate,
                category: selectedCategory
            )
            
            await MainActor.run {
                successMessage = "Друг \(name) успешно добавлен!"
                showSuccessMessage = true
            }
            
            try? await Task.sleep(nanoseconds: 1_500_000_000)
            
            await MainActor.run {
                dismiss()
            }
            
        } catch {
            await MainActor.run {
                searchError = "Ошибка добавления: \(error.localizedDescription)"
            }
        }
        
        isSaving = false
    }
}
