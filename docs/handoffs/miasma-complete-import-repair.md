# Complete Miasma import repair — 2026-11-27

Owner: Codex. Branch codex/phase-0-collaboration, uncommitted. User explicitly requested repair.

Reused existing asset 85506636155526; zero new uploads. Preserved the full imported part origins, skinning, 15 Motor6Ds and two root Bones. Renamed joints for the existing gameplay solvers, moved the physical root to the normal hips convention while preserving root-bone world frames, regenerated matching R15 sockets, retained materials, and reattached all 38 equipment parts through matching joint frames. Automatic Humanoid scaling disabled on the repaired template to retain authored proportions.

Installed BodyVersion=3 in ServerStorage.HeroCharacters.Miasma, StarterPlayer.StarterCharacter and Workspace.Miasma Prototype. Both v1 and broken-v2 backups retained under ServerStorage.HeroCharacterBackups. Unmodified complete asset source remains ServerStorage.MiasmaV2RawRepairSource; repaired candidate also retained. No Blender files overwritten, no game publishing, no merge or paid service.

Reproduction: roblox/studio/RebuildMiasmaV2Rig.luau, then InstallRepairedMiasma.luau. Candidate visually inspected before installation.

Validation: both playable templates pass R15 graph validation; 15 imported motors and two root bones retained. Client hand-contact measurements covered 13 guns and five held items, 496 samples, maximum error approximately .000000754 studs. Inspected rifle/shield front and side close-ups and first-person weapon view. Native sprint reached 28 studs/s; jump input exercised. Death/respawn returned BodyVersion=3 with 100 health. Console clean. Test-only inventory, cameras and long use durations were discarded on stopping Play.

Correction to initial audit: raw mesh dimensions alone misleadingly suggested an export axis fault. The complete asset was correct in isolation; the mesh-swap assembly lost corresponding local origins/joint frames. Keep all bind/part/joint transforms together. The new rig still has no individual finger bones; this repair does not certify fine finger wrapping, zero intersections in every animation, or multiplayer latency quality.
