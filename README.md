# KingdomWar3D

KingdomWar3D is an original, stylized 3D village-building and raid prototype made with Godot 4.3. It targets Android first and currently focuses on a playable single-player loop. It is not affiliated with or a copy of Clash of Clans.

## Current gameplay

- Build a village with a Town Hall, Gold Mines, Elixir Pumps, Barracks, Archer Towers and Walls.
- Spend gold and elixir to place structures.
- Gold Mines and Elixir Pumps generate resources over time.
- Select a building and upgrade it to increase its level and durability.
- Train troops at the Barracks using elixir.
- Launch a raid against a generated enemy base, earn loot and trophies, and retain surviving troops.
- Save village layout, building levels, resources, trophies and army locally on the device. Autosave runs periodically.

## Controls

- Tap an empty tile to place the currently selected building.
- Tap an existing building to select it.
- Use **Upgrade selected** to improve the selected structure.
- Use **Train troop** to add a troop to your army.
- Use **Find opponent / RAID** to start a single-player raid.
- Use **Save village** to save immediately. The game also autosaves every 30 seconds.

## Build Android APK

The repository includes an Android export preset for ARM64 and a GitHub Actions workflow.

1. Open **Actions → Build Android APK**.
2. Run the workflow manually, or push a gameplay/project change to `main`.
3. Open the completed run and download the `KingdomWar3D-Android-APK` artifact.

For a local export, install Godot 4.3 export templates, Java 17 and the Android SDK, then run:

```sh
godot --headless --editor --path . --quit
godot --headless --path . --export-debug "Android" build/KingdomWar3D.apk
```

## Project status and roadmap

This repository is an evolving prototype, not a production-ready commercial game. The current build adds the core village economy, placement, upgrades, troop training, a lightweight raid loop and local saves. Further work is still needed for polished 3D art/animation, real pathfinding and combat simulation, defensive AI, campaign progression, audio, accessibility, device testing, balancing, and multiplayer/backend services.

## Technology

- Godot 4.3
- GDScript
- 3D procedural meshes and materials
- Android ARM64 export
- GitHub Actions CI
