# SXD Online Architecture

Included:
- Colyseus room server, max four players per room.
- Six-character private room codes.
- Nickname-only entry.
- Server-synchronized player positions.
- Server-controlled monster pursuit, collectibles, and game result.
- Docker deployment starting point.

Deployment:
1. Deploy the server folder/container to a host supporting persistent WebSocket connections.
2. Copy the public HTTPS service URL.
3. Enter that URL in the game lobby.
4. Test with two or more devices using the same room code.

The Render blueprint is only a deployment starting point; it does not mean a live server has already been created. Free hosting may sleep or have limits. A public server URL is required before players on different networks can connect.

Limitations:
This is an early multiplayer prototype, not release-ready. Reconnection recovery, lag compensation, anti-cheat hardening, monitoring, and polished map implementations are not included. The server knows six map IDs, but the client currently renders only the first greybox test map.