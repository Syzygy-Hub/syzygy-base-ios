import Combine
import Foundation
import Observation
import SyzygyFoundation
import SyzygyServices

/// The one auth state that drives navigation.
@Observable
final class SessionModel {

    enum Phase: Equatable {
        case restoring, signedOut, signedIn
    }

    private(set) var phase: Phase = .restoring
    let repository: AuthRepository

    private let provider: SyzygyAuthProvider
    private var subscription: AnyCancellable?

    init(provider: SyzygyAuthProvider, repository: AuthRepository) {
        self.provider = provider
        self.repository = repository
    }

    /// Restores the stored session, then follows every change of the auth state.
    func start() async {
        guard repository.mode != .unconfigured else {
            phase = .signedOut
            return
        }
        await provider.restore()
        apply(provider.state)
        subscription = provider.statePublisher
            .receive(on: DispatchQueue.main)
            .sink { [weak self] state in self?.apply(state) }
        // An expired token is renewed in the background; a rejected one signs out.
        if case .expired(let token) = provider.state {
            if token.refreshToken == nil {
                provider.signOut()
            } else {
                Task { [provider] in _ = try? await provider.refresh() }
            }
        }
    }

    func logout() async {
        await repository.logout()
    }

    private func apply(_ state: AuthState) {
        switch state {
        case .unauthenticated:
            phase = .signedOut
        case .authenticated, .expired:
            phase = .signedIn
        case .refreshing:
            if phase == .restoring { phase = .signedIn }
        }
    }
}
