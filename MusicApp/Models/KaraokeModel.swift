import AVFoundation
import Foundation

/// 一次 K 歌录音。
struct KaraokeRecording: Identifiable, Codable {
    var id: UUID = UUID()
    var songTitle: String
    var fileName: String
    var date: Date
}

/// K 歌内核：AVAudioEngine input tap 录人声（写 m4a），伴奏走 PlayerModel 的 AVPlayer；
/// 回放时人声 + 伴奏两个 AVPlayer 叠加。
@MainActor
final class KaraokeModel: ObservableObject {
    @Published private(set) var isRecording = false
    @Published private(set) var isPlayingBack = false
    @Published private(set) var recordings: [KaraokeRecording] = []

    private let engine = AVAudioEngine()
    private let vocalPlayer = AVPlayer()
    private let accompanimentPlayer = AVPlayer()
    private var pendingFileName: String?
    private var pendingSongTitle: String?

    private static let defaultsKey = "MusicApp.Karaoke.Recordings"

    init() {
        MusicStorage.prepareDirectories()
        if let data = UserDefaults.standard.data(forKey: Self.defaultsKey) {
            recordings = (try? JSONDecoder().decode([KaraokeRecording].self, from: data)) ?? []
        }
    }

    private func save() {
        if let data = try? JSONEncoder().encode(recordings) {
            UserDefaults.standard.set(data, forKey: Self.defaultsKey)
        }
    }

    static func recordingURL(for recording: KaraokeRecording) -> URL {
        MusicStorage.karaokeDirectory.appendingPathComponent(recording.fileName)
    }

    // MARK: - 录音

    func toggleRecording(song: Song) {
        if isRecording {
            stopRecording()
        } else {
            startRecording(song: song)
        }
    }

    func startRecording(song: Song) {
        guard !isRecording else { return }
        guard FileManager.default.fileExists(atPath: MusicStorage.localFileURL(for: song).path) else { return }

        let session = AVAudioSession.sharedInstance()
        try? session.setCategory(.playAndRecord, mode: .default, options: [.defaultToSpeaker])
        try? session.setActive(true)

        let input = engine.inputNode
        let format = input.outputFormat(forBus: 0)
        let fileName = UUID().uuidString + ".m4a"
        let url = MusicStorage.karaokeDirectory.appendingPathComponent(fileName)

        guard let file = try? AVAudioFile(forWriting: url, settings: format.settings) else { return }

        // 输入进 mainMixer 但静音输出，避免外放串进麦克风产生回授
        engine.connect(input, to: engine.mainMixerNode, format: format)
        engine.mainMixerNode.outputVolume = 0
        input.installTap(onBus: 0, bufferSize: 4096, format: format) { buffer, _ in
            try? file.write(from: buffer)
        }
        do {
            try engine.start()
        } catch {
            input.removeTap(onBus: 0)
            try? FileManager.default.removeItem(at: url)
            return
        }

        pendingFileName = fileName
        pendingSongTitle = song.title
        isRecording = true
    }

    func stopRecording() {
        guard isRecording else { return }
        engine.inputNode.removeTap(onBus: 0)
        engine.stop()
        isRecording = false

        if let fileName = pendingFileName {
            let recording = KaraokeRecording(songTitle: pendingSongTitle ?? "未命名",
                                             fileName: fileName,
                                             date: Date())
            recordings.insert(recording, at: 0)
            save()
        }
        pendingFileName = nil
        pendingSongTitle = nil
    }

    // MARK: - 回放（伴奏 + 人声两个 player 叠加）

    func togglePlayback(recording: KaraokeRecording, song: Song?) {
        if isPlayingBack {
            stopPlayback()
            return
        }
        let vocalURL = Self.recordingURL(for: recording)
        guard FileManager.default.fileExists(atPath: vocalURL.path) else { return }

        vocalPlayer.replaceCurrentItem(with: AVPlayerItem(url: vocalURL))
        if let song = song,
           FileManager.default.fileExists(atPath: MusicStorage.localFileURL(for: song).path) {
            accompanimentPlayer.replaceCurrentItem(
                with: AVPlayerItem(url: MusicStorage.localFileURL(for: song))
            )
            accompanimentPlayer.play()
        }
        vocalPlayer.play()
        isPlayingBack = true
    }

    func stopPlayback() {
        vocalPlayer.pause()
        accompanimentPlayer.pause()
        isPlayingBack = false
    }

    // MARK: - 删除

    func deleteRecording(_ recording: KaraokeRecording) {
        if isPlayingBack { stopPlayback() }
        try? FileManager.default.removeItem(at: Self.recordingURL(for: recording))
        recordings.removeAll { $0.id == recording.id }
        save()
    }
}
