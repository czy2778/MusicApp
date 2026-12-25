import SwiftUI

/// K 歌模式：KTV 歌词 + 红色录音指示 + 开始/停止，录完可回放、可删除。
struct KaraokeView: View {
    @EnvironmentObject private var library: LibraryModel
    @EnvironmentObject private var player: PlayerModel
    @StateObject private var karaoke = KaraokeModel()

    var body: some View {
        NavigationStack {
            if let song = player.currentSong {
                karaokeContent(song)
                    .navigationTitle("K歌")
            } else {
                placeholder
                    .navigationTitle("K歌")
            }
        }
    }

    private var placeholder: some View {
        VStack(spacing: 12) {
            Image(systemName: "mic.badge.xmark")
                .font(.system(size: 44))
                .foregroundStyle(.secondary)
            Text("还没有正在播放的歌曲")
                .font(.headline)
            Text("先到「曲库」点一首歌开始播放，再回到这里K歌")
                .font(.subheadline)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private func karaokeContent(_ song: Song) -> some View {
        VStack(spacing: 0) {
            // 歌词区（KTV 风格；无词时提示）
            ZStack {
                if player.lyrics.isEmpty {
                    VStack(spacing: 12) {
                        Image(systemName: "text.bubble")
                            .font(.system(size: 36))
                            .foregroundStyle(.secondary)
                        Text("这首歌暂无歌词")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                } else {
                    LyricsScrollView(ktvStyle: true)
                }
            }
            .frame(maxHeight: .infinity)

            controlSection(song)

            if !karaoke.recordings.isEmpty {
                recordingsList
            }
        }
    }

    private func controlSection(_ song: Song) -> some View {
        VStack(spacing: 10) {
            if karaoke.isRecording {
                // 红色录音指示
                HStack(spacing: 6) {
                    Circle()
                        .fill(Color.red)
                        .frame(width: 8, height: 8)
                    Text("录音中")
                        .font(.footnote)
                        .foregroundStyle(.red)
                }
            }

            HStack(spacing: 28) {
                Button {
                    player.playPrevious()
                } label: {
                    Image(systemName: "backward.fill")
                        .font(.title3)
                }
                Button {
                    player.togglePlayPause()
                } label: {
                    Image(systemName: player.isPlaying ? "pause.circle.fill" : "play.circle.fill")
                        .font(.system(size: 42))
                }
                Button {
                    player.playNext()
                } label: {
                    Image(systemName: "forward.fill")
                        .font(.title3)
                }
                Button {
                    karaoke.toggleRecording(song: song)
                } label: {
                    Image(systemName: karaoke.isRecording ? "stop.circle.fill" : "record.circle")
                        .font(.system(size: 42))
                        .foregroundStyle(karaoke.isRecording ? Color.red : Color.primary)
                }
            }

            Text(karaoke.isRecording ? "正在录制人声（伴奏由播放器播放）" : "点红色按钮开始录制人声")
                .font(.footnote)
                .foregroundStyle(.secondary)
            Text("建议用蓝牙音箱播放伴奏，手机外放会同时被录进去；蓝牙可能有轻微延迟")
                .font(.caption2)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
        }
        .padding(.horizontal, 20)
        .padding(.bottom, 12)
    }

    private var recordingsList: some View {
        List {
            Section("我的录音") {
                ForEach(karaoke.recordings) { recording in
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(recording.songTitle)
                                .font(.subheadline)
                                .lineLimit(1)
                            Text(recording.date, style: .date)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                        Button {
                            karaoke.togglePlayback(recording: recording, song: player.currentSong)
                        } label: {
                            Image(systemName: karaoke.isPlayingBack ? "stop.circle" : "play.circle")
                                .font(.title3)
                        }
                        .buttonStyle(.borderless)
                    }
                    .swipeActions {
                        Button(role: .destructive) {
                            karaoke.deleteRecording(recording)
                        } label: {
                            Label("删除", systemImage: "trash")
                        }
                    }
                }
            }
        }
        .frame(height: min(CGFloat(karaoke.recordings.count) * 56 + 44, 240))
    }
}
