# Three hero tribute sectors

Saved Studio prototype: FPS SHOOTER, place126676433392842, Team Create version205 (2026-11-29). Not published.

| Sector | Tribute | Combat layout |
| --- | --- | --- |
| Vanguard Relay Depot | Vanguard | Command building, two stairs, exposed upper balcony, barracks/workshop flanks and cargo yard |
| Echo Signal Exchange | Echo / Mirage-like trickster | Six enterable relay booths, service alleys, split courtyard and interconnected upper service routes |
| Miasma Containment Works | Miasma | Processing vessels, laboratory, pump workshop, surrounding catwalk and lower circulation loops |

Each sector is a separate ~170×150-stud prototype, with six standing-clearance-checked spawns and North/South/East/West connection markers. They are not yet stitched together as a battle royale map. Connection markers reserve intended connection locations, not completed terrain transitions. Layout names and material direction are working candidates for review.

## Playing

In Studio Play, press **M** or click **M · SECTORS**, select a sector and one of Miasma/Vanguard/Echo, then **DEPLOY**. Click the existing resume control after spawning. Deployment and subsequent respawns provide AR_O, SMG_H, reserve ammo and basic supplies. Free-for-all scores are session-only. Spawn protection lasts2.5s and firing removes it. Deploy has a10s server cooldown with rejection feedback. The sector and hero persist across death. Combat damage between different selected sectors is rejected.

**Latest user correction governs:** all door leaves and glass are removed. Doorways and window apertures stay open. The earlier interactive-door/glass service and its models are preserved under ServerStorage.DeferredPOIOpenings, excluded from the production project mapping. No glass hooks remain in active weapon/grenade services.

## Environment production

Generated layouts were curated with a shared, independently generated mesh kit: reinforced wall skins, steel portal source, cargo covers, filtration equipment and signal terminals. Detail skins have no collision; original walls and intentional cover proxies own collision. Decorative wall skins do not cast duplicate architectural shadows. Sector tint data separates steel military, ochre signal-market and olive containment palettes. Hero-facing kit remains source-preserving; no paid assets or installations.

The native scene generator initially returned mostly Part-based layouts despite requesting mesh reuse. These are therefore authored/generated prototype layouts enriched with mesh façades/props, not a claim that every visible surface is a unique high-detail mesh or final AAA art. Review visual repetition and cover density with players.

## Validation

- Native fixture: **46 checks passed**, including six clear spawns and zero door/glass blockers per sector, hidden Vector selection, map sockets, and detailed-mesh presence.
- All **nine** tested routes between spawn pairs returned PathStatus.Success, with36–61 waypoints. One isolated depot spawn was moved to a connected service court before the final pass. These routes are a connectivity sample, not exhaustive level-design certification.
- Native menu deployment verified in all three sectors with Miasma/Echo/Vanguard. Default loadout and inward/open-lane camera facing confirmed. Native running/strafe samples moved through level geometry.
- Death/automatic respawn verified: same sector and hero, health100, restored rifle loadout and Deaths increment. Final console clean. Actual second-player kill attribution and network replication were not tested with two clients.
- A120-frame Studio background sample measured14.98fps (p95 frame70.7ms), while a spot render-CPU counter was6.76ms. MicroProfiler was inspected and disabled afterward. This is not a foreground/client performance benchmark; real multi-client load testing remains outstanding.
- All QA cameras, markers altered for QA, test scripts, timers and profiling fixtures were removed by stopping. Production spawn changes are intentional and included in the snapshot.

## Source and snapshot

Runtime: roblox/shared/PlaytestConfig.luau, server/PlaytestService.luau, client/PlaytestLobby.client.luau and mapped entry scripts. Studio generation/curation sources are under roblox/studio/. Tests are under roblox/tests/POIPlaytestQA.server.luau and are not mapped into production.

`roblox/maps/combat-pois.snapshot.json.zstd` stores a Zstandard-compressed JSON geometry/material snapshot (7,685 records). Decode with Roblox EncodingService.DecompressBuffer(buffer, Enum.CompressionAlgorithm.Zstd), then HttpService.JSONDecode. Base64 transport was only used during retrieval; the file itself is raw compressed bytes. It includes world transforms, mesh IDs, textures, appearance maps/tints, spawn/socket structure and static signs. Native ProceduralModel/GeneratedFolder wrappers are flattened; their68+68 wrappers and generators are not exported. This is a reconstruction/review snapshot, not a complete .rbxl export or a replacement for the saved Studio place.

Compressed bytes:93013. SHA-256:`0f14dec6baeb057d36389a5b919644185607fd0512b7ec821e9a6c81bd901b1e`.
