# INCURSION: Rift Defense

A cinematic multiverse defense arcade game built with **pure Flutter & `CustomPainter`** — zero external game engines or heavy image assets required.

🎮 **Play in Browser (GitHub Pages):** https://zalwan.github.io/incursion-rift-defense/  
*(Enable **Settings → Pages → Source: GitHub Actions** once in the repository settings to activate auto-deploy.)*

Inspired by converging realities, crackling emerald arcane energy, and high-stakes rift incursions, **INCURSION: Rift Defense** puts you in command of the **World Heart**. Rotate your energy deflector shield, trigger **Perfect Parries** to bounce shards back into incoming waves, catch golden **Nexus Orbs**, and unleash the **Pulse Cannon** when energy hits 100%.

---

## Features

- **Procedural Cinematic Visuals (`CustomPainter`)**
  - Deep obsidian void with breathing emerald-vs-violet nebula gradients
  - Multi-layer twinkling starfield with warp-streak effect during Pulse Cannon
  - Outer Incursion Ring with procedural fractal rift cracks & ambient lightning bolts
  - Rotating arcane compass & metallic World Heart rings with diegetic integrity arcs
  - Additive luminous bloom (`BlendMode.plus`) for shockwaves, trails, and particle bursts
- **Synthesized Audio & Haptics (Zero Assets)**
  - Built-in Web Audio API synthesizer for deflect pings, parry chimes, chain zaps, Nexus shimmer, Pulse Cannon drop, and wave-up chords
  - Flutter `HapticFeedback` on mobile devices with an instant mute toggle (`M`)
- **Persistent High Score**
  - Best score automatically saved in `localStorage` on Web (with zero-dependency fallback on native platforms)
- **Responsive Arcade Gameplay**
  - **Deflect & Chain:** Deflected threats fly outward and smash into other incoming threats for bonus chain points
  - **Perfect Parry:** Center or fast-snap deflects trigger hitstop, camera shake, emerald shockwaves, and bonus Pulse Energy
  - **Pulse Cannon:** Fill energy to 100% and unleash a full-arena shockwave that vaporizes threats and stabilizes rifts
  - **Escalating Waves:** Introduces Shards, fast Plasma streaks, Violet Splitters, Armored Titans, and healing Golden Nexus Orbs
- **Cross-Platform Pure Flutter**
  - Runs on **Web, Android, iOS, and Desktop (Linux)** with zero third-party runtime dependencies

---

## Controls

| Action | Mouse / Touch | Keyboard |
| --- | --- | --- |
| Rotate Shield | Move cursor or drag anywhere | `←` / `→` or `A` / `D` |
| Fire Pulse Cannon (100%) | Tap the bottom energy bar | `Space` |
| Mute / Unmute Audio | Top-right speaker button | `M` |
| Pause / Resume | Top-right pause button | `P` or `Esc` |
| Quick Restart (Game Over) | Tap **Deploy Again** | `R` or `Space` |

---

## Getting Started

Make sure you have [Flutter](https://docs.flutter.dev/get-started/install) installed (built with Flutter 3.50 / Dart 3.14).

```bash
# Clone the repository
git clone https://github.com/zalwan/incursion-rift-defense.git
cd incursion-rift-defense

# Fetch dependencies
flutter pub get

# Run in Chrome (Web)
flutter run -d chrome

# Or build for Web release
flutter build web --release

# Run tests & analyzer
flutter analyze
flutter test
```

---

## Project Structure

```text
lib/
├── main.dart               # App entry point and dark obsidian theme
├── game/
│   ├── game_constants.dart # Color palette and normalized arena constants
│   ├── game_models.dart    # Threat, Particle, Shockwave, Lightning & Rift models
│   ├── game_engine.dart    # Pure Dart simulation loop, physics & wave escalation
│   └── game_painter.dart   # Layered procedural CustomPainter renderer
└── ui/
    └── game_page.dart      # Ticker-driven loop, input handling, HUD & overlays
test/
└── widget_test.dart        # Engine unit tests & menu widget test
```

---

## Contributing

Contributions, issues, and feature ideas are welcome! Feel free to fork the repository and open a pull request. Some fun areas to expand:
- Synthesized Web/Native sound effects & mute toggle
- Persistent local high-score leaderboard
- Additional boss wave encounters & ship/shield skins

---

## License

This project is open source and licensed under the [MIT License](LICENSE).

*Original fan-inspired sci-fi concept. Contains no copyrighted characters, logos, or trademarks.*
