# BREAKLINE public playtest flow

The place now boots through an original BREAKLINE loading screen and click-to-start screen into a lobby. Play and Character Locker work; Event, Challenges, Passes, and Store say Coming Soon. The locker has 28 role-grouped slots (12 above, 16 below). Vanguard, Echo, and Miasma are available. Vector remains hidden. There are no copied Apex illustrations, portraits, logos, or names in the new interface.

Mode selection contains Ranked, Unranked, Team Deathmatch, and Firing Range. Only Team Deathmatch is enabled. Wildcard, Bot Royale, and Training are omitted.

## Parties and matchmaking

A squad contains one, two, or three players. In-server invitations expire after 30 seconds and require acceptance. Only the leader queues; a member can cancel the queue. Leaders can remove members while in the lobby. Leaving transfers leadership to the next member. The native Roblox friends invitation prompt is available from the invitation page; it invites friends into the experience, after which they can accept a squad invitation.

The current small public playtest uses the in-server queue in both Studio and published servers (`GlobalMatchmaking=false`). Two rival solos/squads in the same server match after the five-second batch window. Testers in different server instances must join the same server. The cross-server bridge remains implemented but disabled pending live diagnosis. When enabled, it uses MemoryStore tickets and an elected director, preserving whole squads. Matches require at least two rival squads, permit up to six squads / twelve players, and run in a reserved server of this same place. Server-generated GUIDs route teleports through TeleportOptions.ReservedServerId. Destination servers validate each arriving user against the MemoryStore handoff, rather than trusting TeleportData. Failed or interrupted teleports return remaining players to the lobby. Disconnected parties, expired claims, and abandoned allocations are recovered or expire.

Global MemoryStore matching and reserved-server teleports must be verified from the published Roblox application; Studio cannot complete real teleports. No separate place or paid service is needed.

## Round rules

Queue -> loading -> character selection -> loadout selection -> deployment countdown -> 120-second round -> results. Squad picks are replicated live; a solo sees only their own slot. Each player confirms a hero, then one of five two-weapon presets or a custom pair from the thirteen available guns. Invalid or duplicate custom weapons are rejected. Every loadout receives all compatible hardware, suitable optics, full magazines, reserves, supplies, and 100 shield. A sniper receives its compatible 6x optic; hardware respects each gun's compatibility table.

This first version follows the requested individual victory condition: the player with the most kills wins. Squads cannot damage one another, and squad totals are shown alongside the individual leaderboard. Equal top kill counts produce a draw with the tied players listed; a round with no kills is a draw. Deaths sort the scoreboard but do not secretly break a kill-count tie.

Each squad keeps a fixed, screened spawn bay throughout the round. The three members receive separate geometry-checked standing positions. Every death restores the selected hero and loadout at the same bay, after a three-second respawn delay. A 2.5-second spawn shield ends early when firing a gun. The client covers respawns until placement and equipment are ready. The server rejects combat outside an active match and between different matches. Results clear owned traps, decoys, smoke, missiles, grenades, and tagged dropped match weapons. Players can return to the lobby or requeue.

## Arena and movement

Each sector has an opaque, collidable faceted dome, an enclosed foundation, and six screened spawn bays. All 54 squad standing positions are checked against collidable map geometry. Doorways remain open and windows have no glass. Existing authored POI assets are retained.

Wall contact now removes the inward horizontal component of airborne movement, including when an airborne box starts touching a wall. The root collider has zero friction; gravity remains independent. Running is still the default and Shift is unnecessary.

## Sources and repeatable installation

- `roblox/server/PlaytestService.luau`: session and round director.
- `roblox/server/PartyService.luau`: invitations and squad membership.
- `roblox/server/MatchmakingBridge.luau`: global tickets, claims, handoffs, and teleports.
- `roblox/client/PlaytestLobby.client.luau`: front end and match HUD.
- `roblox/replicated-first/BreaklineLoading.client.luau`: initial loading cover.
- `roblox/shared/PlaytestConfig.luau`: maps, heroes, presets, durations, capacities.
- `roblox/studio/EncloseCombatSectors.luau`, then `InstallSquadSlots.luau`: repeatable arena enclosure and position installation.
- `roblox/tests/BreaklineFlowQA.*.luau`: temporary native six-client integration fixtures; not mapped into production.
- `roblox/tests/BreaklineArenaQA.server.luau`: temporary standing clearance, spawn sightline, enclosure, and navigation checks.

