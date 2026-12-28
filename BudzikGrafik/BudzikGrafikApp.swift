import SwiftUI

@main
struct BudzikGrafikApp: App {
    @State private var store = BudzikStore()
    @State private var alarmService = AlarmService()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(store)
                .environment(alarmService)
                .task {
                    await alarmService.syncAll(store.budziki)
                }
        }
    }
}
