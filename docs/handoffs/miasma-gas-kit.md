# Miasma gas kit

2026-11-27 / Codex / codex/phase-0-collaboration / base 6fcd854 / uncommitted.
Scope: tactical proximity gas and thrown wider ultimate, both bounded and timed.
Changed: GasAbilityConfig, GasVisual, GasAbilityService/Server, GasAbilities client, HUD and Rojo mappings. Q places armed enemy-proximity traps; Z launches swept arc projectile. Clouds grow to 12/26 studs and stop after 10/15 seconds. Tactical charges/recharge and ultimate cooldown drive actual HUD readiness. Damage respects shields, owner/friendly immunity, walls and strongest-only overlap. Expiry/death/respawn/leaving cleanup implemented.
Validation: native Q/Z; 197 runtime checks passed for limits, damage, occlusion, expiry, cooldown/charge rules and cleanup. Ultimate radius 26; overlapping tactical damage ~6.298 over ~1.05 seconds. Death cleared all owned objects; fresh-character initialization restores three charges, with final respawn probe interrupted by Studio reconnection. Client smoke replication race fixed; 13 emitters observed during gas, zero afterward. Console clean. Play-only fixtures removed.
Saved Team Create 105, Edit. No publish/merge/install/purchase/upload. Original meshes/materials preserved.
Risks: prototype balance, procedural visuals; multiple-client latency/performance and final creative approval remain open. Selectable level-up perks are not implemented.
Next: authorized user feedback on gas readability, placement, throw feel and tuning.
