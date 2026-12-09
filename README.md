# Ledger

A simple, fully offline household income and expense tracker in Sri Lankan Rupees (`LKR`), built with Flutter and Material 3.

## Features

- **Multiple homes**: Track expenses across multiple households with a configurable default home.
- **People & "All"**: Assign expenses to a specific person or to **All (Everyone)** without splitting amounts.
- **Categories & sub-categories**: Organize spending into main categories and sub-categories, with optional per-category text notes.
- **Monthly summary & filters**: View Net Balance, Income, Expenses, category breakdown bars, and entries filtered by home and person.
- **Excel export with native charts**: Export any date range to `.xlsx` (`Downloads/Ledger/Ledger_<from>_to_<to>.xlsx`) containing `Entries`, `Summary`, and `Charts` worksheets.
- **Light, Dark & System themes**: Switch themes anytime in Settings.
- **100% offline**: Works completely without internet access; no accounts or cloud sync.

## Tech Stack

- **Framework**: Flutter (Material 3, bundled `Open Sans`, `Outfit`, and `Geist Mono` fonts)
- **State Management**: Riverpod (`flutter_riverpod`)
- **Database**: Drift (`drift`, `drift_flutter`, `sqlite3_flutter_libs`) — local SQLite
- **Navigation**: GoRouter (`go_router`)
- **Excel & Charts**: `syncfusion_flutter_xlsio` + `syncfusion_officechart` (see [License](#license))

## Install the Android APK

1. Download [`apk/Ledger.apk`](apk/Ledger.apk) (`60.42 MB` / `63,359,291 bytes`).
2. On your Android device (Android 7.0 / API 24+), enable **Install unknown apps** for your browser or file manager when prompted.
3. Open `Ledger.apk` and tap **Install**.

**SHA-256 Checksum (`apk/Ledger.apk`):**

```text
476bcf76d909d277efc18df58389d14a953d3d067e4f852a469e1c20890b9768
```

## Build from Source

Prerequisites: Flutter SDK (stable, Dart 3) and Android SDK.

```bash
flutter pub get
dart run build_runner build --delete-conflicting-outputs
flutter run
```

To build a release APK:

```bash
flutter build apk --release
```

*(Optional release signing: place a `key.properties` file in `android/` pointing to your `.jks` keystore; if omitted, Gradle falls back to debug signing so local builds still succeed.)*

## Project Structure

```text
lib/
├── app.dart                     # Root MaterialApp.router and theme wiring
├── main.dart                    # Entry point (portrait lock & edge-to-edge on Android)
├── core/
│   ├── app_identity.dart        # Brand, database, and export identity constants
│   ├── db/                      # Drift schema, converters, indexes & repositories
│   ├── router/                  # GoRouter shell & edit-entry routes
│   ├── theme/                   # Material 3 colors, typography & design tokens
│   ├── utils/                   # LKR formatting/parsing, date helpers & icons
│   └── widgets/                 # Reusable UI components
└── features/
    ├── add_entry/               # Add & Edit Expense/Income screen
    ├── summary/                 # Monthly summary, filters & category breakdown
    ├── settings/                # Theme, Homes, People, Categories & Note settings
    └── export/                  # Excel workbook builder & device export
```

## Privacy

All data stays strictly on your device in a local SQLite database. The Android manifest declares no `INTERNET` permission, collects no analytics or telemetry, and requires no accounts.

## License

This repository is licensed under the **[MIT License](LICENSE)** *(placeholder — add your chosen `LICENSE` file before publishing)*.

Note: Excel export uses `syncfusion_flutter_xlsio` and `syncfusion_officechart`, which are subject to Syncfusion's Commercial or free Community License terms.
