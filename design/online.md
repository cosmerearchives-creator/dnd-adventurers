# Online play

Decided with the user. Windows (PC) only for now; there is no plan to add it to the phone build, so no touch UI or Android networking is needed.

## Shape
- **Host-authoritative.** The host runs the whole simulation as it does today. Friends send inputs and receive snapshots (actors, shots, zones, map state, effects) about 20 times a second, draw them a little behind the latest one (interpolation) and play sounds locally. The simulation is not deterministic (`randf` everywhere), so lockstep is out.
- A friend is a **controller**: the only things a controller writes on an actor are `move`, `curve_in`, `casts` and `turn_only`. Keep it that way; the network controller slots in beside `local` and `ai`.
- A friend takes over an ally wizard. Unclaimed allies stay with the computer, and the computer takes one back if its human drops.
- Transport: Godot's `ENetMultiplayerPeer` (fine on Godot 4.3). Connection first by direct address and port, with automatic UPnP port mapping where the router allows it. A relay or room codes can come later if router trouble turns out to be common.

## On the title screen
- A "Play Online" entry opens a panel: host, or join by address. Once connected a lobby strip shows who is in.
- Everyone keeps the whole title menu (Practice Range, How to Play, settings). Nothing is locked.
- Only the host's Arena, Duel and Adventure buttons start anything. For a friend they read "waiting for host". The host's choices (mode, computer difficulty, ally race) are shared with the lobby.
- Disconnecting closes the panel and the game is offline again. If the host leaves, the lobby ends and everyone is back at the title screen.

## Modes
- Arena: up to three humans (host plus two friends) against the rounds. The draft race is run with humans picking their own slots against the timer.
- Duel: a friend can take the rival's seat.
- Adventure: works online too. Balance is a separate job.
  - Each player has their own bug, parts, molts, XP, jelly and spare shell (their own run state `adv`); the world, camps, chests and bosses are shared.
  - Spent chests and sites are shared; each player takes their own reward.
  - `map.follow()` has to keep the ground near every player live, and each friend is sent only what they can see.
  - An area change (Warren, dens, the next world) needs the whole party near the entrance; whoever is left behind joins on arrival.
  - A fallen player spends their spare shell as usual; with none, they spectate until the party reaches the next area.
  - The run is saved on the host only. A friend rejoining gets their bug's state back. Joining a run in progress is allowed.

## Order of work
1. Transport and lobby (title screen panel, host/join, who is in, disconnect handling).
2. The input channel: a network controller writing `move`, `curve_in` and `casts`.
3. Snapshots and a client that draws them (Arena first).
4. The draft race and Duel with humans.
5. Adventure: several players in one world, per-player run state, party area changes, rejoining.

## Risks
- Round-trip time reaches friends only. Fast shots and dashes are the place to watch; the planned remedy is interpolation, not prediction.
- Snapshot size in a large Adventure world: send only near each friend.
- Direct connections fail behind some routers; UPnP helps, a relay is the fallback.
