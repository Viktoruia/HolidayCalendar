import SwiftUI
import FirebaseCore

@main
struct HolidayCalendarApp: App {
    @StateObject private var firebaseManager = FirebaseManager.shared

    init() {
        _ = FirebaseConfigurator.shared

        if FirebaseApp.app() == nil {
            FirebaseApp.configure()
        }
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(firebaseManager)
                .onOpenURL { url in
                    handleIncomingURL(url)
                }
        }
    }
    
    func handleIncomingURL(_ url: URL) {
        if url.scheme == "holidaycalendar" {
        }
    }
}
