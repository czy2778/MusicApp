import Foundation

/// 一首本地歌曲。
struct Song: Identifiable, Codable, Equatable {
    var id: UUID = UUID()
    var title: String
    var artist: String
    var album: String
    var duration: Double
    /// 原始 LRC 歌词文本（可选）。
    var lrcText: String?
    /// 音频文件在 Application Support/Music/ 下的文件名。
    var fileName: String
    /// 封面在 Application Support/Music/Covers/ 下的文件名（可选，封面存磁盘）。
    var coverFileName: String?
}

/// 解析后的一行歌词。
struct LyricLine: Equatable {
    let time: Double
    let text: String
}

/// LRC 歌词解析：[mm:ss.xx] / [mm:ss.xxx] → (time, text)。
enum LRCParser {
    static func parse(_ text: String) -> [LyricLine] {
        guard let regex = try? NSRegularExpression(
            pattern: #"\[(\d{1,3}):(\d{1,2}(?:\.\d{1,3})?)\]"#
        ) else { return [] }

        var lines: [LyricLine] = []
        for rawLine in text.components(separatedBy: .newlines) {
            let ns = rawLine as NSString
            let matches = regex.matches(in: rawLine, range: NSRange(location: 0, length: ns.length))
            guard !matches.isEmpty else { continue }

            let content = ns.substring(from: matches.last!.range.upperBound)
                .trimmingCharacters(in: .whitespaces)
            guard !content.isEmpty else { continue }

            for match in matches {
                let minutes = Double(ns.substring(with: match.range(at: 1))) ?? 0
                let seconds = Double(ns.substring(with: match.range(at: 2))) ?? 0
                lines.append(LyricLine(time: minutes * 60 + seconds, text: content))
            }
        }
        return lines.sorted { $0.time < $1.time }
    }
}

/// 本地存储目录：Application Support/Music/（音频）、Covers/（封面）、Karaoke/（K歌录音）。
enum MusicStorage {
    static var musicDirectory: URL {
        FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("Music", isDirectory: true)
    }

    static var coversDirectory: URL {
        musicDirectory.appendingPathComponent("Covers", isDirectory: true)
    }

    static var karaokeDirectory: URL {
        musicDirectory.appendingPathComponent("Karaoke", isDirectory: true)
    }

    static func localFileURL(for song: Song) -> URL {
        musicDirectory.appendingPathComponent(song.fileName)
    }

    static func coverURL(for song: Song) -> URL? {
        guard let name = song.coverFileName else { return nil }
        return coversDirectory.appendingPathComponent(name)
    }

    static func prepareDirectories() {
        let manager = FileManager.default
        try? manager.createDirectory(at: musicDirectory, withIntermediateDirectories: true)
        try? manager.createDirectory(at: coversDirectory, withIntermediateDirectories: true)
        try? manager.createDirectory(at: karaokeDirectory, withIntermediateDirectories: true)
    }
}
