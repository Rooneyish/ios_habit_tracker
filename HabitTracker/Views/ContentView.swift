import SwiftUI

struct ContentView: View {
    var body: some View {
        TabView {
            HabitListView()
                .tabItem {
                    Label("Today", systemImage: "checkmark.circle")
                }

            StatsView()
                .tabItem {
                    Label("Stats", systemImage: "chart.bar")
                }

            SettingsView()
                .tabItem {
                    Label("Settings", systemImage: "gearshape")
                }
        }
    }
}
