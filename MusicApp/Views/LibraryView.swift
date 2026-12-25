import SwiftUI
import UniformTypeIdentifiers

struct LibraryView: View {
    @EnvironmentObject private var library: LibraryModel
    @EnvironmentObject private var player: PlayerModel
    @AppStorage("MusicApp.ServerURL") private var serverURL = "https://gaychou.top"
    @State private var searchText = ""
    @State private var showImporter = false
    @State private var showPlayer = false

    private var filteredSongs: [Song] {
        let keyword = searchText.trimmingCharacters(in: .whitespaces)
        guard !keyword.isEmpty else { return library.songs }
        return library.songs.filter {
            $0.title.localizedCaseInsensitiveContains(keyword)
                || $0.artist.localizedCaseInsensitiveContains(keyword)
                || $0.album.localizedCaseInsensitiveContains(keyword)
        }
    }

    var body: some View {
        NavigationStack {
            Group {
                if library.songs.isEmpty {
                    emptyView
                } else {
                    songList
                }
            }
            .navigationTitle("曲库")
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button {
                        showImporter = true
                    } label: {
                        Image(systemName: "plus")
                    }
                }
            }
            .searchable(text: $searchText, prompt: "搜索歌曲 / 歌手 / 专辑")
            .fileImporter(isPresented: $showImporter,
                          allowedContentTypes: [.audio],
                          allowsMultipleSelection: true) { result in
                switch result {
                case .success(let urls):
                    Task {
                        for url in urls {
                            await library.importFile(at: url)
                        }
                    }
                case .failure(let error):
                    print("导入失败: \(error.localizedDescription)")
                }
            }
            .fullScreenCover(isPresented: $showPlayer) {
                NowPlayingView()
            }
        }
    }

    private var emptyView: some View {
        VStack(spacing: 12) {
            Image(systemName: "music.note.house.fill")
                .font(.system(size: 48))
                .foregroundStyle(.secondary)
            Text("曲库还是空的")
                .font(.headline)
            Text("点右上角 + 导入本地音频\n支持 mp3 / m4a / flac / wav")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var songList: some View {
        List {
            ForEach(filteredSongs) { song in
                SongRow(song: song, badge: library.matchBadge(for: song))
                    .contentShape(Rectangle())
                    .onTapGesture {
                        player.play(song, in: library.songs)
                        showPlayer = true
                    }
            }
            .onDelete { offsets in
                for index in offsets {
                    library.deleteSong(filteredSongs[index])
                }
            }
        }
    }
}

struct SongRow: View {
    @EnvironmentObject private var library: LibraryModel
    @AppStorage("MusicApp.ServerURL") private var serverURL = "https://gaychou.top"

    let song: Song
    let badge: String?

    private var badgeColor: Color {
        if badge == "查询中" { return .orange }
        if badge == "未找到" { return .red }
        return .green
    }

    var body: some View {
        HStack(spacing: 12) {
            coverThumb

            VStack(alignment: .leading, spacing: 4) {
                Text(song.title)
                    .font(.body)
                    .lineLimit(1)
                Text("\(song.artist) · \(song.album)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }

            Spacer()

            if let badge = badge {
                Text(badge)
                    .font(.caption2)
                    .foregroundStyle(badgeColor)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 3)
                    .background(badgeColor.opacity(0.15), in: Capsule())
            }

            // 匹配信息按钮：POST {title, artist} 补全封面和歌词
            Button {
                library.matchSong(song, serverURL: serverURL)
            } label: {
                Image(systemName: "sparkles")
            }
            .buttonStyle(.borderless)
        }
        .padding(.vertical, 2)
    }

    @ViewBuilder
    private var coverThumb: some View {
        if let data = library.coverData(for: song), let image = UIImage(data: data) {
            Image(uiImage: image)
                .resizable()
                .scaledToFill()
                .frame(width: 48, height: 48)
                .clipShape(RoundedRectangle(cornerRadius: 8))
        } else {
            Image(systemName: "music.note")
                .frame(width: 48, height: 48)
                .background(Color.gray.opacity(0.18))
                .clipShape(RoundedRectangle(cornerRadius: 8))
        }
    }
}
