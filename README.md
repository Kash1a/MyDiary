[README.md](https://github.com/user-attachments/files/36506878/README.md)
# My Diary

A personal journaling app built with Flutter, designed for local-first privacy, smooth everyday writing, and flexible visual customization on Android and the Web (PWA).

## Download & Live Demo

- **Android APK:** Download the latest release from [GitHub Releases](https://github.com/Kash1a/MyDiary/releases).
- **Web / PWA:** Open `https://kash1a.github.io/MyDiary/` in your browser and install it to your home screen for a standalone app experience.

## Features

### Notebooks & Timeline
- Organize entries across multiple notebooks and switch between them from the menu sheet.
- Long-press any notebook to rename or delete it (includes confirmation and protects the last remaining notebook from deletion).
- Browse entries in a clean chronological timeline with instant updates after creating, editing, or deleting entries.

### Rich Diary Entries
- Create and read entries in dedicated composer and reader sheets.
- Record titles, full body text, mood, weather, detailed location, tags, and photos.
- Optional GPS-based auto-weather and detailed address toggles in Settings.

### Calendar & Search
- Interactive monthly calendar that highlights the current day, selected date, and dates containing entries.
- Full-text search across all notebooks with synchronized tag filtering.
- Manage tags and history directly in Search:
  - Long-press a tag chip to rename or delete it across matching entries.
  - Long-press a recent search item to remove it, or clear all search history at once.

### Themes & Customization
- Switch between built-in **Sky** and **Coral** themes or craft a custom accent color using the HSL color picker with presets and live preview.
- Toggle Light Mode and Dark Mode across the app.
- Customize the timeline background with theme-matched colors, soft colors, 4 preset gradients, a custom dual-color gradient editor, or a photo from your gallery.
- Accessibility toggle for reduced motion.

### Android Home Screen Widget
- Native Android widget displaying your active notebook name, current date, entry count, and a quick **+ New Entry** shortcut.
- Dynamically syncs colors with your active theme (including custom HSL themes) and Dark Mode.

### Web & PWA Support
- Installable Progressive Web App (`standalone` display mode) with responsive browser storage (`WebDiaryStore` via `SharedPreferences`) so entries persist across page reloads.
- Platform-safe abstractions for file I/O and mobile-only native plugins.

### Security & Localization
- Local-first storage so diary entries stay on your device.
- PIN lock protection (`local_auth`), profile settings, and backup support.
- Multi-language interface configured via Flutter `.arb` localization files.

## Tech Stack

- **Framework:** Flutter & Dart
- **State Management:** `provider`
- **Local Database & Storage:** SQLite (`sqlite3`, `sqlite3_flutter_libs`) on Android; `SharedPreferences` (`WebDiaryStore`) on Web
- **Authentication:** `local_auth`
- **Location:** `geolocator`
- **Localization:** Flutter `l10n` / ARB code generation
- **Android Widget:** Native Kotlin (`AppWidgetProvider`) & XML layouts

## Getting Started

### Prerequisites
- Flutter SDK (with Dart)
- Android Studio / Android SDK (for Android builds and emulator testing)

### Setup & Run

```bash
git clone [https://github.com/Kash1a/MyDiary.git](https://github.com/Kash1a/MyDiary.git)
cd MyDiary
flutter pub get
flutter gen-l10n
flutter run
```

### Run Tests

```bash
flutter analyze
flutter test
```

## Building for Release

### Android APK
Create a local signing config file at `android/key.properties` (excluded from Git) pointing to your own keystore, then run:

```bash
flutter build apk --release
```

The output APK will be generated at `build/app/outputs/flutter-apk/app-release.apk`.

### Web / PWA

```bash
flutter build web --release --base-href "/MyDiary/"
```

The static PWA bundle will be generated in `build/web/`.

## Project Structure

```text
MyDiary/
├── android/                # Android platform files & native AppWidget
│   └── app/src/main/       # DiaryWidgetProvider.kt, widget XML layouts
├── lib/
│   ├── l10n/               # ARB translation files & generated AppLocalizations
│   ├── models/             # Data models (diary entries, blocks, topics, profile)
│   ├── platform/           # Conditional IO/Web bridges
│   ├── screens/            # Timeline, calendar, search, editor, viewer, settings
│   ├── services/           # SQLite/Web storage, search, backup, widget sync
│   ├── theme/              # App themes, custom colors, and background styling
│   └── widgets/            # Reusable UI components and PWA bridges
├── web/                    # PWA manifest, icons, and web entry point
├── test/                   # Unit and widget tests
└── pubspec.yaml            # Dependencies and app metadata
```

## Privacy

All diary content, notebooks, tags, and preferences are stored locally on your device or browser. Location access is only used when you enable GPS-based weather or detailed address features on mobile.
