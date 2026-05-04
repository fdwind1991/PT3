import SwiftUI
import PT3AppUI

@main
struct PT3iOSApp: App {
    @State private var environment: PT3AppEnvironment

    init() {
        let runtime = PT3RuntimeEnvironment.makeDefault()
        _ = runtime.registerBackgroundTasks()
        _environment = State(initialValue: runtime.makeAppEnvironment())
    }

    var body: some Scene {
        WindowGroup {
            PT3AppContainerView(environment: environment)
        }
    }
}
