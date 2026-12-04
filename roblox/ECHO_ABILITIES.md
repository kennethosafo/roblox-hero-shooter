# Echo decoys

Q sends one exact character/equipment clone forward for up to 24 studs at 18 studs/s. It remains for 25 seconds total. Look toward your tactical decoy and press T to enable or disable mimic control, within 150 studs and line of sight. It copies displacement, facing, jump/crouch/slide poses, equipment and supply use. Mimic shots create cosmetic muzzle effects and reports only. Cancelling control leaves the decoy standing. Cooldown: 18 seconds; a replacement clears the previous tactical.

Z sends nine clones outward along separately randomized radial directions, up to 105 studs at 22 studs/s. They remain for 16 seconds total and cannot be controlled. Cooldown: 100 seconds. All numbers are prototype balance in EchoConfig.

Only the owner sees cyan translucent bodies and an occluded hologram outline. Other observers receive the original meshes, textures and equipment. Decoys do not deal damage, block players, grant evolution damage, or cast abilities. Authoritative bullets destroy hostile decoys on any body hit; friendly/owner bullets exclude friendly clones. Walls stop movement, ground checks prevent walking over cliffs. Expiry, owner death/disconnect and hero swaps clear decoys. A maximum of one tactical and nine ultimate clones exists per owner.

Implementation: EchoAbilityService owns casts, motion, lifetimes, validation and hits; EchoPresentation runs after real player world poses; EchoAbilities handles keys, target hint and mimic shot cosmetics. First-person motion stays unchanged. The movement controller also guards overlapping character binds and stale death callbacks during respawn.

QA fixtures under tests are Play-only and are not mapped into production. Single-client Studio checks cover server decisions and owner cosmetics; real multi-client deception/readability and large-session performance remain pending.
