# Generated weapon refresh implementation handoff

2026-11-25 / authorized weapon refresh / architecture and review: Codex; implementation: Claude Code.

## Current concrete state

FPS SHOOTER place 126676433392842, saved Team Create version 75, Edit mode. All twelve generated originals are in ServerStorage.GeneratedWeaponSources.WeaponRefreshOriginals. Normalized, labelled candidates are in ServerStorage.WeaponRefreshCandidates with six native markers each. Workspace.WeaponRefreshReview contains display copies at X -57 through -78, Z 8 through 24, plus the unchanged SR_A style reference at Z 34. No candidate is wired into gameplay yet. Existing active templates and retained loot were preserved. No deleted loot was restored.

Reconstruction: roblox/studio/PrepareWeaponRefreshReview.luau. Script intentionally rejects an existing review/candidate rather than overwriting edits. On a fresh reconstruction, load the asset IDs from generation-jobs.json and brief.md first; source tags must match the builder. It clones candidates, normalizes orientation and uniform length, adds markers and archives original generated models without changing their meshes/materials. AR_N scope is removed only from the candidate.

## Model review findings

| Candidate | Separate magazine | Fitting limitation |
|---|---|---|
| AR_L | No | Integrated magazine; do not animate whole receiver as a magazine |
| AR_M | Yes | No separate barrel mesh; muzzle marker is provisional |
| AR_N | No | Unwanted generated scope removed on candidate only |
| AR_O | No | Integrated magazine |
| AR_P | Yes | Three-round repeat-burst behaviour still unimplemented |
| SMG_F | Yes | Hand/ADS playtest still required |
| SMG_H | No | Integrated magazine |
| Pistol_G | Yes | Grip is merged; provisional marker must be fitted for both hands |
| SG_PUMP | No | No separate pump mesh; avoid claiming authored pump animation |
| SG_AUTO | Yes | Grip is merged; provisional marker |
| EN_HEAT | Yes | Current geometry reads as conventional gun; heat/cooling presentation pending |
| EN_BURST | No | Charge/burst presentation pending |

Source mesh/material identities, six markers, safe display physics, forward muzzle ordering, source preservation and retained loot checks: 413 assertions passed. These do not establish visual approval, hand fit, ADS alignment or live combat correctness. Screenshots reviewed in Studio; proportions and colours broadly follow the shared grey/navy/yellow direction. Independent visible grip and AR_M muzzle fitting are required before activation.

## Authorized integration

Target active roster: AR_L, AR_M, AR_N, AR_O, AR_P, SMG_F, SMG_H, Pistol_G, SR_A, SG_PUMP, SG_AUTO, EN_HEAT, EN_BURST. Preserve archived templates for removed guns. Keep approved sniper and original Miasma materials/meshes, plus liked 1x/2x optics.

- AR_P: Heavy; each three-round burst consists of three individually resolved damaging projectiles. Holding trigger repeats bursts after a recovery interval; no lump-sum burst damage. 1x/2x mounts.
- AR_O: Light automatic. SMG_F: rapid Light automatic; SMG_H: rapid Heavy automatic. AR_N candidate was generated as a precision semi-automatic; brief does not establish final tuning, so keep values labelled prototype.
- Shotguns: fourth ammo pool, Shells. Consume one shell per trigger shot, resolve pellets on the server with the existing cover checks, and bound total damage. SG_PUMP and SG_AUTO must have distinct cadence. Missing pump geometry is a presentation limitation, not permission to move the receiver or generate paid replacements.
- EN_HEAT: server-owned heat accumulation, passive cooling and overheat recovery; do not allow swapping or stowing to reset accumulated heat. Retain actual Energy reserve consumption. No client-authoritative heat or ammunition.
- EN_BURST: individually resolved rounds in repeat bursts, charge-driven burst acceleration, bounded maximum cadence and decay after inactivity. Preserve charge per weapon UID through inventory changes as appropriate.
- Pistol_G: paired presentation with each hand holding a matching pistol. Keep two-weapon-slot limit; clarify and document ammunition/reload accounting for the paired slot. Derive authoritative muzzle origins for the firing hand; do not simply double damage or create unlimited ammo. Two independent grip targets replace the existing left support-underbarrel target. Scoped ADS versus akimbo aim is unresolved: propose clearly and request a creative decision if needed, without inventing final approval.

Prototype balance values, burst intervals, pellet counts/damage, heat limits and charge rates must be marked provisional and data-driven. No additional generation, purchases, installs, publishing or automatic merges.

## Suggested implementation boundaries

Review and modify WeaponConfig, WeaponInventory, WeaponVisual, WeaponHandling, WeaponPose/WeaponPresentation, WeaponService and WeaponController as needed. Keep all new pure firing-state logic in a shared module with deterministic injected time; map it in roblox/default.project.json. Do not change movement controllers, source character meshes or coordinator permissions. Add a separate native installation builder that backs up all replaced active templates and alters only retained loot plus the four new weapons/Shells fixtures. Do not rebuild the original full twenty-gun loot lab.

Test fire cadence with server time and malicious rapid requests; verify one cost per actual round/shell, individual missed burst rounds, pellet total bounds, independent cover checks, no delayed burst after death/switch/stow/reload/zipline, reload cancellation, heat/charge persistence, dual-hand firing and fresh/resumed inventory compatibility. Run existing suites after updating obsolete roster expectations. Then live-check holding, sights/impact, clipping, reload recovery and native controls before saving. Report remote-client validation separately if unavailable.

## Historical implementation blocker (superseded)

Existing Claude CLI at /opt/homebrew/bin/claude reports loggedIn=false, authMethod=none. No inference, API-key fallback or paid service was invoked. AGENTS.md/COLLABORATION.md assign implementation to Claude Code. The user subsequently explicitly authorized direct Codex implementation; this login does not gate the current bounded refresh. The documentation-only coordinator is not authorized to execute this gameplay task.
