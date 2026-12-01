//
//  DeepLinkRouter.swift
//  RocketChat
//
//  Holds an incoming link until the screen that can show it is on screen.
//

import Foundation

/// Queues an opened `rocketchat://` link for whichever view can act on it.
///
/// A link can land before the app is ready for it — cold launch, or while the
/// user is still signing in — so it is parked here rather than acted on
/// immediately. Each destination consumes the link it recognises and clears it,
/// which also stops a link re-firing every time its tab is revisited.
@Observable
@MainActor
final class DeepLinkRouter {
    private(set) var pending: DeepLink?

    /// Parse and queue an incoming URL. Unrecognised URLs are dropped.
    func handle(_ url: URL) {
        guard let link = DeepLink(url: url) else {
            // Host only — the path can carry an item id, so keep it out of logs.
            print("ignored unrecognised deep link host: \(url.host() ?? "none")")
            return
        }
        pending = link
    }

    /// Clear a link once its destination has taken it, guarding against a newer
    /// link arriving mid-resolution and being dropped.
    func clear(_ link: DeepLink) {
        guard pending == link else { return }
        pending = nil
    }
}
