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


## Browser-to-Android prototype (Babylon.js)

A separate web-based prototype is being added alongside the original Unity foundation. The Unity files have **not** been deleted or replaced.

- Babylon.js renders a simple first-person 3D test room.
- Touch joystick and swipe-look controls are included for phones.
- A basic chasing monster, three collectibles, and an exit objective are included.
- Capacitor packages the web build as an Android app.
- GitHub Actions workflow: `.github/workflows/build-web-apk.yml`.

### Build an APK with GitHub Actions

Open **Actions → Build SXD Android APK (Babylon.js) → Run workflow**. When the workflow succeeds, download the `SXD-Android-debug` artifact.

**Important:** this is an early local prototype, not the finished 2–4 player online game. Multiplayer rooms, all six maps, polished original art/audio, bilingual UI, and release signing are not implemented yet. The workflow has been added but has not yet been verified by a successful APK build.


## Multiplayer prototype (in progress)

The Babylon.js client now includes a nickname lobby, six-character room-code creation/joining, touch controls, and a Colyseus client connection. The `server/` directory contains the matching Node.js room server (up to four players), synchronized player positions, monster pursuit, shared collectibles, and the escape/caught result.

- Server setup and deployment notes: [Docs/ONLINE.md](Docs/ONLINE.md)
- Render Docker blueprint: `render.yaml`
- Server container: `server/Dockerfile`
- Server checks: `.github/workflows/server-check.yml`

**Online status:** the multiplayer code and deployment configuration are committed, but no public game server has been deployed or verified yet. To play between different devices/networks, deploy the server and enter its public HTTPS URL in the game lobby. The APK workflow only packages the client; it does not host the multiplayer server.
