<div align="center">

# 🐒 MONKEY LEVEL

### Jump. Collect. Survive. Repeat.

**A colorful, precision-based 2D platformer where every jump counts.**

![Flutter](https://img.shields.io/badge/Flutter-02569B?logo=flutter&logoColor=white&style=for-the-badge)
![Dart](https://img.shields.io/badge/Dart-0175C2?logo=dart&logoColor=white&style=for-the-badge)
![Flame](https://img.shields.io/badge/Flame-FF6B35?style=for-the-badge)
![Android](https://img.shields.io/badge/Android-3DDC84?logo=android&logoColor=white&style=for-the-badge)
![Web](https://img.shields.io/badge/Web-24292F?style=for-the-badge)

[**🎮 Source Code**](https://github.com/cptWOLF01/Monkey-Level-2D) · [**📦 Releases**](https://github.com/cptWOLF01/Monkey-Level-2D/releases) · [**👨‍💻 Developer**](https://github.com/cptWOLF01)

<table>
  <tr>
    <td><img src="assets/screenshots/Monkey%20Level%20main%20menu.png" alt="Monkey Level main menu" width="450" /></td>
    <td><img src="assets/screenshots/Monkey%20Level%20platform%20gameplay%20with%20lava%20and%20traps.png" alt="Monkey Level platform gameplay" width="450" /></td>
  </tr>
</table>

</div>

---

## 🎮 About the Game

**Monkey Level** is a landscape-oriented, pixel-art platformer built with **Flutter, Dart, and Flame**. Explore imaginative worlds, navigate dangerous platforms, dodge traps, collect fruit, and reach the end of each stage.

The project includes a **50-level fruit-puzzle campaign**, character customization, themed world maps, and a compact **six-level sample mode** for quick testing.

> **Easy to start. Tricky to master.** Timing, precision, and patience are your best power-ups.

## ✨ Features

- 🕹️ **Precision platforming** — jump between platforms and time your movement.
- 🍒 **Fruit collection** — collect items scattered across the stages.
- 🌋 **Challenging hazards** — lava, moving obstacles, and deadly traps.
- 🗺️ **Themed world maps** — travel through distinctive environments and select stages.
- 🐵 **Character customization** — choose a monkey style, colors, and accessories.
- ⭐ **50-level campaign** — progress through a sizable collection of stages.
- 📱 **Android + browser development** — run the Flutter project on supported targets.

## 📸 Game Gallery

### 🗺️ Explore the Cursed Temple

<div align="center">
  <img src="assets/screenshots/cursed-temple-map.webp" alt="Cursed Temple level-selection map" width="950" />
</div>

### 🔥 Dodge Traps. Collect Fruit. Reach the Exit.

<div align="center">
  <img src="assets\screenshots\Monkey-Level-main-menu.png" alt="Monkey Level platform gameplay with lava and traps" width="950" />
</div>

### 🎨 Customize Your Monkey

<div align="center">
  <img src="assets\screenshots\Character-customization-showing-fur,-scarf-and-accessories.png" alt="Character customization showing fur, scarf and accessories" width="950" />
</div>

<details>
<summary><b>🗺️ View additional world-map inspiration / concept reference</b></summary>

<br>

The following image is included as a **world-map visual reference**, not as a screenshot of the playable Monkey Level build.

<div align="center">
  <img src="assets/screenshots/Cursed-Temple-level-selection-map.png" alt="World map design reference with numbered levels" width="750" />
</div>

</details>

## 🛠️ Tech Stack

| Technology | Purpose |
| :-- | :-- |
| **Flutter & Dart** | Cross-platform application and game UI |
| **Flame** | 2D game engine |
| **flame_audio** | Game audio integration |
| **flame_tiled** | Tiled map support |
| **Riverpod** | Application state management |
| **SharedPreferences** | Local preferences and progress storage |

## 🚀 Get Started

### Prerequisites

Install the [Flutter SDK](https://docs.flutter.dev/get-started/install) and an appropriate target environment (Chrome for web; Android SDK/device for Android).

```powershell
flutter doctor
```

### Clone and install dependencies

```powershell
git clone https://github.com/cptWOLF01/Monkey-Level-2D.git
cd Monkey-Level-2D
flutter pub get
```

### Play in Chrome

```powershell
flutter run -d chrome
```

### Play on Android / emulator

```powershell
flutter devices
flutter run
```

### Developer / sample modes

```powershell
# Unlock all 50 levels while testing
flutter run -d chrome --dart-define=UNLOCK_ALL=true

# Run the six-level sample
flutter run -d chrome --dart-define=SAMPLE=true
```

### Build for release

```powershell
# Android APK
flutter build apk --release

# Web bundle
flutter build web --release
```

For the project's existing web preview server:

```powershell
flutter build web --release --no-web-resources-cdn --dart-define=UNLOCK_ALL=true
node tool/serve.js
```

Then open `http://127.0.0.1:8137/`.

## 📁 Project Structure

```text
Monkey-Level-2D/
├── android/             # Android project
├── ios/                 # iOS project
├── web/                 # Web entry files
├── lib/                 # Game and UI Dart code
│   ├── main.dart
│   ├── lobby.dart
│   ├── room.dart
│   ├── trail.dart
│   ├── avatar.dart
│   └── art.dart
├── assets/
│   ├── audio/
│   ├── images/
│   ├── maps/
│   ├── sample/
│   └── screenshots/     # README gallery (add from companion ZIP)
├── test/
├── tool/
└── pubspec.yaml
```

## 🧪 Development Checks

```powershell
dart analyze
flutter test
```

## 📦 Download

Once an Android build is published as a GitHub Release, it will be available on the [**Releases page**](https://github.com/cptWOLF01/Monkey-Level-2D/releases). GitHub's 100 MB regular-file limit means large APKs are better attached to Releases rather than committed to the source repository.

## 👨‍💻 Developer

Created by **[Himanshu Mahire](https://github.com/cptWOLF01)**.

[GitHub](https://github.com/cptWOLF01) · [Portfolio](https://himanshu-mahire-arcade.vercel.app/) · [LinkedIn](https://www.linkedin.com/in/himanshu-mahire-376995363/)

---

<div align="center">
  <b>🐒 One more jump. One more level.</b>
  <p>If you like the project, consider giving it a ⭐!</p>
</div>
