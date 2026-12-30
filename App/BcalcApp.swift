import SwiftUI

@main
struct BcalcApp: App {
    var body: some Scene {
        #if os(macOS)
        Window("Bcalc", id: "main") {
            ContentView().preferredColorScheme(.light).frame(minWidth: 680, minHeight: 500)
        }
        .defaultSize(width: 950, height: 700)
        #else
        WindowGroup { ContentView().preferredColorScheme(.light).statusBarHidden() }
        #endif
    }
}