The native Studio place holds the detailed map assets. The repository maps runtime scripts through `roblox/default.project.json`; the compressed geometry snapshot is a reconstruction aid, not a complete place file.

## Subsequent visual pass (same session)

Researched the current Nov 29, 2026 Roblox charts, RIVALS Season 4 lobby/weapon interfaces, Hypershot, and BloxStrike screenshots. Current examples informed readable primary actions, world-backed menus, illustrated cards, larger equipment views, and softer hover/press/transition feedback. BREAKLINE now uses an original lime/ink visual identity, actual arena camera backdrops, live miniature POI cards, armed character previews, rounded panels, and a short native UI click. Camera.Focus is updated with the menu view so Roblox renders the appropriate world region. The initial game-loading screen still shows the game name; available modes, roster locks, parties, and match rules are unchanged.

Research references:
- https://www.roblox.com/charts/top-playing-now
- https://endgametools.com/en/roblox/charts (dated snapshot; rank/counts move during the day)
- https://www.roblox.com/games/17625359962/RIVALS
- https://getbloxdesk.com/rivals/guides/beginner-guide/ (credited Season 4 screenshots)
- https://nerdschalk.com/rivals-season-4-weapons-charms-rewards/ (weapon interface screenshots)
- https://gamewave.fr/roblox/roblox-codes-hypershot/ (lobby screenshot)

The three sectors now have a playable landscape radius of roughly 170 studs, with domes enlarged from 147 to 178 studs. Native grass/dirt/rock terrain surrounds the original industrial cores. Each sector has 46 authored rock meshes, a broad running circuit, and distinct material/color treatment. No source buildings or open doorways/windows were removed. This adds flanking space around the original cores rather than scaling their interiors.

The visible shimmer was traced to nearly coincident sheet, trim, and grille mesh layers. All 480 original wall-panel assemblies now have separated depth layers and slightly inset shared edges. Spawn screens receive 360 matching corrected mesh panels. Matte dome panels reduce sharp specular glints.

Final geometry validation passes **1,302 checks**: all 54 squad slots clear, all tested cross-bay starting eye lines blocked, 810 boundary rays blocked, and every spawn connected to Spawn1 by a valid navigation path. An additional **12 terrain routes** connect the new circuit to the old yards. The native six-client session passes **62 integration checks** for invitations, 1/2/3-player squads, queues, shared choices, loadouts, score attribution, same-bay respawn, result protection, lobby return, and requeue. The integration fixture advances selection timers and forces the final expiry after checking that the production clock is 120 seconds; it is not a two-minute soak or a live cross-server teleport test.

Repeatable environment installation order: `EncloseCombatSectors.luau`, `ReworkPOILandscape.luau`, `InstallSquadSlots.luau`, then `DetailSquadBays.luau`. Geometry snapshots do not encode terrain voxels; the deterministic landscape script and saved native place preserve that work. Real-client frame rates and global queue/teleport behavior still need a published-session playtest.

Final save: **Studio Team Create version217**, Edit mode. Original character colour textures were subsequently restored with exact mesh matching; see `docs/characters/TEXTURE_RESTORATION.md`. All45 body maps load successfully, and all three rigs validate. The old flat-palette cleanup installer is disabled.

Current geometry/material snapshot:12,026 records,6,300,716 JSON bytes,200,057 compressed bytes; SHA256 `51c12174911d9362de5dfca46e26fb987fbd2aa1d59d193ce2367b6554c0a493`. Terrain is retained in the saved place and deterministic landscape script, not in that property snapshot. Temporary QA scenes, cameras and transfer caches were removed before saving.
