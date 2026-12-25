import AVFoundation
import Foundation

/// 单曲的匹配状态。
enum MatchState: String {
    case idle
    case matching
    case found
    case notFound
}

/// 曲库：本地导入、元数据读取、封面/歌词在线匹配、增删查改。
@MainActor
final class LibraryModel: ObservableObject {
    @Published private(set) var songs: [Song] = []
    @Published private(set) var matchStates: [UUID: MatchState] = [:]

    private static let defaultsKey = "MusicApp.Songs"

    init() {
        MusicStorage.prepareDirectories()
        load()
    }

    // MARK: - 读写

    private func load() {
        guard let data = UserDefaults.standard.data(forKey: Self.defaultsKey) else { return }
        songs = (try? JSONDecoder().decode([Song].self, from: data)) ?? []
    }

    func save() {
        if let data = try? JSONEncoder().encode(songs) {
            UserDefaults.standard.set(data, forKey: Self.defaultsKey)
        }
    }

    // MARK: - 封面（存磁盘）

    func coverData(for song: Song) -> Data? {
        guard let url = MusicStorage.coverURL(for: song) else { return nil }
        return try? Data(contentsOf: url)
    }

    private func saveCover(_ data: Data, for song: inout Song) {
        let name = song.id.uuidString + ".img"
        do {
            try data.write(to: MusicStorage.coversDirectory.appendingPathComponent(name))
            song.coverFileName = name
        } catch {
            // 封面写盘失败时保持无封面
        }
    }

    // MARK: - 文件导入

    /// 从文件导入一首歌：拷贝到 Application Support/Music/，读取元数据。
    func importFile(at sourceURL: URL) async {
        let scoped = sourceURL.startAccessingSecurityScopedResource()
        defer { if scoped { sourceURL.stopAccessingSecurityScopedResource() } }

        let asset = AVURLAsset(url: sourceURL)
        let duration = (try? await asset.load(.duration))?.seconds ?? 0
        let metadata = (try? await asset.load(.commonMetadata)) ?? []

        var title = (await metadataValue(metadata, .commonKeyTitle)) ?? ""
        let artist = (await metadataValue(metadata, .commonKeyArtist)) ?? "未知歌手"
        let album = (await metadataValue(metadata, .commonKeyAlbum)) ?? "未知专辑"
        let artwork = await metadataData(metadata, .commonKeyArtwork)
        if title.isEmpty {
            title = sourceURL.deletingPathExtension().lastPathComponent
        }

        let ext = sourceURL.pathExtension.isEmpty ? "m4a" : sourceURL.pathExtension
        let fileName = UUID().uuidString + "." + ext
        let destination = MusicStorage.musicDirectory.appendingPathComponent(fileName)
        do {
            try FileManager.default.copyItem(at: sourceURL, to: destination)
        } catch {
            return
        }

        var song = Song(title: title,
                        artist: artist,
                        album: album,
                        duration: max(0, duration),
                        lrcText: nil,
                        fileName: fileName,
                        coverFileName: nil)
        if let artwork {
            saveCover(artwork, for: &song)
        }
        songs.append(song)
        save()
    }

    private func metadataValue(_ items: [AVMetadataItem], _ key: AVMetadataIdentifier) async -> String? {
        guard let item = items.first(where: { $0.commonKey == key }) else { return nil }
        return try? await item.load(.stringValue)
    }

    private func metadataData(_ items: [AVMetadataItem], _ key: AVMetadataIdentifier) async -> Data? {
        guard let item = items.first(where: { $0.commonKey == key }) else { return nil }
        return try? await item.load(.dataValue)
    }

    // MARK: - 在线匹配（POST {title, artist} → {coverUrl, lrc}）

    private struct MatchResponse: Decodable {
        let coverUrl: String?
        let lrc: String?
    }

    func matchSong(_ song: Song, serverURL: String) {
        guard matchStates[song.id] != .matching else { return }
        let target = song
        matchStates[song.id] = .matching

        Task {
            var state: MatchState = .notFound
            defer { self.matchStates[target.id] = state }

            let base = serverURL.trimmingCharacters(in: .whitespacesAndNewlines)
            guard let url = URL(string: base), url.scheme != nil else { return }
            var request = URLRequest(url: url.appendingPathComponent("api/match"))
            request.httpMethod = "POST"
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")
            request.timeoutInterval = 20
            let body = ["title": target.title, "artist": target.artist]
            guard let httpBody = try? JSONSerialization.data(withJSONObject: body) else { return }
            request.httpBody = httpBody

            do {
                let (data, response) = try await URLSession.shared.data(for: request)
                guard let http = response as? HTTPURLResponse, (200..<300).contains(http.statusCode) else { return }
                let result = try JSONDecoder().decode(MatchResponse.self, from: data)

                var updated = target
                if let lrc = result.lrc, !lrc.isEmpty {
                    updated.lrcText = lrc
                }
                if let coverString = result.coverUrl,
                   let coverURL = URL(string: coverString),
                   let (imageData, _) = try? await URLSession.shared.data(from: coverURL),
                   !imageData.isEmpty {
                    saveCover(imageData, for: &updated)
                }

                if updated.lrcText != nil || updated.coverFileName != nil {
                    state = .found
                }
                if let index = self.songs.firstIndex(where: { $0.id == target.id }) {
                    self.songs[index] = updated
                    self.save()
                }
            } catch {
                // 网络失败 → 未找到
            }
        }
    }

    /// 列表角标：已补全/查询中/未找到；无需角标返回 nil。
    func matchBadge(for song: Song) -> String? {
        if song.lrcText != nil && song.coverFileName != nil { return "已补全" }
        switch matchStates[song.id] ?? .idle {
        case .matching: return "查询中"
        case .found: return "已补全"
        case .notFound: return "未找到"
        case .idle: return nil
        }
    }

    // MARK: - 删除

    func deleteSong(_ song: Song) {
        songs.removeAll { $0.id == song.id }
        matchStates.removeValue(forKey: song.id)
        try? FileManager.default.removeItem(at: MusicStorage.localFileURL(for: song))
        if let coverURL = MusicStorage.coverURL(for: song) {
            try? FileManager.default.removeItem(at: coverURL)
        }
        save()
    }

    /// 清空曲库（保留 K歌录音）。
    func clearAll() {
        let songsToRemove = songs
        songs.removeAll()
        matchStates.removeAll()
        for song in songsToRemove {
            try? FileManager.default.removeItem(at: MusicStorage.localFileURL(for: song))
            if let coverURL = MusicStorage.coverURL(for: song) {
                try? FileManager.default.removeItem(at: coverURL)
            }
        }
        save()
    }
}
