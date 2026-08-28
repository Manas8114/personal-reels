# 📱 Personal Reels — Offline Media Viewer with Tagging

> An Instagram Reels–style offline mobile media viewer built with Flutter. Index local photos and videos from your device or connected external storage (USB OTG / SD Cards), organize them with custom tags, and enjoy a full-screen vertical swipeable feed with zero cloud dependencies.

---

## 🌟 Key Features

- **🎬 Full-Screen Reels Playback**: Vertical swipeable `PageView` with snapping transitions between photos and videos.
- **📸🎥 Media Type Filters**: One-tap toggle between **All Media**, **Photos Only**, and **Videos Only**.
- **🔲 Dual View Modes**: Seamlessly switch between the **Reels Feed** and a **3-Column Gallery Grid** (tap any thumbnail in grid to jump straight into the full-screen reel).
- **📁 External Storage & Custom Folder Support**: Read from default Android gallery or pick a custom folder (e.g. connected USB drives or SD cards) with recursive sub-folder scanning and differential re-indexing.
- **🏷️ Multi-Tag Filtering & Organization**: Assign default (`#favorite`, `#important`, `#work`, `#study`) or custom tags. Filter the feed by one or multiple tags simultaneously.
- **⏩ Auto-Advance & Speed Control**:
  - **Auto-Advance Mode**: Automatically advances to the next reel when the video finishes (hands-free watching).
  - **Loop Mode**: Infinitely loops the current video.
  - **Speed Selector**: Cycle between `0.5x`, `1.0x`, `1.25x`, `1.5x`, and `2.0x` playback speeds.
- **🗑️ Dual Delete Modes**: Remove items from the feed index only OR permanently delete the physical file from the storage drive.
- **💖 Interactive Sensory Polish**:
  - Double-tap anywhere to like with an animated heart pop.
  - Interactive video timeline scrubber (`mm:ss / mm:ss`) and mute toggle.
  - Subtle haptic feedback on likes, tags, and mode switches.
  - Media info dialog displaying file size, dimensions, resolution, date, and storage path.
- **🔒 100% Offline & Private**: Zero network calls, zero analytics, zero cloud storage. Everything runs locally on-device.

---

## 🏗️ Architecture & Codebase Design

The application follows a clean, 4-layer architecture:

```
┌─────────────────────────────────────────────────────────────┐
│                    Layer 4: UI & Tagging                    │
│   (FeedScreen, GridView, TagBottomSheet, Filter Bar)        │
├─────────────────────────────────────────────────────────────┤
│                    Layer 3: Playback Layer                  │
│   (VideoFeedItem, PhotoFeedItem, State Management)          │
├─────────────────────────────────────────────────────────────┤
│                Layer 2: Feed Generation (Repo)              │
│   (MediaRepository - SQLite Pagination & Lazy Loading)      │
├─────────────────────────────────────────────────────────────┤
│                Layer 1: Media Indexing Layer                │
│   (MediaScannerService, photo_manager, Background Isolate)  │
└─────────────────────────────────────────────────────────────┘
```

### 1. Media Indexing Layer (`lib/services/media_scanner_service.dart`)
- **Device Gallery**: Scans system media albums via `photo_manager` in a background `Isolate` (`compute`) so the main thread never freezes even on 10,000+ files.
- **Custom Folder / External Drive**: Recursively scans directories for supported image formats (`.jpg`, `.jpeg`, `.png`, `.webp`, `.heic`, `.bmp`, `.gif`) and video formats (`.mp4`, `.mov`, `.mkv`, `.avi`, `.webm`, `.3gp`, `.m4v`).
- **Thumbnail Caching**: Automatically creates and persists lightweight thumbnails to disk (`path_provider`) so media loads instantly without re-generating on every launch.
- **Differential Sync**: Detects and indexes only newly added files and cleans up references to deleted files.

### 2. Feed Generation Layer (`lib/repositories/media_repository.dart`)
- A pure Dart repository layer that abstracts database operations with **zero UI dependencies**.
- Uses `sqflite` with indexed queries (`CREATE INDEX idx_timestamp`) to fetch media incrementally (12 items per batch) with lazy loading/pagination.
- Handles multi-tag filters (`tags LIKE '%tag%'`), media type filters (`type = 0` / `type = 1`), and random shuffle mode (`ORDER BY RANDOM()`).

### 3. Playback & State Layer (`lib/providers/media_providers.dart`, `lib/widgets/`)
- Powered by `flutter_riverpod` (`MediaFeedNotifier`).
- **Smart Video Memory Management**: Initializes `VideoPlayerController` for the active page and immediately disposes controllers when scrolled out of view to prevent memory leaks and out-of-memory crashes.
- **Photos**: Uses `InteractiveViewer` to allow smooth multi-touch pinch-to-zoom.

