import SwiftUI
import FirebaseAuth

struct ContentView: View {
    @StateObject private var diContainer = DIContainer.shared
    
    var body: some View {
        Group {
            if Auth.auth().currentUser != nil {
                MainTabView()
                    .environmentObject(diContainer)
            } else {
                LoginView(container: diContainer)
            }
        }
    }
}
