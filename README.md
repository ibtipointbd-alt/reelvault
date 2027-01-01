# ReelVault — Offline Video Gallery & File Manager

A clean, completely offline Flutter Android app built with the finalized **Tendra-inspired card UI**, starting with **zero demo data** (0 files, 0 MB).

## Features

- **Clean empty start:** No pre-loaded demo clutter; starts at 0 items / 0 MB.
- **File Manager categories:** All Files, Videos, Photos, Documents, Audio, ZIP & Archives, and Other.
- **Folder filters & custom folders:** Camera, DCIM, Downloads, Documents, Music, Archives, Favorites, plus custom offline folders.
- **Offline file import (`file_picker`):** Pick local files from device storage, auto-categorize by extension, deduplicate entries, and persist metadata offline (`shared_preferences`).
- **Actions & Notes sheet:** Favorite toggle, Add/Remove Queue, Rename, Move to Folder, Resume Progress slider (for Videos/Audio), and Timestamped Personal Notes.
- **Play & Task Queue:** Reorder items up/down, view total queued size, clear queue.
- **Scan & Vault Activity log:** Tap the top-right `Offline • X MB` pill to review recent offline operations.
- **Live Theme Customizer:** Forest Green, Wine Maroon, and Minimal Obsidian presets, Dark Mode toggle, and Corner Roundness slider (`8px–28px`).
- **JSON Backup & Restore:** Export and restore your local index, folders, notes, and theme settings completely offline.
- **Bundled HTML Preview:** Open `preview/reelvault-preview.html` in any browser to inspect the finalized UI design.
- **Flutter 3.50 ready:** Uses the standalone `material_ui` package (`^1.14.0`), `SharedPreferencesAsync`, and `flutter_lints` (`^6.0.0`).

## Build APK on GitHub Actions

1. Extract `reelvault-github-repo.zip` and push the contents of `reelvault/` to a GitHub repository with default branch `main`.
2. Open the **Actions** tab and wait for **Build Android APK** to finish (or trigger it manually via **Run workflow**).
3. Download the **`reelvault-release-apk`** artifact (`app-release.apk`).

> On the first run, the workflow automatically generates a matching `android/` scaffold via `flutter create` (without touching `lib/`, `test/`, or `pubspec.yaml`), sets the app label to **ReelVault**, and applies the bundled launcher icons from `assets/icon/`.

## Local Development

```bash
flutter create --project-name reelvault --org com.reelvault.app --platforms android --no-pub _android_tmp
cp -r _android_tmp/android ./android
rm -rf _android_tmp
python3 scripts/patch_android.py

flutter pub get
flutter analyze
flutter test
flutter build apk --release
```

## Project Structure

```text
reelvault/
├── .github/workflows/build-apk.yml
├── assets/icon/
├── lib/
│   ├── main.dart
│   ├── data/
│   │   ├── local_store.dart
│   │   └── vault_storage.dart
│   ├── models/file_item.dart
│   ├── screens/home_screen.dart
│   ├── theme/app_theme.dart
│   └── widgets/
│       ├── activity_sheet.dart
│       ├── file_actions_sheet.dart
│       ├── file_card.dart
│       └── text_prompt_dialog.dart
├── preview/reelvault-preview.html
├── scripts/patch_android.py
├── test/widget_test.dart
├── analysis_options.yaml
├── pubspec.yaml
└── README.md
```
