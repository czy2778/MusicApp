import SwiftUI

struct NowPlayingView: View {
    @EnvironmentObject private var library: LibraryModel
    @EnvironmentObject private var player: PlayerModel
    @Environment(\.dismiss) private var dismiss

    @State private var showKTV = false
    @State private var showKaraoke = false

    var body: some View {
        ZStack {
            // 大封面模糊背景
            backgroundView

            VStack(spacing: 0) {
                HStack {
                    Button {
                        dismiss()
                    } label: {
                        Image(systemName: "chevron.down")
                            .font(.title3)
                            .foregroundStyle(.white)
                    }
                    Spacer()
                    // AirPlay 路由按钮
                    RoutePickerButton()
                        .frame(width: 32, height: 32)
                }
                .padding(.horizontal, 20)
                .padding(.top, 12)

                Spacer()

                mainContent

                Spacer()

                controlSection
            }
        }
        .preferredColorScheme(.dark)
    }

    private var backgroundView: some View {
        ZStack {
            Color.black
            if let song = player.currentSong,
               let data = library.coverData(for: song),
               let image = UIImage(data: data) {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFill()
                    .ignoresSafeArea()
                    .blur(radius: 40)
                    .opacity(0.55)
                Color.black.opacity(0.35)
            }
        }
        .ignoresSafeArea()
    }

    @ViewBuilder
    private var mainContent: some View {
        if player.lyrics.isEmpty {
            // 无词只显示封面
            VStack(spacing: 16) {
                coverImage(size: 260)
                Text(player.currentSong?.title ?? "未在播放")
                    .font(.title2.bold())
                    .foregroundStyle(.white)
                Text(player.currentSong.map { "\($0.artist) · \($0.album)" } ?? "")
                    .font(.subheadline)
                    .foregroundStyle(.white.opacity(0.7))
            }
        } else {
            LyricsScrollView(ktvStyle: false)
        }
    }

    private func coverImage(size: CGFloat) -> some View {
        Group {
            if let song = player.currentSong,
               let data = library.coverData(for: song),
               let image = UIImage(data: data) {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFill()
            } else {
                Image(systemName: "music.note")
                    .font(.system(size: 60))
                    .foregroundStyle(.white.opacity(0.6))
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                    .background(Color.white.opacity(0.08))
            }
        }
        .frame(width: size, height: size)
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .shadow(radius: 12)
    }

    // MARK: - 控制条

    private var controlSection: some View {
        VStack(spacing: 14) {
            HStack(spacing: 10) {
                Text(timeString(player.currentTime))
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(.white.opacity(0.7))
                Slider(
                    value: Binding(
                        get: { player.currentTime },
                        set: { player.seek(to: $0) }
                    ),
                    in: 0...max(player.duration, 0.1)
                )
                .tint(.white)
                Text(timeString(player.duration))
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(.white.opacity(0.7))
            }

            HStack(spacing: 32) {
                Button {
                    showKTV = true
                } label: {
                    Label("KTV", systemImage: "text.bubble")
                        .font(.footnote)
                }
                Button {
                    showKaraoke = true
                } label: {
                    Label("K歌", systemImage: "mic.fill")
                        .font(.footnote)
                }
            }
            .foregroundStyle(.white.opacity(0.85))

            HStack(spacing: 40) {
                Button {
                    player.playPrevious()
                } label: {
                    Image(systemName: "backward.fill")
                        .font(.title2)
                        .foregroundStyle(.white)
                }
                Button {
                    player.togglePlayPause()
                } label: {
                    Image(systemName: player.isPlaying ? "pause.circle.fill" : "play.circle.fill")
                        .font(.system(size: 56))
                        .foregroundStyle(.white)
                }
                Button {
                    player.playNext()
                } label: {
                    Image(systemName: "forward.fill")
                        .font(.title2)
                        .foregroundStyle(.white)
                }
            }
        }
        .padding(.horizontal, 24)
        .padding(.bottom, 24)
        .fullScreenCover(isPresented: $showKTV) {
            KTVView()
        }
        .fullScreenCover(isPresented: $showKaraoke) {
            KaraokeView()
        }
    }

    private func timeString(_ seconds: Double) -> String {
        let total = Int(max(0, seconds))
        return String(format: "%d:%02d", total / 60, total % 60)
    }
}
