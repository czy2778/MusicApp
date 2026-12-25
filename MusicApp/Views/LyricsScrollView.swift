import SwiftUI

/// 逐行滚动的歌词：当前行高亮放大，ScrollViewReader 自动居中。
/// ktvStyle = true 时为 KTV 大字 + 红-橙渐变前景。
struct LyricsScrollView: View {
    @EnvironmentObject private var player: PlayerModel
    let ktvStyle: Bool

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(spacing: ktvStyle ? 28 : 18) {
                    // 上下留白，让当前行能滚到中间
                    Color.clear.frame(height: 120).id(-1)

                    ForEach(Array(player.lyrics.enumerated()), id: \.offset) { index, line in
                        lyricText(index: index, line: line)
                            .id(index)
                    }

                    Color.clear.frame(height: 160).id(player.lyrics.count)
                }
            }
            .onChange(of: player.currentLine) { newValue in
                withAnimation(.easeInOut(duration: 0.35)) {
                    proxy.scrollTo(max(-1, newValue), anchor: .center)
                }
            }
        }
    }

    @ViewBuilder
    private func lyricText(index: Int, line: LyricLine) -> some View {
        let isCurrent = index == player.currentLine

        if ktvStyle {
            Text(line.text)
                .font(.system(size: 26, weight: .bold))
                .multilineTextAlignment(.center)
                .foregroundStyle(isCurrent
                    ? AnyShapeStyle(LinearGradient(colors: [.red, .orange],
                                                   startPoint: .leading,
                                                   endPoint: .trailing))
                    : AnyShapeStyle(Color.white.opacity(0.4)))
                .scaleEffect(isCurrent ? 1.15 : 1.0)
                .animation(.easeInOut(duration: 0.25), value: isCurrent)
                .padding(.horizontal, 24)
                // TODO: KTV 逐字染色 —— 预留接口：
                // func characterProgress(line: Int, character: Int, currentTime: Double) -> Double
                // 按逐字时间戳（逐字 LRC / krc）对每个字做渐变遮罩填充。
        } else {
            Text(line.text)
                .font(.system(size: isCurrent ? 20 : 17,
                              weight: isCurrent ? .bold : .regular))
                .foregroundStyle(isCurrent ? Color.white : Color.white.opacity(0.55))
                .multilineTextAlignment(.center)
                .animation(.easeInOut(duration: 0.25), value: isCurrent)
                .padding(.horizontal, 24)
        }
    }
}
