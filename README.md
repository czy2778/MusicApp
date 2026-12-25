# 音乐 MusicApp

自用的 SwiftUI 本地音乐播放器（iOS 16+，企业签名分发，不上架 App Store）。

## 功能

- **曲库**：fileImporter 导入 mp3/m4a/flac/wav（拷贝到 Application Support/Music/），AVURLAsset 读标题/歌手/专辑/内嵌封面/时长；搜索过滤、左滑删除；「匹配信息」按钮把歌名+歌手 POST 到 `{服务器}/api/match`，用返回的 coverUrl/lrc 补全封面和歌词，每首显示状态角标（已补全/查询中/未找到）
- **播放**：AVPlayer 内核，上一首/下一首/进度拖动/播放暂停，队列 = 曲库顺序；LRC 解析（[mm:ss.xx]）+ 二分查找当前行
- **播放页**：大封面 + 模糊封面背景、歌词逐行滚动（当前行高亮放大自动居中）、进度条、AirPlay 路由按钮（AVRoutePickerView）
- **KTV 模式**：黑底/重度模糊封面 + 全屏大字歌词，当前行红-橙渐变放大（逐字染色留有 TODO 接口）
- **K歌模式**：AVAudioEngine input tap 录人声写 m4a，伴奏由播放器 AVPlayer 播放；录完可回放（人声 + 伴奏两个 AVPlayer 叠加）、可删除
- **投屏**：AVRoutePickerView 调出系统路由选择器（AirPlay 到电视/带屏音箱）
- **设置**：服务器地址可改（默认 https://gaychou.top）、清空曲库、关于

## 存储结构

- `Application Support/Music/`：音频文件
- `Application Support/Music/Covers/`：封面图片（封面存磁盘）
- `Application Support/Music/Karaoke/`：K歌录音
- `UserDefaults`：歌曲列表 JSON（键 `MusicApp.Songs`）、K歌录音列表、服务器地址

## 目录结构

```
project.yml                    # XcodeGen 工程描述
.github/workflows/ios.yml      # CI：xcodegen + xcodebuild 出未签名 ipa
MusicApp/
  MusicAppApp.swift            # App 入口 + TabView（曲库 / K歌 / 设置）
  PlayerModel.swift            # 播放内核（AVPlayer + LRC 当前行）
  Models/
    Song.swift                 # Song / LyricLine / LRCParser / MusicStorage
    LibraryModel.swift         # 曲库存储、导入、在线匹配
    KaraokeModel.swift         # K歌录音与回放
  Views/
    LibraryView.swift          # 曲库列表
    NowPlayingView.swift       # 播放页
    KTVView.swift              # KTV 模式
    KaraokeView.swift          # K歌模式
    LyricsScrollView.swift     # 歌词滚动组件
    RoutePickerButton.swift    # AirPlay 路由按钮
    SettingsView.swift         # 设置
```

## 构建

### 本地（macOS）

```bash
brew install xcodegen
cd MusicApp
xcodegen generate
open MusicApp.xcodeproj   # Xcode 里选真机/模拟器运行
```

命令行出未签名包：

```bash
xcodebuild -project MusicApp.xcodeproj -scheme MusicApp -configuration Release \
  -sdk iphoneos -destination 'generic/platform=iOS' \
  CODE_SIGNING_ALLOWED=NO CODE_SIGN_IDENTITY="" \
  archive -archivePath build/MusicApp.xcarchive
```

### CI

推送到 GitHub 后 Actions 自动构建（macos-14 runner）：xcodegen generate → xcodebuild archive（不签名）→ Payload/*.ipa → 上传 artifact `MusicApp-ipa`。

## 说明

- 纯系统 API，无第三方依赖；本地存储，不上架。
- 麦克风权限描述：用于K歌模式录制人声（NSMicrophoneUsageDescription）。
