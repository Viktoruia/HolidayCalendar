import SwiftUI

struct LoginView: View {
    @EnvironmentObject var firebaseManager: FirebaseManager
    @State private var email = ""
    @State private var password = ""
    @State private var name = ""
    @State private var isRegistering = false
    @State private var isLoading = false
    
    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 30) {
                    VStack(spacing: 15) {
                        Image(systemName: "gift.fill")
                            .font(.system(size: 70))
                            .foregroundColor(.blue)
                            .shadow(color: .blue.opacity(0.3), radius: 5)
                        
                        Text("Birthday Wishlist")
                            .font(.largeTitle)
                            .fontWeight(.bold)
                        
                        Text("Никогда не забывай дни рождения друзей")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                            .multilineTextAlignment(.center)
                    }
                    .padding(.top, 40)
                    
                    VStack(spacing: 20) {
                        if isRegistering {
                            VStack(alignment: .leading, spacing: 8) {
                                Text("Имя")
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                                
                                TextField("Введите ваше имя", text: $name)
                                    .textFieldStyle(RoundedBorderTextFieldStyle())
                                    .autocapitalization(.words)
                            }
                        }
                        
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Email")
                                .font(.caption)
                                .foregroundColor(.secondary)
                            
                            TextField("example@email.com", text: $email)
                                .textFieldStyle(RoundedBorderTextFieldStyle())
                                .keyboardType(.emailAddress)
                                .autocapitalization(.none)
                                .autocorrectionDisabled()
                        }
                        
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Пароль")
                                .font(.caption)
                                .foregroundColor(.secondary)
                            
                            SecureField("Введите пароль", text: $password)
                                .textFieldStyle(RoundedBorderTextFieldStyle())
                        }
                        
                        Button(action: {
                            Task {
                                isLoading = true
                                do {
                                    if isRegistering {
                                        try await firebaseManager.signUp(email: email, password: password, name: name)
                                    } else {
                                        try await firebaseManager.signIn(email: email, password: password)
                                    }
                                } catch {
                                }
                                isLoading = false
                            }
                        }) {
                            if isLoading {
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
                        .disabled(email.isEmpty || password.isEmpty || (isRegistering && name.isEmpty) || isLoading)
                        
                        Button(isRegistering ? "Уже есть аккаунт? Войти" : "Нет аккаунта? Зарегистрироваться") {
                            withAnimation {
                                isRegistering.toggle()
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
                            isLoading = true
                            do {
                                try await firebaseManager.signInWithGoogle()
                            } catch {
                            }
                            isLoading = false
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
                    .disabled(isLoading)
                }
            }
            .background(Color(.systemBackground))
            .navigationBarHidden(true)
        }
        .navigationViewStyle(StackNavigationViewStyle())
    }
}
