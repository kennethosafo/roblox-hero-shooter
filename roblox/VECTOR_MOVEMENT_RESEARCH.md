# Vector grapple and zipline design

The character model stays replaceable: abilities use canonical R15 roots/hands and measured hip height, not hard-coded body mesh dimensions. The current bulky robot is a test rig; the requested thin mechanical redesign is deferred until movement feels right.

## Research and implementation decisions

| Finding | Consequence for this prototype |
| --- | --- |
| EA defines Pathfinder as a mobility skirmisher: a grapple for otherwise inaccessible positions and a zipline everyone can use. | Grapple traverses physical space; zipline accepts all heroes and both directions. Neither depends on a target player. |
| Respawn's Overclocked midseason notes introduce two grapple charges with 20s recharge, explicitly to improve availability, and faster zipline deployment. | Start with two charges and 20s serial recharge. A missed grapple costs no charge. Zipline shows a live placement preview and deploys on Z release. These are prototype values, not a claim of exact Apex replication. |
| RopeConstraint limits separation while permitting free rotation; its powered winch can contract toward a target distance. | A real root-to-surface rope supports lateral swings; retraction supplies inward motion. Avoid tweening the character toward the hook, which would erase the player's swing arc. |
| VectorForce can act in world coordinates at the assembly centre of mass; persistent force can create excessive speed. | Steering projects movement input onto the plane tangent to the tether. Modest gravity support and a speed governor assist the arc without anchoring or rotating the body physically. Apply at centre of mass to avoid unwanted tumbling. |
| Roblox gives client-owned assemblies responsive local simulation, but cannot trust client physics as authoritative. | Server validates hero, cooldown, normalized direction, range, static collidable anchor, line of sight, duration and reattachment. The owner applies steering. Server creates the rope and limits traversal speed; the movement sanity guard recognizes a bounded grapple/release grace window. This is prototype validation, not production anticheat. |
| Existing air movement used a planar velocity constraint and a lower speed cap. | Clear that constraint while grappling; on release capture actual takeoff velocity and allow a short higher-cap window. Otherwise the existing movement code silently removes the momentum the grapple just created. |

## Player-facing loop

Aim at a valid surface; the small amber reticle confirms range. Press Q to hook. Aim around the anchor and use A/D (or other movement input) to push the swing laterally. Press Q or Space to disconnect and carry velocity into ordinary air movement. An initial lift makes low-angle hooks usable without precise jump timing. Reaching the anchor, losing line of sight, expiry, death or swapping heroes ends the tether. Q is a toggle, so no prolonged key hold is required.

For the ultimate, hold Z and aim at a wall, supported ground or a reachable ledge within 600 studs. Floor anchors use combat masts; walls use surface clamps. The complete rider corridor must be clear. Release Z to deploy. E attaches near either endpoint or near the cable; travel direction follows the rider's facing. Space dismounts with forward momentum. Route expiry/obstruction/death safely releases the rider. Three routes per owner, oldest replaced; 180s route lifetime and 90s cooldown are provisional.

## Why these choices should be enjoyable

These are design hypotheses to test with the user, not evidence that the current tuning is perfect: forgiving lift lowers the entry barrier; tangible rope arcs make learned timing rewarding; lateral control offers choice during flight; momentum preservation makes release a useful skill; two charges encourage experimentation; no charge on a miss reduces frustration; a clear reticle and two-key core loop keep the input simple. Do not add enemy pulling, aim locks, trick requirements or extra key combinations until this loop is validated.

## Primary sources consulted, 2026-11-28

- EA legend guide: https://help.ea.com/en/articles/apex-legends/abilities/
- Respawn designer notes, Pathfinder rationale and current charge change: https://www.ea.com/games/apex-legends/apex-legends/news/29-1-designers-notes
- Roblox rope/winch semantics: https://create.roblox.com/docs/physics/constraints/rope
- Roblox force and centre-of-mass behaviour: https://create.roblox.com/docs/physics/constraints/vector-force
- Roblox network ownership and security limits: https://create.roblox.com/docs/physics/network-ownership
- Roblox assembly impulse API: https://create.roblox.com/docs/reference/engine/classes/BasePart#ApplyImpulse

Real multi-client latency, mobile/controller controls, sloped surfaces, corner cases and final fun/balance approval need separate validation. No claim of exact Apex frame data, leaked code or final AAA animation quality.
