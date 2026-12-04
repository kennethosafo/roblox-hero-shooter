# Vanguard: smoke launcher and rolling artillery

Hold Q to aim the generated forearm launcher; release to fire. The shared swept trajectory solver drives both preview and authoritative flight. Smoke forms three broad, expanding neutral cloud pockets. Two tactical charges, sequential 25-second recharge, 18-second smoke lifetime are provisional settings in VanguardConfig. There is no smoke damage.

Hold Z to aim a barrage beacon; release to throw. The footprint extends forward from its landing point in five rows of three missiles. Ground warnings precede the generated missiles dropping, landing and arming. Earliest detonation is approximately 4.4 seconds after the beacon lands, followed by a rolling wave. Each blast deals 40 shield-first damage within 11 studs and applies a three-second 0.55 movement slow. Friendly teammates take no damage/slow; the caster can be hit but earns no evolution credit from self damage. Buildings block sky drops and cover blocks blast damage. These are prototype balance values, not final approved balance.

Server owns ability eligibility, charges/cooldowns, direction validation, spawn origin, swept flight, terrain/roof tests, timings, damage and slow. Reloading, healing, frag-equipping, death and zipline states restrict use. Player positions/targets are never accepted from clients. RPCs validate normalized finite direction and throttle aim/fire. Duration-limited smoke and missiles clean up; grenade and artillery blasts can burst Miasma traps through their existing service.

Client smoke uses particles, optical-depth concealment for other players/training targets and spatial labels, plus local depth fog inside clouds. Original Lighting fog values and parked Atmosphere instances restore after exiting. The first-person weapon remains readable nearby; the HUD is over the smoke. This is cosmetic client visibility, not a new server bullet-collision wall. Smoke can be fired through. Closed-wall volumetric leakage, eight-player performance and real multiplayer visuals still require broader review.

The camera and Miasma first-person motion retain their existing algorithms. Vanguard alone gets an offhand launcher contact while aiming/firing and a short retract curve. Launcher/missile icons and cooldown information use the existing compact bottom HUD. Preferred dark-skinned Vanguard identity is preserved.

Generated sources (Roblox native generation, retained whole in ServerStorage.VanguardGeneratedSources):

| Prop | Asset |
| --- | --- |
| SmokeLauncher | 72096761385681 |
| SmokeShell | 71050248222644 |
| ArtilleryMissile | 86720181142455 |

Runtime templates are under ReplicatedStorage.HeroAbilities.VanguardModels. Rebuild with studio/InstallVanguardGeneratedProps.luau. Original scripts backed up under ServerStorage.BeforeVanguardAbilities_*.

Play-only tests/VanguardAbilityQA.server.luau covers shield-first damage, radius, cover, slow, roofs, invalid directions, wrong hero/healing rejection, expiry, fifteen queued missiles, no warning/landing damage, delayed damage and cleanup. Native Q/Z aiming/release, generated models, smoke concealment/fog restoration and launcher/hand cleanup were checked separately. Numerical contact/visibility tests are not final visual approval.
