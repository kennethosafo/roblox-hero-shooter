# Active trio texture restoration — 2026-11-29

The preceding suit-material cleanup removed colour maps and replaced them with solid hero palettes. That installer is now explicitly disabled. The active trio again uses original texture images, matched to the exact body mesh IDs; face textures and the approved first-person arm style remain intact.

Original source appearances are preserved in `ServerStorage.GeneratedHeroSources` (Vanguard/Echo) and `HeroCharacterBackups.MiasmaBeforeRoundedGloves`. All fourteen non-head body meshes per character match those sources. `roblox/studio/RestoreHeroTextureMaps.luau` restores the corresponding colour map on each mesh with a neutral white tint. Every affected appearance is backed up before modification. `roblox/characters/hero-texture-manifest.json` records the active mesh/texture pairs and tints, including the heads.

An attempt to restore the original full SurfaceAppearance materials exposed six generated texture-pack assets still failing with Roblox's “Asset content representation is being generated” response. Recreating the appearances did not resolve that engine-side processing state. Active models therefore use the verified individual colour images directly; original roughness/metalness appearances are preserved in their sources for later restoration. This retains the authored suit details without relying on those pending runtime packs.

Validated in a fresh native Play session: all 45 body-part texture images report successful asset fetch, zero mismatched map attributes, all three R15 joint graphs validate, and the trio was inspected in both locker and world views. The final Play console is clean. Active templates, rig candidates, StarterCharacter and static hero previews were updated; Echo decoys inherit the corrected appearance from their owner.

Saved place version217. No game publication or paid asset purchase.
