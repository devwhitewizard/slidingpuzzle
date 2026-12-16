# Sliding Puzzle

A polished wooden-style **3x3 Sliding Puzzle (8-puzzle)** built with Flutter and Dart. The app runs on **Android** and **Web** from a single shared codebase.

## Overview

Players slide numbered wooden tiles into the empty space until the board matches the target pattern. The app features a warm wooden visual theme, smooth tile animations, move/time tracking, and optional sound effects.

## Features

- **3x3 sliding puzzle gameplay** (8 numbered tiles + 1 empty space)
- **Valid-move only logic** (horizontal/vertical adjacent moves)
- **Smooth tile sliding animations**
- **Move counter** and **game timer**
- **Start Game** and **Restart** controls
- **Difficulty selector** (3x3, extensible for future sizes)
- **Target pattern preview** shown alongside the active board
- **Sound toggle (ON/OFF)**
  - Subtle tile-move sound
  - Completion sound when solved
  - Graceful handling when audio is unavailable
- **Solvable shuffle algorithm** (shuffles by valid moves from the solved state)
- **Completion dialog** with move/time summary
- **Responsive layout** for phones, tablets, desktop browsers, and mobile browsers

## Tech Stack

- **Flutter** / **Dart**
- **State management:** `provider` + `ChangeNotifier`
- **Audio:** `audioplayers`

## Project Structure

```text
lib/
  main.dart
  models/
    puzzle_model.dart
  screens/
    home_screen.dart
    game_screen.dart
  widgets/
    puzzle_board.dart
    puzzle_tile.dart
    target_pattern.dart
    game_controls.dart
    game_stats.dart
  services/
    puzzle_service.dart
    sound_service.dart

assets/
  sounds/
    move.wav
    complete.wav

test/
  puzzle_service_test.dart
  widget_test.dart
```

## Getting Started

### Prerequisites

- [Flutter SDK](https://docs.flutter.dev/get-started/install) (stable)
- Dart SDK included with Flutter
- For Android builds: Android Studio / Android SDK
- For web: Chrome (or another supported browser)

### Install dependencies

```bash
flutter pub get
```

### Run the app

**Web (Chrome):**

```bash
flutter run -d chrome
```

**Android (device/emulator):**

```bash
flutter run
```

## Build

### Android APK (release)

```bash
flutter build apk --release
```

Optional (split APKs by ABI):

```bash
flutter build apk --release --split-per-abi
```

### Web (release)

```bash
flutter build web
```

## Testing & Analysis

Run static analysis:

```bash
flutter analyze
```

Run automated tests:

```bash
flutter test
```

The test suite covers:
- Valid tile movements
- Invalid tile movements
- Empty-space detection
- Solved-state detection
- Shuffle validity/permutation
- Shuffle solvability (and unsolvable detection)
- Move counter/reset behavior

## Screenshots

Screenshots are stored in `docs/screenshots/`.

- Home screen: `docs/screenshots/home.png`
- Gameplay screen: `docs/screenshots/gameplay.png`
- Solved/completion dialog: *(add screenshot)*
- Mobile layout: *(add screenshot)*
- Desktop/web layout: *(add screenshot)*

## Notes

- The shuffle is generated from valid moves to guarantee solvability.
- Sound assets are bundled locally in `assets/sounds/`.
- The project keeps puzzle logic separate from UI for maintainability and testing.

## License

No `LICENSE` file is currently included in this repository. Add a license before public distribution (for example, MIT) after confirming you have the rights to all included code and assets.
