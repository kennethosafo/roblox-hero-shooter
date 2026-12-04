Date / milestone / owner / branch: 2026-11-28 / Echo decoys and energy reports / Codex / codex/phase-0-collaboration.
Base SHA: 6fcd854; changes uncommitted with existing project work preserved.
Scope: requested controllable tactical, nine scattering ultimate decoys, owner holograms/enemy appearance, enemy bullet destruction, energy firing replacement.
Behavior: Q deploys 24-stud forward clone, T while looking toggles mimic, Z scatters nine. Tactical 25s/18s cooldown; ultimate 16s/100s cooldown. Exact character/equipment cloning, client world poses, cosmetic mimic firing, server motion/hits/lifetimes, friendly bullet exclusion, wall/ground checks and owner cleanup. New laser-shot source replaces four energy report bodies; quiet shield route unchanged. Guarded character-binding races exposed by death QA.
Files: EchoConfig, EchoPresentation, EchoAbilityService/Server, EchoAbilities, WeaponService, MovementController, InventoryHUD, HeroRegistry, SoundPalette and Rojo mapping; ECHO_ABILITIES.md/AUDIO.md document values/provenance.
Validation: 21 general and six collision/equipment/authoritative Fire checks passed; native Q/T/Z, matching 8.4679-stud mimic strafe, owner .40 transparency and nine clones; zero crouch pose angular mismatch. New audio loaded and native firing exercised. Final death/respawn console clean. All fixtures Play-only, unmapped.
Limits: no live two-client enemy-perspective/latency test, eight-player profiling or final art/audio/balance approval. No publishing/purchases/installation/merge; no video.
Next: user playtest/audio feedback; Vector abilities remain separate.
Review: self-validation only, no external review.
