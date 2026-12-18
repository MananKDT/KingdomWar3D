# KingdomWar3D

A small, original 3D village-building strategy prototype made with Godot 4. It uses procedural primitive meshes, so no external art assets are required for the starter build.

## Prototype controls
- Choose a structure from the BUILD panel.
- Tap/click an empty tile to place it.
- Structures consume gold and/or elixir.
- Android is the first target; this starter is single-player.

## Build locally
1. Install Godot 4.3 and its Android export templates.
2. Configure the Android SDK/JDK in Editor Settings.
3. Open this folder in Godot.
4. Export using the **Android** preset.

## Automated APK
Push to `main` or run **Actions → Build Android APK → Run workflow**.
When the workflow succeeds, download the `KingdomWar3D-Android-APK` artifact from the run summary.

This is an early playable prototype, not a complete Clash of Clans replacement. Combat, troop training, saving, upgrades, and multiplayer are future milestones.
