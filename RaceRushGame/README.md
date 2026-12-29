# Race Rush 3D

Separate Godot 4 prototype stored inside the existing BlockMe-AI-Solver repository under `RaceRushGame/`.

## Current foundation
- Portrait Android project setup
- Procedural 3D road and simple blue car
- Touch-drag steering
- Race HUD with speed and progress
- Garage screen and basic upgrade currency
- Race completion and coin reward flow
- Reserved bottom banner-ad layout area

## Not yet implemented
This is an early prototype, not a finished game or a release-ready APK. It still needs real obstacle/collision gameplay, opponent AI, more cars and environments, garage/store/missions, persistent save data, audio, device testing, and a proper AdMob Android SDK/plugin integration.

The visible ad slot and bonus-ad button are placeholders. Never use live ad IDs during development. Reward coins only after the real rewarded-ad SDK confirms completion. Interstitial ads should appear only at natural transitions with frequency caps; no full-screen ads during active racing.

Open this folder as a Godot 4 project.