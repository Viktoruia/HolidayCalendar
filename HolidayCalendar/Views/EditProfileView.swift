import SwiftUI
import PhotosUI
import FirebaseAuth

struct EditProfileView: View {
    @Environment(\.dismiss) private var dismiss
    @ObservedObject private var firebaseManager = FirebaseManager.shared
    
    @State private var name: String
    @State private var birthDate: Date
    @State private var selectedPhoto: PhotosPickerItem?
    @State private var profileImage: UIImage?
    @State private var isPhotoSelected = false
    @State private var isSaving = false
    @State private var errorMessage: String?
    
    private let currentUser: AppUser
    
    init(currentUser: AppUser) {
        self.currentUser = currentUser
        _name = State(initialValue: currentUser.name)
        _birthDate = State(initialValue: currentUser.birthDate ?? Date())
        _profileImage = State(initialValue: nil)
    }
    
    var body: some View {
        NavigationView {
            Form {
                Section {
                    VStack(alignment: .center, spacing: 20) {
                        profileImageSection
                        photoButtonsSection
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 16)
                }
                .listRowBackground(Color.clear)
                
                Section(header: Text("Основная информация")) {
                    TextField("Имя", text: $name)
                        .textContentType(.name)
                        .autocapitalization(.words)
                    
                    DatePicker(
                        "Дата рождения",
                        selection: $birthDate,
                        displayedComponents: .date
                    )
                }
                
                Section {
                    saveButtonSection
                    
                    if let errorMessage = errorMessage {
                        Text(errorMessage)
                            .foregroundColor(.red)
                            .font(.caption)
                            .multilineTextAlignment(.center)
                            .padding(.top, 4)
                    }
                }
                .listRowBackground(Color.clear)
            }
            .navigationTitle("Редактировать профиль")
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
    
    private var profileImageSection: some View {
        ZStack {
            if let profileImage = profileImage {
                Image(uiImage: profileImage)
                    .resizable()
                    .scaledToFill()
                    .frame(width: 150, height: 150)
                    .clipShape(Circle())
                    .overlay(Circle().stroke(Color.blue.opacity(0.3), lineWidth: 3))
            } else if let imageUrl = currentUser.profileImageUrl, !imageUrl.isEmpty,
                      let url = URL(string: imageUrl) {
                AsyncImage(url: url) { phase in
                    switch phase {
                    case .empty:
                        ProgressView()
                            .frame(width: 150, height: 150)
                    case .success(let image):
                        image
                            .resizable()
                            .scaledToFill()
                            .frame(width: 150, height: 150)
                            .clipShape(Circle())
                            .overlay(Circle().stroke(Color.blue.opacity(0.3), lineWidth: 3))
                    case .failure:
                        fallbackAvatar
                    @unknown default:
                        fallbackAvatar
                    }
                }
            } else {
                fallbackAvatar
            }
        }
        .frame(width: 150, height: 150)
    }
    
    private var fallbackAvatar: some View {
        Circle()
            .fill(Color.blue.opacity(0.2))
            .frame(width: 150, height: 150)
            .overlay(
                VStack(spacing: 8) {
                    Text(currentUser.initials)
                        .font(.system(size: 48, weight: .bold))
                        .foregroundColor(.blue)
                    
                    Text("Нет фото")
                        .font(.caption)
                        .foregroundColor(.blue.opacity(0.7))
                }
            )
            .overlay(Circle().stroke(Color.blue.opacity(0.3), lineWidth: 2))
    }
    
    private var photoButtonsSection: some View {
        VStack(spacing: 12) {
            PhotosPicker(
                selection: $selectedPhoto,
                matching: .images,
                photoLibrary: .shared()
            ) {
                HStack {
                    Image(systemName: "photo")
                    Text(isPhotoSelected ? "Изменить фото" : "Выбрать фото")
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 12)
                .background(Color.blue)
                .foregroundColor(.white)
                .cornerRadius(10)
            }
            .onChange(of: selectedPhoto) { newItem in
                handlePhotoSelection(newItem)
            }
            
            if isPhotoSelected || (currentUser.profileImageUrl != nil && !currentUser.profileImageUrl!.isEmpty) {
                Button(role: .destructive) {
                    Task {
                        await deleteProfileImage()
                    }
                } label: {
                    HStack {
                        Image(systemName: "trash")
                        Text("Удалить фото")
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
                }
            }
        }
    }
    
    private var saveButtonSection: some View {
        Button(action: saveProfileAction) {
            if isSaving {
                HStack {
                    Spacer()
                    ProgressView()
                        .tint(.white)
                    Spacer()
                }
            } else {
                Text("Сохранить изменения")
                    .frame(maxWidth: .infinity)
            }
        }
        .disabled(isSaving || name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
        .buttonStyle(.borderedProminent)
        .listRowInsets(EdgeInsets())
        .padding(.horizontal, 16)
        .padding(.vertical, 8)
    }
    
    private func saveProfileAction() {
        Task {
            await saveProfile()
        }
    }
    
    private func saveProfile() async {
        isSaving = true
        errorMessage = nil
        
        do {
            guard let currentUserId = firebaseManager.currentUser?.uid else {
                throw NSError(domain: "EditProfileView", code: -1,
                              userInfo: [NSLocalizedDescriptionKey: "Пользователь не авторизован"])
            }
            
            if currentUser.uid != currentUserId {
                throw NSError(domain: "EditProfileView", code: -2,
                              userInfo: [NSLocalizedDescriptionKey: "Вы можете редактировать только свой профиль"])
            }
            
            let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
            if trimmedName.isEmpty {
                throw NSError(domain: "EditProfileView", code: -3,
                              userInfo: [NSLocalizedDescriptionKey: "Имя не может быть пустым"])
            }
            
            let calendar = Calendar.current
            let today = Date()
            if let hundredYearsAgo = calendar.date(byAdding: .year, value: -100, to: today),
               birthDate > today || birthDate < hundredYearsAgo {
                throw NSError(domain: "EditProfileView", code: -4,
                              userInfo: [NSLocalizedDescriptionKey: "Пожалуйста, введите корректную дату рождения"])
            }
            
            var updatedProfile = AppUser(
                uid: currentUser.uid,
                email: currentUser.email,
                name: trimmedName,
                profileImageUrl: currentUser.profileImageUrl,
                birthDate: birthDate
            )
            
            updatedProfile.id = currentUser.id
            updatedProfile.friends = currentUser.friends
            updatedProfile.createdAt = currentUser.createdAt
            updatedProfile.isProfileSetup = true
            updatedProfile.updatedAt = Date()
            
            if let profileImage = profileImage {
                try await firebaseManager.updateUserProfileWithImage(updatedProfile, image: profileImage)
            } else if isPhotoSelected && profileImage == nil {
                try await firebaseManager.deleteProfileImage()
                
                updatedProfile.profileImageUrl = nil
                try await firebaseManager.updateUserProfile(updatedProfile)
            } else {
                try await firebaseManager.updateUserProfile(updatedProfile)
            }
            
            try? await Task.sleep(nanoseconds: 500_000_000)
            
            await firebaseManager.refreshUserProfile()
            
            await MainActor.run {
                dismiss()
            }
            
        } catch {
            errorMessage = "Ошибка сохранения: \(error.localizedDescription)"
        }
        
        isSaving = false
    }
    
    private func handlePhotoSelection(_ newItem: PhotosPickerItem?) {
        Task {
            guard let newItem = newItem else { return }
            
            do {
                if let data = try await newItem.loadTransferable(type: Data.self),
                   let image = UIImage(data: data) {
                    await MainActor.run {
                        profileImage = image
                        isPhotoSelected = true
                    }
                }
            } catch {
                errorMessage = "Ошибка загрузки фото: \(error.localizedDescription)"
            }
        }
    }
    
    private func deleteProfileImage() async {
        do {
            try await firebaseManager.deleteProfileImage()
            
            await MainActor.run {
                profileImage = nil
                isPhotoSelected = false
                selectedPhoto = nil
            }
            
        } catch {
            errorMessage = "Ошибка удаления фото: \(error.localizedDescription)"
        }
    }
}

struct EditProfileView_Previews: PreviewProvider {
    static var previews: some View {
        EditProfileView(currentUser: AppUser(
            uid: "test123",
            email: "test@example.com",
            name: "Иван Иванов",
            profileImageUrl: nil,
            birthDate: Date()
        ))
    }
}
