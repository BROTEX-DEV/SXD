# SXD

**SXD** is a funny online 3D cartoon horror game for Android, planned for 2–4 players.

## Current prototype

This repository now contains the first Unity project foundation:

- First-person movement controller (keyboard/editor fallback included)
- Collectible objectives and an escape condition
- A basic monster that follows the player
- An Editor menu that generates a simple test level
- Unity project settings and package manifest

### Create the test scene

1. Open this repository as a Unity project using **Unity 2022.3 LTS**.
2. Wait for Unity to import the scripts.
3. In the Unity menu, choose **SXD → Build Playable Prototype Scene**.
4. Press **Play** to test the blockout level.

The generated scene is saved to `Assets/SXD/Scenes/SXD_Prototype.unity`.

## Planned game features

- Private rooms with join codes
- 2–4 players
- Multiple original cartoon monsters
- Hiding and escaping
- Six maps: abandoned hospital, dark school, haunted house, toy factory, foggy forest, abandoned hotel
- Persian and English
- Landscape Android orientation
- Nickname only; no password registration
- No chat, voice chat, social systems, XP, levels, rankings, or store

## Status and limitations

**Prototype foundation only.** The current code is not yet a complete online game and there is no APK in this repository. Multiplayer requires selecting and configuring a networking service, then synchronizing players, monsters, objectives, and room state. Mobile touch controls, art, sound, localization, optimization, and Android release signing are still planned.

All final game assets will be original and made for SXD.
