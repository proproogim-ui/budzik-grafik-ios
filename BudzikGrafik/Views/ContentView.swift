import SwiftUI

struct ContentView: View {
    var body: some View {
        TabView {
            AlarmListView()
                .tabItem { Label("Budziki", systemImage: "alarm.fill") }

            CalendarView()
                .tabItem { Label("Kalendarz", systemImage: "calendar") }

            ImportView()
                .tabItem { Label("Grafik", systemImage: "camera.viewfinder") }

            SettingsView()
                .tabItem { Label("Ustawienia", systemImage: "gearshape.fill") }
        }
    }
}
