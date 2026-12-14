# From collections to meets

1. Add opt-in showcases and moderated crew identities. Owner, moderator and member permissions need audit trails and succession rules. No shared accounts until wallet permissions are tested.
2. Issue short-lived admission tickets for bounded garage instances. A dedicated room process owns presence and motion, validates input and replicates nearby entities. Reconnect leases expire on disconnect. Revalidate escrow before admitting vehicles. Rooms cannot settle money.
3. Shard rooms by capacity and region after measuring traffic. Require moderation, blocking and removal before public discovery. Keep the district local.
4. Explore server replay of versioned inputs and recorded initial state. Cross-platform floating point drift can invalidate a legitimate replay. Use dedicated authoritative races for valuable results. Never accept client telemetry alone.

## Mission V

Open crews and opt-in displays are asynchronous. Defer rooms and authoritative driving until permissions, blocks, moderation and ticket invalidation are tested.

## Mission VI • Harbor room (networking verified, no garage visuals yet)
POST /api/v1/ticket issues a single-use 60-second ticket (digest stored, migration 13) for room `harbor`, optionally naming one of the caller's cars. backend/room.mjs is a separate process on port 4178 using node:http upgrade and hand-written RFC 6455 framing (no new packages). It redeems tickets atomically, revalidates the showcase car's owner and fitted parts, refuses blocked pairs, caps the room at 4, bounds positions to ±12 m and speed to 7 m/s, rate-limits to 30 messages per second, drops silent clients after 15 s, replaces a reconnecting player's old socket, and allows four predefined emotes. It never writes wallets, assets or progression. No chat. src/room.gd is the Godot WebSocketPeer client. roomtest.mjs runs browser-free WebSocket clients plus two concurrent headless Godot processes that see each other move and inspect the showcase, and both have a replayed ticket refused. Measured capacity beyond 4 players, moderator removal, TLS (wss) and a rendered garage scene are still open.
