import SwiftUI
import Combine

struct LoginView: View {
    @EnvironmentObject private var container: DIContainer
    @StateObject private var viewModel: AuthenticationViewModel
    @State private var email = ""
    @State private var password = ""
    @State private var name = ""
    @State private var isRegistering = false
    @State private var emailValidationError: String?
    @State private var passwordValidationError: String?
    @State private var nameValidationError: String?
    
    init(container: DIContainer) {
        _viewModel = StateObject(wrappedValue: container.makeAuthenticationViewModel())
    }
    
    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 30) {
                    VStack(spacing: 15) {
                        Image(systemName: "gift.fill")
                            .font(.system(size: 70))
                            .foregroundColor(.blue)
                        
                        Text("Календарь праздников")
                            .font(.largeTitle)
                            .fontWeight(.bold)
                        
                        Text("Никогда не забывайте дни рождения друзей")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                            .multilineTextAlignment(.center)
                    }
                    .padding(.top, 40)
                    
                    VStack(spacing: 20) {
                        if isRegistering {
                            CustomTextField(
                                title: "Имя",
                                text: $name,
                                icon: "person",
                                isSecure: false,
                                placeholder: "Введите ваше имя"
                            )
                            
                            if let error = nameValidationError {
                                Text(error)
                                    .font(.caption)
                                    .foregroundColor(.red)
                                    .multilineTextAlignment(.leading)
                            }
                        }
                        
                        CustomTextField(
                            title: "Email",
                            text: $email,
                            icon: "envelope",
                            keyboardType: .emailAddress,
                            isSecure: false,
                            placeholder: "example@mail.com"
                        )
                        
                        if let error = emailValidationError {
                            Text(error)
                                .font(.caption)
                                .foregroundColor(.red)
                                .multilineTextAlignment(.leading)
                        }
                        
                        CustomTextField(
                            title: "Пароль",
                            text: $password,
                            icon: "lock",
                            isSecure: true,
                            placeholder: "Введите пароль"
                        )
                        
                        if let error = passwordValidationError {
                            Text(error)
                                .font(.caption)
                                .foregroundColor(.red)
                                .multilineTextAlignment(.leading)
                        }
                        
                        if let error = viewModel.errorMessage {
                            Text(error)
                                .font(.caption)
                                .foregroundColor(.red)
                                .multilineTextAlignment(.center)
                                .padding(.horizontal)
                        }
                        
                        Button(action: {
                            Task {
                                await performAuthAction()
                            }
                        }) {
                            if viewModel.isLoading {
                                ProgressView()
                                    .tint(.white)
                            } else {
                                Text(isRegistering ? "Зарегистрироваться" : "Войти")
                                    .font(.headline)
                                    .foregroundColor(.white)
                            }
                        }
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(Color.blue)
                        .cornerRadius(12)
                        .disabled(!isFormValid || viewModel.isLoading)
                        
                        Button(isRegistering ? "Уже есть аккаунт? Войти" : "Нет аккаунта? Зарегистрироваться") {
                            withAnimation {
                                isRegistering.toggle()
                                viewModel.clearError()
                                clearValidationErrors()
                            }
                        }
                        .foregroundColor(.blue)
                        .font(.subheadline)
                    }
                    .padding(.horizontal)
                    
                    HStack {
                        VStack { Divider() }
                        Text("или")
                            .foregroundColor(.secondary)
                            .padding(.horizontal, 10)
                        VStack { Divider() }
                    }
                    .padding(.horizontal)
                    
                    Button(action: {
                        Task {
                            await viewModel.signInWithGoogle()
                        }
                    }) {
                        HStack {
                            Image(systemName: "g.circle.fill")
                                .font(.title2)
                            
                            Text("Войти через Google")
                                .font(.headline)
                        }
                        .foregroundColor(.primary)
                        .frame(maxWidth: .infinity)
                        .padding()
                        .background(Color(.systemGray6))
                        .cornerRadius(12)
                        .overlay(
                            RoundedRectangle(cornerRadius: 12)
                                .stroke(Color(.systemGray3), lineWidth: 1)
                        )
                    }
                    .padding(.horizontal)
                    .disabled(viewModel.isLoading)
                }
            }
            .background(Color(.systemBackground))
            .navigationBarHidden(true)
        }
        .navigationViewStyle(StackNavigationViewStyle())
    }
    
    private var isFormValid: Bool {
        return validateForm()
    }
    
    private func validateForm() -> Bool {
        emailValidationError = nil
        passwordValidationError = nil
        nameValidationError = nil
        
        if isRegistering {
            let nameValidation = AppError.validationErrorForField("Имя", value: name)
            if let error = nameValidation {
                nameValidationError = error.errorDescription
                return false
            }
        }
        
        let emailValidation = AppError.validationErrorForField("Email", value: email)
        if let error = emailValidation {
            emailValidationError = error.errorDescription
            return false
        }
        
        let passwordValidation = AppError.validationErrorForField("Пароль", value: password)
        if let error = passwordValidation {
            passwordValidationError = error.errorDescription
            return false
        }
        
        return true
    }
    
    private func clearValidationErrors() {
        emailValidationError = nil
        passwordValidationError = nil
        nameValidationError = nil
    }
    
    private func performAuthAction() async {
        guard validateForm() else {
            return
        }
        
        if isRegistering {
            await viewModel.signUp(email: email, password: password, name: name)
        } else {
            await viewModel.signIn(email: email, password: password)
        }
    }
}

struct CustomTextField: View {
    let title: String
    @Binding var text: String
    let icon: String
    var keyboardType: UIKeyboardType = .default
    let isSecure: Bool
    var placeholder: String = ""
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.caption)
                .foregroundColor(.secondary)
            
            HStack {
                Image(systemName: icon)
                    .foregroundColor(.secondary)
                    .frame(width: 20)
                
                if isSecure {
                    ZStack(alignment: .leading) {
                        if text.isEmpty {
                            Text(placeholder)
                                .foregroundColor(.gray.opacity(0.7))
                                .padding(.leading, 2)
                        }
                        SecureField("", text: $text)
                            .textFieldStyle(PlainTextFieldStyle())
                            .autocapitalization(.none)
                            .autocorrectionDisabled()
                    }
                } else {
                    ZStack(alignment: .leading) {
                        if text.isEmpty {
                            Text(placeholder)
                                .foregroundColor(.gray.opacity(0.7))
                                .padding(.leading, 2)
                        }
                        TextField("", text: $text)
                            .textFieldStyle(PlainTextFieldStyle())
                            .keyboardType(keyboardType)
                            .autocapitalization(.none)
                            .autocorrectionDisabled()
                    }
                }
            }
            .padding()
            .background(Color(.systemGray6))
            .cornerRadius(10)
        }
    }
}
