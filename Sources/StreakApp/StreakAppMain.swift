import SwiftUI

@main
struct StreakAppMain: App {
    @StateObject private var store = Store()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(store)
                .frame(minWidth: 1000, minHeight: 700)
                .onAppear { if store.s.onboarded { store.schedule() } }
        }
    }
}
