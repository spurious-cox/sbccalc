import SwiftUI

#if os(macOS)
/// The red window button, ⌘W and ⌘Q all end the app.
final class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool { true }
}
#endif

@main
struct SBCCalcApp: App {
    #if os(macOS)
    @NSApplicationDelegateAdaptor(AppDelegate.self) private var delegate
    #endif

    var body: some Scene {
        #if os(macOS)
        Window("SBCCalc", id: "main") {
            ContentView().preferredColorScheme(.light).frame(minWidth: 680, minHeight: 500)
        }
        .defaultSize(width: 950, height: 700)
        #else
        WindowGroup { ContentView().preferredColorScheme(.light).statusBarHidden() }
        #endif
    }
}
