import SwiftUI
import PhotosUI
import FirebaseAuth

struct EditProfileView: View {
    @Environment(\.dismiss) private var dismiss
    @ObservedObject var viewModel: ProfileViewModel
    @StateObject private var imagePicker = ImagePicker()
    
    @State private var name: String
    @State private var birthDate: Date
    @State private var isSaving = false
    @State private var errorMessage: String?
    
    private let userProfile: AppUser
    
    init(userProfile: AppUser, viewModel: ProfileViewModel) {
        self.userProfile = userProfile
        self.viewModel = viewModel
        _name = State(initialValue: userProfile.name)
        _birthDate = State(initialValue: userProfile.birthDate ?? Date())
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
                        in: ...Date(),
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
            .onChange(of: imagePicker.image) { newImage in
                if let newImage = newImage {
                    Task {
                        await uploadProfileImage(newImage)
                    }
                }
            }
            .onChange(of: imagePicker.errorMessage) { newErrorMessage in
                if let newErrorMessage = newErrorMessage {
                    errorMessage = newErrorMessage
                }
            }
        }
    }
    
    private var profileImageSection: some View {
        Group {
            if let image = imagePicker.image {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFill()
                    .frame(width: 150, height: 150)
                    .clipShape(Circle())
                    .overlay(Circle().stroke(Color.blue.opacity(0.3), lineWidth: 3))
            } else if let imageUrl = userProfile.profileImageUrl, !imageUrl.isEmpty,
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
                    Text(viewModel.userInitials)
                        .font(.system(size: 48, weight: .bold))
                        .foregroundColor(.blue)
                }
            )
            .overlay(Circle().stroke(Color.blue.opacity(0.3), lineWidth: 2))
    }
    
    private var photoButtonsSection: some View {
        VStack(spacing: 12) {
            PhotosPicker(
                selection: $imagePicker.imageSelection,
                matching: .images,
                photoLibrary: .shared()
            ) {
                HStack {
                    Image(systemName: "photo")
                    Text(imagePicker.image != nil ? "Изменить фото" : "Выбрать фото")
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 12)
                .background(Color.blue)
                .foregroundColor(.white)
                .cornerRadius(10)
            }
            
            if imagePicker.image != nil || (userProfile.profileImageUrl != nil && !userProfile.profileImageUrl!.isEmpty) {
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
            let trimmedName = name.trimmingCharacters(in: .whitespacesAndNewlines)
            if trimmedName.isEmpty {
                throw AppError.emptyField("Имя")
            }
            
            let calendar = Calendar.current
            let today = Date()
            if let hundredYearsAgo = calendar.date(byAdding: .year, value: -100, to: today),
               birthDate > today || birthDate < hundredYearsAgo {
                throw AppError.validationError("Пожалуйста, введите корректную дату рождения")
            }
            
            try await viewModel.updateProfile(name: trimmedName, birthDate: birthDate)
            
            try? await Task.sleep(nanoseconds: 500_000_000)
            
            await MainActor.run {
                dismiss()
            }
            
        } catch {
            errorMessage = "Ошибка сохранения: \(error.localizedDescription)"
        }
        
        isSaving = false
    }
    
    private func uploadProfileImage(_ image: UIImage) async {
        do {
            try await viewModel.uploadProfileImage(image)
            imagePicker.image = nil
        } catch {
            errorMessage = "Ошибка загрузки фото: \(error.localizedDescription)"
        }
    }
    
    private func deleteProfileImage() async {
        do {
            try await viewModel.deleteProfileImage()
            imagePicker.image = nil
        } catch {
            errorMessage = "Ошибка удаления фото: \(error.localizedDescription)"
        }
    }
}

class ImagePicker: ObservableObject {
    @Published var image: UIImage?
    @Published var imageSelection: PhotosPickerItem? = nil {
        didSet {
            if let imageSelection = imageSelection {
                Task {
                    await loadImage(from: imageSelection)
                }
            }
        }
    }
    
    @Published var errorMessage: String?
    
    private func loadImage(from selection: PhotosPickerItem) async {
        do {
            if let data = try await selection.loadTransferable(type: Data.self),
               let uiImage = UIImage(data: data) {
                await MainActor.run {
                    self.image = uiImage
                    self.errorMessage = nil
                }
            }
        } catch {
            await MainActor.run {
                self.errorMessage = error.localizedDescription
            }
        }
    }
}
