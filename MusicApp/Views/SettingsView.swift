import SwiftUI

struct SettingsView: View {
    @EnvironmentObject private var library: LibraryModel
    @AppStorage("MusicApp.ServerURL") private var serverURL = "https://gaychou.top"
    @State private var showClearConfirm = false

    var body: some View {
        NavigationStack {
            Form {
                Section("服务器") {
                    TextField("服务器地址", text: $serverURL)
                        .keyboardType(.URL)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                    Text("匹配信息接口：\(serverURL)/api/match")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Section("数据") {
                    Button("清空曲库", role: .destructive) {
                        showClearConfirm = true
                    }
                }

                Section("关于") {
                    LabeledContent("应用", value: "音乐 MusicApp")
                    LabeledContent("版本", value: "1.0.0")
                    Text("纯本地曲库的 SwiftUI 音乐播放器，支持歌词/封面在线匹配、KTV 与 K歌录音，仅供个人使用。")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            .navigationTitle("设置")
            .confirmationDialog("确定清空曲库吗？所有歌曲文件和封面都会被删除（K歌录音保留）。",
                                isPresented: $showClearConfirm,
                                titleVisibility: .visible) {
                Button("清空曲库", role: .destructive) {
                    library.clearAll()
                }
            }
        }
    }
}
