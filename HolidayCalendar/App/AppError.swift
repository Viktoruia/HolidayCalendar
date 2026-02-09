import Foundation

enum AppError: LocalizedError, Equatable {
    case authenticationError(String)
    case userNotAuthenticated
    case emailAlreadyInUse
    case weakPassword
    case invalidEmail
    case wrongPassword
    case userNotFound
    
    case validationError(String)
    case emptyField(String)
    case invalidFormat(String)
    
    case repositoryError(RepositoryErrorType, underlyingError: Error? = nil)
    
    case networkError
    case timeout
    case serverError(Int)
    
    case permissionDenied
    case insufficientPermissions
    
    case unknownError
    
    enum RepositoryErrorType {
        case notFound
        case invalidData
        case operationFailed
        case documentNotFound
        case queryFailed
        case writeFailed
        case readFailed
        case deleteFailed
        case updateFailed
        case unknown
    }
    
    var errorDescription: String? {
        switch self {
        case .authenticationError(let message):
            return "Ошибка аутентификации: \(message)"
        case .userNotAuthenticated:
            return "Пользователь не авторизован"
        case .emailAlreadyInUse:
            return "Этот email уже используется"
        case .weakPassword:
            return "Пароль слишком слабый"
        case .invalidEmail:
            return "Неверный формат email"
        case .wrongPassword:
            return "Неверный пароль"
        case .userNotFound:
            return "Пользователь не найден"
            
        case .validationError(let message):
            return "Ошибка валидации: \(message)"
        case .emptyField(let field):
            return "Поле '\(field)' не может быть пустым"
        case .invalidFormat(let field):
            return "Неверный формат '\(field)'"
            
        case .repositoryError(let type, let underlyingError):
            let baseMessage: String
            switch type {
            case .notFound:
                baseMessage = "Данные не найдены"
            case .invalidData:
                baseMessage = "Некорректные данные"
            case .operationFailed:
                baseMessage = "Операция не выполнена"
            case .documentNotFound:
                baseMessage = "Документ не найден"
            case .queryFailed:
                baseMessage = "Ошибка запроса"
            case .writeFailed:
                baseMessage = "Ошибка записи"
            case .readFailed:
                baseMessage = "Ошибка чтения"
            case .deleteFailed:
                baseMessage = "Ошибка удаления"
            case .updateFailed:
                baseMessage = "Ошибка обновления"
            case .unknown:
                baseMessage = "Неизвестная ошибка репозитория"
            }
            
            if let underlyingError = underlyingError {
                return "\(baseMessage): \(underlyingError.localizedDescription)"
            }
            return baseMessage
            
        case .networkError:
            return "Ошибка сети. Проверьте подключение к интернету"
        case .timeout:
            return "Время запроса истекло"
        case .serverError(let code):
            return "Ошибка сервера (код: \(code))"
            
        case .permissionDenied:
            return "Доступ запрещен"
        case .insufficientPermissions:
            return "Недостаточно прав"
            
        case .unknownError:
            return "Произошла неизвестная ошибка"
        }
    }
    
    var recoverySuggestion: String? {
        switch self {
        case .authenticationError, .userNotAuthenticated, .wrongPassword:
            return "Проверьте правильность введенных данных и попробуйте снова"
        case .emailAlreadyInUse:
            return "Попробуйте использовать другой email или войти в существующий аккаунт"
        case .weakPassword:
            return "Используйте пароль длиной не менее 8 символов с буквами и цифрами"
        case .invalidEmail:
            return "Введите корректный email адрес"
        case .userNotFound:
            return "Пользователь с таким email не найден. Проверьте email или зарегистрируйтесь"
            
        case .validationError, .emptyField, .invalidFormat:
            return "Проверьте введенные данные и попробуйте снова"
            
        case .repositoryError:
            return "Попробуйте выполнить операцию позже или обратитесь в поддержку"
            
        case .networkError, .timeout:
            return "Проверьте подключение к интернету и попробуйте снова"
        case .serverError:
            return "Попробуйте позже или обратитесь в поддержку"
            
        case .permissionDenied, .insufficientPermissions:
            return "Для выполнения этого действия необходимы дополнительные разрешения"
            
        case .unknownError:
            return "Попробуйте перезапустить приложение или обратитесь в поддержку"
        }
    }
    
