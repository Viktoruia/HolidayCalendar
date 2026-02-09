import Foundation
import FirebaseCore

final class FirebaseConfigurator {
    static let shared = FirebaseConfigurator()
    
    private var isConfigured = false
    
    private init() {
        configureFirebase()
    }
    
    private func configureFirebase() {
        if FirebaseApp.app() == nil {
            let fileNames = [
                "GoogleService-Info.plist",
                "GoogleService-Info-1.plist",
                "GoogleService-Info-2.plist"
            ]
            
            var foundFile = false
            
            for fileName in fileNames {
                if Bundle.main.path(forResource: fileName, ofType: nil) != nil {
                    foundFile = true
                    
                    let filePath = Bundle.main.path(forResource: fileName, ofType: nil)!
                    let options = FirebaseOptions(contentsOfFile: filePath)
                    
                    if let options = options {
                        FirebaseApp.configure(options: options)
                        isConfigured = true
                    } else {
                        do {
                            FirebaseApp.configure()
                            isConfigured = true
                        } catch {
                            isConfigured = false
                        }
                    }
                    break
                }
            }
            
            if !foundFile {
                do {
                    FirebaseApp.configure()
                    isConfigured = true
                } catch {
                    isConfigured = false
                }
            }
        } else {
            isConfigured = true
        }
    }
    
    public var configured: Bool {
        return isConfigured
    }
}
