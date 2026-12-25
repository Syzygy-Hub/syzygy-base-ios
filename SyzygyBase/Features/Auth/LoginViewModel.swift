import Foundation
import Observation

/// Form state of the login screen. Navigation follows `SessionModel`, not this class.
@Observable
final class LoginViewModel {

    var email = ""
    var password = ""
    private(set) var isLoading = false
    private(set) var error: AuthError?

    let mode: AuthMode
    private let repository: AuthRepository

    init(repository: AuthRepository) {
        self.repository = repository
        self.mode = repository.mode
    }

    var isFormValid: Bool {
        !trimmedEmail.isEmpty && !password.isEmpty
    }

    private var trimmedEmail: String {
        email.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    func login() async {
        guard isFormValid, !isLoading else { return }
        isLoading = true
        error = nil
        defer { isLoading = false }
        do {
            try await repository.login(email: trimmedEmail, password: password)
        } catch let failure as AuthError {
            error = failure
        } catch {
            self.error = .server
        }
    }
}
