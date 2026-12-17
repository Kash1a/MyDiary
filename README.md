# My Diary

[![Flutter](https://img.shields.io/badge/Flutter-3.x-02569B?logo=flutter&logoColor=white)](https://flutter.dev)
[![Platform](https://img.shields.io/badge/Platform-Android%20%7C%20Web%20(PWA)-3DDC84?logo=android&logoColor=white)](https://github.com/Kash1a/MyDiary/releases)
[![Live PWA](https://img.shields.io/badge/Live-PWA%20Demo-4A90E2?logo=googlechrome&logoColor=white)](https://kash1a.github.io/MyDiary/)
[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](#license)

A local-first personal journaling application built with Flutter for **Android** and **Web (PWA)**. Designed around privacy, speed, and visual customization, **My Diary** keeps all notebooks, entries, media, and preferences stored locally on your device—with no accounts, no cloud lock-in, and no tracking.

---

## Table of Contents

- [Download & Live Demo](#download--live-demo)
- [Features](#features)
- [Screenshots](#screenshots)
- [Architecture & Tech Stack](#architecture--tech-stack)
- [Project Structure](#project-structure)
- [Getting Started](#getting-started)
- [Building for Production](#building-for-production)
- [Platform Differences & Known Limitations](#platform-differences--known-limitations)
- [Roadmap](#roadmap)
- [Privacy](#privacy)
- [Contributing](#contributing)
- [License](#license)

---

## Download & Live Demo

| Platform | Access | Notes |
| :--- | :--- | :--- |
| **Android (APK)** | [Download Latest Release](https://github.com/Kash1a/MyDiary/releases) | Full native experience with SQLite storage, PIN/biometric lock, GPS context, and Home Screen Widget. |
| **Web (PWA)** | [Open Live App](https://kash1a.github.io/MyDiary/) | Installable Progressive Web App (`standalone` mode). Add to your home screen from Chrome, Edge, or Safari. |

---

## Features

### Notebooks & Chronological Timeline
- Organize entries into multiple independent notebooks and switch between them seamlessly from the navigation sheet.
- Long-press any notebook to rename or delete it, with confirmation dialogs and built-in protection preventing deletion of the last remaining notebook.
- Smooth, reactive timeline view that updates immediately after creating, editing, or deleting entries.

### Rich Diary Composer & Reader
- Dedicated sheet-based composer and distraction-free reader views.
- Capture titles, structured body content, mood, weather, detailed location, custom tags, and photos.
- Optional GPS-based auto-weather and detailed address lookup configurable in Settings.
- Automatic draft handling and photo overview gallery for browsing attached memories.

### Interactive Calendar & Full-Text Search
- Monthly calendar view highlighting the current date, selected date, and days containing entries.
- Fast full-text search across all notebooks with synchronized tag filtering.
- Direct tag and history management inside Search:
  - Long-press any tag chip to rename or remove it across all matching entries.
  - Long-press a recent search entry to delete it, or clear all search history in one action.

### Themes & Visual Customization
- Switch between built-in **Sky** and **Coral** themes, or create a custom accent palette using the HSL color picker with presets and live preview.
- Full **Light Mode** and **Dark Mode** support across every screen and sheet.
- Customize the timeline backdrop with theme-matched solids, soft pastels, 4 preset gradients, a custom dual-color gradient editor, or a photo from your device gallery.
- Built-in **Reduced Motion** accessibility toggle.

### Native Android Home Screen Widget
- Native Kotlin `AppWidgetProvider` displaying the active notebook name, current date, entry count, and a quick **+ New Entry** shortcut.
- Dynamically synchronizes colors with your active theme—including custom HSL themes—and Dark Mode state.

### Web & Progressive Web App (PWA) Support
- Installable `standalone` web app with custom icons, theme metadata, and responsive layout.
- Persistent browser storage (`WebDiaryStore` backed by `SharedPreferences`) so notebooks, entries, tags, and search history survive page reloads.
- Platform-safe conditional I/O (`lib/platform/`) and graceful no-op guards for mobile-only native plugins.

### Security, Backup & Localization
- Local PIN and biometric lock support via `local_auth` on mobile.
- User profile customization (display name, avatar, banner) and local backup/export utilities.
- Multi-language architecture powered by Flutter `l10n` (`.arb` localization files).

---

## Architecture & Tech Stack

| Layer | Technology |
| :--- | :--- |
| **Framework** | Flutter & Dart |
| **State Management** | `provider` |
| **Android Storage** | SQLite / Drift (`sqlite3`, `sqlite3_flutter_libs`) |
| **Web Storage** | `WebDiaryStore` (JSON persistence via `SharedPreferences`) |
| **Authentication** | `local_auth` (PIN / Biometrics on mobile) |
| **Location Services** | `geolocator` |
| **Localization** | Flutter `gen-l10n` / ARB |
| **Android Widget** | Native Kotlin (`AppWidgetProvider`) & XML layouts |

---

## Project Structure

```text
MyDiary/
├── android/                  # Android native project & AppWidget
│   └── app/src/main/         # DiaryWidgetProvider.kt, widget XML layouts
├── lib/
│   ├── l10n/                 # ARB translation files & generated localizations
│   ├── models/               # Core domain models (entries, blocks, topics, profile)
│   ├── platform/             # Conditional IO/Web bridge implementations
│   ├── screens/              # Timeline, calendar, search, editor, viewer, settings
│   ├── services/             # Database, WebDiaryStore, search, backup, widget sync
│   ├── theme/                # Theme definitions, HSL picker, background styling
│   └── widgets/              # Reusable UI components & PWA UX bridges
├── web/                      # PWA manifest, icons, service worker, index.html
├── test/                     # Unit and widget test suite
└── pubspec.yaml              # Dependencies and project configuration
```

---

## Getting Started

### Prerequisites
- [Flutter SDK](https://docs.flutter.dev/get-started/install) (Dart included)
- Android Studio / Android SDK (required for Android builds and emulators)
- Chrome or Edge (for local Web/PWA testing)

### Installation & Local Run

```bash
git clone [https://github.com/Kash1a/MyDiary.git](https://github.com/Kash1a/MyDiary.git)
cd MyDiary
flutter pub get
flutter gen-l10n
```

Run on a connected Android device or emulator:
```bash
flutter run
```

Run on Web (Chrome):
```bash
flutter run -d chrome
```

### Static Analysis & Tests

```bash
flutter analyze
flutter test
```

---

## Building for Production

### Android Release APK

Create a local signing configuration at `android/key.properties` (excluded from Git) referencing your keystore:

```properties
storePassword=your-store-password
keyPassword=your-key-password
keyAlias=your-key-alias
storeFile=/path/to/your-release-key.jks
```

Then build the release APK:

```bash
flutter build apk --release
```

Output location: `build/app/outputs/flutter-apk/app-release.apk`

### Web / PWA Bundle

Build the static bundle for GitHub Pages (adjust `--base-href` to `/` if deploying to a root domain):

```bash
flutter build web --release --base-href "/MyDiary/"
```

Output location: `build/web/`

---

## Platform Differences & Known Limitations

- **Storage Engine:** Android uses a local SQLite database; Web uses browser `SharedPreferences` (`WebDiaryStore`), which is bound to the browser profile and subject to browser storage quotas.
- **Native-Only Features:** The Home Screen Widget (`AppWidgetProvider`), biometric/PIN hardware lock (`local_auth`), and background GPS context are Android-only and safely disabled on Web.
- **iOS PWA Installation:** On iOS Safari, PWAs must be installed manually via **Share → Add to Home Screen**.

---

## Roadmap

- [ ] Encrypted local backup export/import across Android and Web
- [ ] Additional localization packs and community translations
- [ ] Optional entry bookmarks and rich media blocks
- [ ] iOS native build support

---

## Privacy

All diary entries, notebooks, tags, images, and app settings remain strictly on your device or browser. Location permissions are only requested if you explicitly enable GPS-based weather or detailed address features on Android.

---

## Contributing

Contributions, bug reports, and feature suggestions are welcome:

1. Fork the repository.
2. Create a feature branch (`git checkout -b feat/your-feature`).
3. Ensure `flutter analyze` and `flutter test` pass.
4. Open a Pull Request with a clear summary of your changes.

---
