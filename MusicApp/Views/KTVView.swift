import SwiftUI

/// KTV 模式：黑底（或重度模糊封面）+ 全屏大字歌词，当前行红-橙渐变放大。
struct KTVView: View {
    @EnvironmentObject private var library: LibraryModel
    @EnvironmentObject private var player: PlayerModel
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ZStack {
            Color.black.ignoresSafeArea()
            blurredCover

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
                    RoutePickerButton()
                        .frame(width: 32, height: 32)
                }
                .padding(.horizontal, 20)
                .padding(.top, 12)

                Spacer()

                if player.lyrics.isEmpty {
                    VStack(spacing: 14) {
                        coverView
                        Text(player.currentSong?.title ?? "")
                            .font(.title2.bold())
                            .foregroundStyle(.white)
                        Text("暂无歌词，可在曲库点 ✨ 匹配信息")
                            .font(.subheadline)
                            .foregroundStyle(.white.opacity(0.5))
                    }
                } else {
                    LyricsScrollView(ktvStyle: true)
                }

                Spacer()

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
                            .font(.system(size: 46))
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
                .padding(.bottom, 20)
            }
        }
        .preferredColorScheme(.dark)
    }

    private var blurredCover: some View {
        Group {
            if let song = player.currentSong,
               let data = library.coverData(for: song),
               let image = UIImage(data: data) {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFill()
                    .ignoresSafeArea()
                    .blur(radius: 60)
                    .opacity(0.25)
            }
        }
    }

    private var coverView: some View {
        Group {
            if let song = player.currentSong,
               let data = library.coverData(for: song),
               let image = UIImage(data: data) {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFill()
            } else {
                Image(systemName: "music.note")
                    .font(.system(size: 48))
                    .foregroundStyle(.white.opacity(0.5))
                    .frame(width: 200, height: 200)
                    .background(Color.white.opacity(0.08))
            }
        }
        .frame(width: 200, height: 200)
        .clipShape(RoundedRectangle(cornerRadius: 14))
    }
}
