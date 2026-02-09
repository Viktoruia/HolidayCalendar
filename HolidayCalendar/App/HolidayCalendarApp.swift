import SwiftUI
import FirebaseCore

@main
struct HolidayCalendarApp: App {
    @StateObject private var diContainer = DIContainer.shared
    
    init() {
        FirebaseApp.configure()
    }
    
    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(diContainer)
        }
    }
}