    static func == (lhs: AppError, rhs: AppError) -> Bool {
        switch (lhs, rhs) {
        case (.authenticationError(let lhsMsg), .authenticationError(let rhsMsg)):
            return lhsMsg == rhsMsg
        case (.userNotAuthenticated, .userNotAuthenticated):
            return true
        case (.emailAlreadyInUse, .emailAlreadyInUse):
            return true
        case (.weakPassword, .weakPassword):
            return true
        case (.invalidEmail, .invalidEmail):
            return true
        case (.wrongPassword, .wrongPassword):
            return true
        case (.userNotFound, .userNotFound):
            return true
            
        case (.validationError(let lhsMsg), .validationError(let rhsMsg)):
            return lhsMsg == rhsMsg
        case (.emptyField(let lhsField), .emptyField(let rhsField)):
            return lhsField == rhsField
        case (.invalidFormat(let lhsField), .invalidFormat(let rhsField)):
            return lhsField == rhsField
            
        case (.repositoryError(let lhsType, _), .repositoryError(let rhsType, _)):
            return lhsType == rhsType
            
        case (.networkError, .networkError):
            return true
        case (.timeout, .timeout):
            return true
        case (.serverError(let lhsCode), .serverError(let rhsCode)):
            return lhsCode == rhsCode
            
        case (.permissionDenied, .permissionDenied):
            return true
        case (.insufficientPermissions, .insufficientPermissions):
            return true
            
        case (.unknownError, .unknownError):
            return true
            
        default:
            return false
        }
    }
}

extension AppError {
    init(from firebaseError: Error) {
        let nsError = firebaseError as NSError
        
        switch nsError.code {
        case 17007:
            self = .emailAlreadyInUse
        case 17008:
            self = .invalidEmail
        case 17009:
            self = .wrongPassword
        case 17011:
            self = .userNotFound
        case 17020:
            self = .networkError
        case 17026:
            self = .weakPassword
        case 17005:
            self = .authenticationError("Аккаунт отключен")
        case 17999:
            self = .authenticationError("Слишком много запросов. Попробуйте позже")
        default:
            if nsError.domain == "FIRFirestoreErrorDomain" {
                self = .repositoryError(.operationFailed, underlyingError: firebaseError)
            } else {
                self = .unknownError
            }
        }
    }
}

extension AppError {
    var isNetworkError: Bool {
        switch self {
        case .networkError, .timeout:
            return true
        default:
            return false
        }
    }
    
    var isAuthenticationError: Bool {
        switch self {
        case .authenticationError, .userNotAuthenticated, .emailAlreadyInUse,
             .weakPassword, .invalidEmail, .wrongPassword, .userNotFound:
            return true
        default:
            return false
        }
    }
    
    var isValidationError: Bool {
        switch self {
        case .validationError, .emptyField, .invalidFormat:
            return true
        default:
            return false
        }
    }
    
    static func validationErrorForField(_ field: String, value: String?) -> AppError? {
        guard let value = value, !value.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            return .emptyField(field)
        }
        
        if field.lowercased().contains("email") {
            let emailRegex = "[A-Z0-9a-z._%+-]+@[A-Za-z0-9.-]+\\.[A-Za-z]{2,64}"
            let emailPredicate = NSPredicate(format: "SELF MATCHES %@", emailRegex)
            if !emailPredicate.evaluate(with: value) {
                return .invalidFormat("email")
            }
        }
        
        if field.lowercased().contains("password") && value.count < 8 {
            return .validationError("Пароль должен содержать минимум 8 символов")
        }
        
        return nil
    }
}
