# Miasma gas abilities

Prototype defaults, 2026-11-27. Tune shared/GasAbilityConfig.luau.

| | Q: proximity gas trap | Z: thrown gas canister |
|---|---|---|
| Activation | Tap to place; hold Q for arc/landing preview, release to toss; arms after 0.75s | Hold Z for arc/landing preview, release to throw; server sweeps the projectile |
| Trigger | Enemy within 6 studs with line of sight | Impact, or 2.5-second flight limit |
| Spread | Expands over 1.2s to a hard 12-stud radius | Expands over 3s to a hard 26-stud radius |
| Gas lifetime | 10s after burst | 15s after detonation |
| Damage | 6 per second | 8 per second |
| Availability | 3 charges, 18s per sequential recharge, max 7 deployed/airborne traps | 60s cooldown; ready at spawn |
| Other limits | Unused traps persist; look toward one and press T to recall within 250 studs; eighth recalls oldest | Projectile path limited to 90 studs |

Damage is server-owned, bypasses shields and damages health only, excludes the owner and teammates, requires line of sight and remains within 6 studs vertically of the origin. Only players and explicitly marked WeaponTarget NPCs are affected. Overlapping gas uses the strongest damage rate instead of adding rates. Gas cannot be cast during healing or zipline travel. Invalid placement/blocked throws do not consume readiness. Death, respawn and leaving remove the owner's traps, projectiles and clouds.

The server replicates minimal zone metadata and canisters. Clients render stationary bounded smoke/vapor locally, including growth and fade; delayed attributes/PrimaryPart replication is handled. Cosmetics do not apply damage. HUD reads authoritative charges, recharge time and ultimate readiness. Weapon/character source meshes and materials remain unchanged.

Validation: native Q deployed a trap and native Z threw/detonated a projectile. A triggered tactical damaged an enemy while an outside-radius enemy and a wall-protected enemy remained at full health. 197 runtime checks covered charges, limits, malformed requests, healing/zipline rejection, trigger/arming, hard radius caps, shield absorption, no owner damage, no overlap stacking, blocked throw/refund, cooldown rejection, projectile bounds, automatic expiry and cleanup. Actual death removed all owned objects; respawn initialization resets charges, though the final live respawn probe was interrupted by Studio reconnection. Local VFX counts reached 13 active emitters during a cloud and zero after expiry. Broader multi-client performance/latency validation and final balance/art approval remain open.

Latest refinement: approximately 3-stud generated black gas-bag trap with brass valve and independently colored lower cuff. Each client shows owner/allies green and enemies red, including team changes. Recall requires ownership, aim and clear line of sight, and refunds an unused charge once. Gas lifetime starts only on burst. Shared swept ballistics drive previews and server flight. 62 runtime checks passed; tactical landing error 0.00015 studs and ultimate impact error 0.00672 studs. Own/foreign color cases visually verified; real multi-client team switching remains to be tested.

Shooting planted traps: server bullet raycasts hit the canister. Hits within the bottom 0.22 studs destroy it without bursting or refunding a charge; higher hits burst it immediately, including owner shots before proximity arming. Repeated body hits do not restart the gas timer. Preview/held/airborne trap visuals do not block bullets. Verified through WeaponService.Fire and a real gas tick; older shield-absorption results above describe the previous implementation.
