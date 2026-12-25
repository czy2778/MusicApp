import SwiftUI

@main
struct MusicAppApp: App {
    @StateObject private var library = LibraryModel()
    @StateObject private var player = PlayerModel()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(library)
                .environmentObject(player)
        }
    }
}

struct ContentView: View {
    var body: some View {
        TabView {
            LibraryView()
                .tabItem { Label("曲库", systemImage: "music.note.list") }
            KaraokeView()
                .tabItem { Label("K歌", systemImage: "mic.fill") }
            SettingsView()
                .tabItem { Label("设置", systemImage: "gearshape.fill") }
        }
    }
}
