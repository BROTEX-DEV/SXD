# NIGHT SHIFT — Godot Prototype

A first-person, stylized 3D horror prototype for Android, built with Godot 4.4 (not Unity).

## Current playable prototype
- First-person movement and mouse look
- Mobile touch joystick and swipe look
- Sprint control
- Small abandoned facility blockout
- Three collectible batteries and an exit objective
- A simple chasing creature
- Low-cost primitive art and GL Compatibility renderer for mobile testing

## Open
1. Install Godot 4.4 or newer.
2. Import this folder (the folder containing `project.godot`).
3. Open and run the main scene.

Desktop controls: WASD / arrow keys, mouse to look, Shift to sprint, Esc to release the mouse.
Mobile: left-side virtual joystick to move, swipe on the right side to look, sprint button.

## Important status
This is the first local gameplay prototype. It is **not yet the finished online 2–6 player game**. Multiplayer rooms, synchronized monsters/objectives, the full set of maps, original character/environment assets, sound design, and a signed Android release build still need implementation and testing. The existing legacy project files in the repository have not been deleted.


## Online rooms (first networking pass)
The Godot client now uses a WebSocket room service in `../godot-server/`.
- Create a private room or join with its six-character code.
- Up to six connections per room.
- Nickname-only join.
- Player position and facing direction are relayed to other clients.

### Deploy the online server
1. Open the repository in Render and create a Blueprint deployment from `render.yaml`.
2. Select the `night-shift-godot-server` web service and wait until it reports Live.
3. Copy its public hostname and enter it in the game's server field as `wss://YOUR-HOSTNAME` (do not add a path).
4. One player chooses **ساخت اتاق آنلاین**; friends enter the six-character room code and choose **ورود با کد**.

The server source is included, but it is not automatically public merely because it is committed. A Render deployment and two-device test are still required. This is an early room/movement networking layer; shared monster AI, synchronized objective completion, reconnect handling, and production hardening are still pending.
