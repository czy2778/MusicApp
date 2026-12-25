import AVFoundation
import Foundation

/// 播放内核：AVPlayer 播放 + LRC 当前行二分定位，队列 = 曲库顺序。
final class PlayerModel: ObservableObject {
    @Published private(set) var currentSong: Song?
    @Published private(set) var isPlaying = false
    @Published private(set) var currentTime: Double = 0
    @Published private(set) var duration: Double = 0
    @Published private(set) var lyrics: [LyricLine] = []
    @Published private(set) var currentLine: Int = -1

    private let player = AVPlayer()
    private var queue: [Song] = []
    private var timeObserver: Any?
    private var endObserver: NSObjectProtocol?

    init() {
        // 定时刷新进度
        timeObserver = player.addPeriodicTimeObserver(
            forInterval: CMTime(seconds: 0.25, preferredTimescale: 600),
            queue: .main
        ) { [weak self] time in
            guard let self = self else { return }
            self.currentTime = max(0, time.seconds)
            self.updateCurrentLine()
        }
        endObserver = NotificationCenter.default.addObserver(
            forName: .AVPlayerItemDidPlayToEndTime,
            object: nil,
            queue: .main
        ) { [weak self] _ in
            self?.playNext()
        }
    }

    deinit {
        if let observer = timeObserver {
            player.removeTimeObserver(observer)
        }
        if let observer = endObserver {
            NotificationCenter.default.removeObserver(observer)
        }
    }

    // MARK: - 播放控制

    func play(_ song: Song, in songs: [Song]) {
        queue = songs
        let url = MusicStorage.localFileURL(for: song)
        guard FileManager.default.fileExists(atPath: url.path) else { return }

        currentSong = song
        duration = song.duration
        lyrics = LRCParser.parse(song.lrcText ?? "")
        currentLine = -1
        currentTime = 0

        player.replaceCurrentItem(with: AVPlayerItem(url: url))
        player.play()
        isPlaying = true
    }

    func togglePlayPause() {
        if isPlaying {
            player.pause()
        } else {
            player.play()
        }
        isPlaying.toggle()
    }

    /// 进度拖动。
    func seek(to seconds: Double) {
        let clamped = max(0, seconds)
        player.seek(to: CMTime(seconds: clamped, preferredTimescale: 600),
                    toleranceBefore: .zero,
                    toleranceAfter: .zero)
        currentTime = clamped
        updateCurrentLine()
    }

    func playNext() {
        guard !queue.isEmpty, let index = currentIndex() else { return }
        let next = index + 1
        if next < queue.count {
            play(queue[next], in: queue)
        } else {
            player.pause()
            isPlaying = false
            seek(to: 0)
        }
    }

    func playPrevious() {
        guard !queue.isEmpty else { return }
        let previous = (currentIndex() ?? queue.count) - 1
        if previous >= 0 {
            play(queue[previous], in: queue)
        } else {
            seek(to: 0)
        }
    }

    private func currentIndex() -> Int? {
        guard let currentSong = currentSong else { return nil }
        return queue.firstIndex(where: { $0.id == currentSong.id })
    }

    // MARK: - 歌词定位（二分查找当前行）

    private func updateCurrentLine() {
        guard !lyrics.isEmpty else {
            if currentLine != -1 { currentLine = -1 }
            return
        }

        var low = 0
        var high = lyrics.count - 1
        var found = -1
        while low <= high {
            let mid = (low + high) / 2
            if lyrics[mid].time <= currentTime {
                found = mid
                low = mid + 1
            } else {
                high = mid - 1
            }
        }
        if found != currentLine {
            currentLine = found
        }
    }
}
