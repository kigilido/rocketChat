//
//  RocketChatApp.swift
//  RocketChat
//
//  Created by Rork on May 29, 2026.
//

import SwiftUI
import SwiftData

@main
struct RocketChatApp: App {
    @State private var identity = IdentityStore()
    @State private var location = LocationService()
    @State private var audio = AudioService()
    @State private var auth = AuthService()
    @State private var drops = DropService()
    @State private var plates = PlateOwnershipService()
    @State private var contacts = ContactsService()
    @State private var directMessages = DirectMessageService()
    @State private var lostFound = LostFoundService()
    @State private var deepLinks = DeepLinkRouter()

    var sharedModelContainer: ModelContainer = {
        let schema = Schema([
            ScannedTag.self,
            Conversation.self,
            Message.self,
        ])
        let modelConfiguration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: false)

        do {
            return try ModelContainer(for: schema, configurations: [modelConfiguration])
        } catch {
            // The local cache is disposable — rebuild it rather than trapping if
            // an older store can't be migrated.
            print("ModelContainer failed, rebuilding local cache: \(error)")
            let fallback = ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)
            do {
                return try ModelContainer(for: schema, configurations: [fallback])
            } catch {
                fatalError("Could not create ModelContainer: \(error)")
            }
        }
    }()

    var body: some Scene {
        WindowGroup {
            AppGate()
                .environment(identity)
                .environment(location)
                .environment(audio)
                .environment(auth)
                .environment(drops)
                .environment(plates)
                .environment(contacts)
                .environment(directMessages)
                .environment(lostFound)
                .environment(deepLinks)
                // Parked rather than acted on here: the link may arrive before
                // sign-in finishes, so the destination screen consumes it.
                .onOpenURL { deepLinks.handle($0) }
        }
        .modelContainer(sharedModelContainer)
    }
}

/// The three top-level screens the app can be showing at startup.
///
/// Collapsing `AuthPhase` into this is what makes the crossfade correct: the
/// previous animation keyed off `isSignedIn`, which is `false` both before and
/// after the session check fails, so the launch screen used to cut straight to
/// sign-in with no transition at all.
private enum AppStage: Equatable {
    case launch
    case signIn
    case home
}

/// Chooses between the launch state, the sign-in flow and the app itself,
/// crossfading whenever it swaps one for another.
private struct AppGate: View {
    @Environment(AuthService.self) private var auth
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    /// Keeps the launch mark on screen long enough for the fade to register.
    ///
    /// A restored session can resolve in a few dozen milliseconds, which would
    /// otherwise flash the mark and dissolve it in the same breath — worse than
    /// no animation. Holding briefly makes startup feel deliberate instead.
    @State private var minimumHoldElapsed: Bool = false

    private static let minimumHold: Duration = .milliseconds(520)
    private static let fadeDuration: TimeInterval = 0.45

    private var stage: AppStage {
        guard minimumHoldElapsed else { return .launch }
        switch auth.phase {
        case .loading: return .launch
        case .signedOut, .awaitingCode: return .signIn
        case .signedIn: return .home
        }
    }

    var body: some View {
        ZStack {
            // Held behind every stage so the moment where both screens are
            // partly transparent never exposes a bare window underneath.
            Theme.background.ignoresSafeArea()

            switch stage {
            case .launch:
                LaunchView()
                    .transition(.launchHandoff(reduceMotion: reduceMotion))
            case .signIn:
                PhoneAuthView()
                    .transition(.stageEntrance(reduceMotion: reduceMotion))
            case .home:
                RootTabView()
                    .transition(.stageEntrance(reduceMotion: reduceMotion))
            }
        }
        .animation(.easeInOut(duration: Self.fadeDuration), value: stage)
        .task {
            try? await Task.sleep(for: Self.minimumHold)
            minimumHoldElapsed = true
        }
    }
}

private extension AnyTransition {
    /// The launch mark dissolving as it drifts a hair closer, echoing the zoom
    /// iOS already performs from the app icon into the launch screen.
    static func launchHandoff(reduceMotion: Bool) -> AnyTransition {
        guard !reduceMotion else { return .opacity }
        return .opacity.combined(with: .scale(scale: 1.04))
    }

    /// Incoming screens settle in from a touch back, so the fade has direction
    /// rather than reading as a plain dip to black.
    static func stageEntrance(reduceMotion: Bool) -> AnyTransition {
        guard !reduceMotion else { return .opacity }
        return .asymmetric(
            insertion: .opacity.combined(with: .scale(scale: 0.985)),
            removal: .opacity
        )
    }
}

/// Brief branded state while the stored session is restored.
///
/// Deliberately identical to the system launch screen declared in `Info.plist` —
/// same mark, same size, same flat brand canvas, no animation — so the static
/// launch image hands over to this view without a visible change and the app
/// reads as one steady screen instead of two that flash past.
///
/// The flat `Theme.background` matters: the mark's artwork carries that exact
/// value at its own edges, so a gradient here would trace a square around it.
private struct LaunchView: View {
    /// Matches the mark size baked into the `LaunchScreen` artwork.
    private static let markSize: CGFloat = 280

    var body: some View {
        ZStack {
            Theme.background.ignoresSafeArea()

            Image("RocketMark")
                .resizable()
                .scaledToFit()
                .frame(width: Self.markSize, height: Self.markSize)
                .accessibilityLabel("Rocket Chat")
        }
        .preferredColorScheme(.dark)
    }
}