### 4. Tagging & Interaction Layer (`lib/widgets/tag_bottom_sheet.dart`, `lib/screens/feed_screen.dart`)
- Instant SQLite updates when tags are added/removed.
- Interactive side action bar on reels (Like, Tag count & editor, Media Info, and Delete).

---

## 📂 Project Structure

```text
personal_reels/
├── android/                        # Android platform configuration and permissions
├── ios/                            # iOS platform configuration
├── lib/
│   ├── models/
│   │   └── media_item.dart         # MediaItem domain model & MediaType enum
│   ├── providers/
│   │   └── media_providers.dart    # Riverpod state notifiers, feed providers & filters
│   ├── repositories/
│   │   └── media_repository.dart   # Pure SQLite queries (pagination, tagging, deletion)
│   ├── screens/
│   │   └── feed_screen.dart        # Main UI: Reels PageView, Grid View, AppBar & Actions
│   ├── services/
│   │   ├── database_helper.dart    # SQLite schema initialization and connection management
│   │   └── media_scanner_service.dart # Background isolate scanning & thumbnail generation
│   ├── widgets/
│   │   ├── photo_feed_item.dart    # Full-screen photo viewer with pinch-to-zoom
│   │   ├── tag_bottom_sheet.dart   # Tag management bottom sheet
│   │   └── video_feed_item.dart    # Video player with speed control, timeline scrubber & auto-advance
│   └── main.dart                   # Application entry point with ProviderScope & dark theme
├── pubspec.yaml                    # Dependencies and Flutter configuration
└── README.md                       # Project documentation
```

---

## 🗄️ Database Schema

The local SQLite table (`media_items`) is structured as follows:

| Column | Type | Description |
| :--- | :--- | :--- |
| `id` | `TEXT PRIMARY KEY` | Unique identifier (asset ID or path hash) |
| `path` | `TEXT NOT NULL` | Absolute file path on device / external drive |
| `type` | `INTEGER NOT NULL` | `0` = Photo, `1` = Video |
| `timestamp` | `INTEGER NOT NULL` | Creation/modification timestamp in milliseconds |
| `duration` | `INTEGER` | Video duration in milliseconds (nullable) |
| `thumbnail_path` | `TEXT` | Absolute path to cached thumbnail image |
| `tags` | `TEXT NOT NULL` | Comma-separated tags (e.g. `favorite,work,study`) |

---

## 🚀 Getting Started

### Prerequisites
- [Flutter SDK](https://docs.flutter.dev/get-started/install) (3.11.0 or newer recommended)
- Android SDK (API Level 21+) / Java 17

### Installation & Run

1. **Clone the repository**:
   ```bash
   git clone https://github.com/your-username/personal-reels.git
   cd personal-reels
   ```

2. **Install dependencies**:
   ```bash
   flutter pub get
   ```

3. **Run on a connected device/emulator**:
   ```bash
   flutter run
   ```

4. **Build Release APK**:
   ```bash
   flutter build apk --release
   ```
   The compiled APK will be generated at:
   `build/app/outputs/flutter-apk/app-release.apk`

---

## 📱 Permissions Used

Configured in `android/app/src/main/AndroidManifest.xml` and `ios/Runner/Info.plist`:

| Permission | Purpose |
| :--- | :--- |
| `READ_EXTERNAL_STORAGE` | Required on Android 12 and below for reading local media files |
| `READ_MEDIA_IMAGES` | Required on Android 13+ to access photos |
| `READ_MEDIA_VIDEO` | Required on Android 13+ to access videos |
| `ACCESS_MEDIA_LOCATION` | Required to read media metadata correctly |
| `NSPhotoLibraryUsageDescription` | Required on iOS for photo library access |

---

## 🛠️ Tech Stack

- **Framework**: [Flutter](https://flutter.dev) (Dart)
- **State Management**: [Riverpod](https://riverpod.dev) (`flutter_riverpod`)
- **Local Database**: [SQFlite](https://pub.dev/packages/sqflite)
- **Media Access**: [photo_manager](https://pub.dev/packages/photo_manager) & [file_picker](https://pub.dev/packages/file_picker)
- **Video Playback**: [video_player](https://pub.dev/packages/video_player)
- **Storage / Persistence**: [path_provider](https://pub.dev/packages/path_provider) & [shared_preferences](https://pub.dev/packages/shared_preferences)

---

## 📄 License

This project is open source and available under the [MIT License](LICENSE).
