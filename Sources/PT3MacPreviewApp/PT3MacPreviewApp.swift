import SwiftUI
import PT3AppUI

struct PT3MacPreviewApp: App {
    var body: some Scene {
        WindowGroup("PT 3.0") {
            PT3AppContainerView()
                .frame(minWidth: 390, minHeight: 720)
        }
        .windowResizability(.contentSize)
    }
}

PT3MacPreviewApp.main()
