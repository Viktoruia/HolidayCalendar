import SwiftUI
import FirebaseAuth

struct ContentView: View {
    @EnvironmentObject var firebaseManager: FirebaseManager
    @State private var isCheckingAuth = true
    
    var body: some View {
        ZStack {
            if Auth.auth().currentUser != nil && firebaseManager.userProfile != nil {
                MainTabView()
            } else if isCheckingAuth {
                ProgressView()
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .onAppear {
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                            isCheckingAuth = false
                        }
                    }
            } else {
                LoginView()
            }
        }
    }
}
