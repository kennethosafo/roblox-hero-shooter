# Authorized weapon refresh — 2026-11-25

Studio inspection: retained loot AR_L, AR_M, AR_N, AR_O, AR_P, SMG_F, SMG_H, Pistol_G, SR_A. All original templates remain archived; do not restore deleted loot.

Preserve approved Longwatch sniper and use its charcoal/steel/navy/yellow low-poly style. Generate replacement models before removing references. Preserve liked 1x/2x optics and Miasma identity. No paid services, installs, game publishing or automatic merges.

User decisions: AR_P Heavy repeating three-shot burst, 1x/2x mounts; AR_O Light automatic. SMG_F Light rapid automatic and SMG_H Heavy rapid automatic, inspired by close-range R-99/C.A.R. roles. Pistol_G replacement must support dual wielding. Add shotguns and a fourth Shotgun Shells ammunition pool (explicit user selection). Add original energy weapons inspired by L-STAR heat management and Nemesis burst acceleration; do not copy branded designs.

Research primary sources: https://www.ea.com/games/apex-legends/apex-legends/news/cipher-patch-notes and https://help.ea.com/en/articles/apex-legends/guns-and-weapons/. Burst damage is per projectile and summed only when those rounds hit; trigger hold repeats groups with a deliberate inter-burst recovery. Exact damage/cadence values remain prototype tuning.

Native generation jobs started:
- AR_P: d8d70877-8591-4f60-974c-83ac41d76241
- AR_O: 5224d49d-20bf-4a40-a00b-0d9b05b637c1

Generation results are not yet verified or connected to gameplay. No originals removed and no gameplay changes made in this refresh yet. Remaining: collect/review jobs, generate other retained replacements, shotguns and energy weapons; implement/test authoritative fire modes, dual wielding, shells and heat/charge; update active roster; review before deleting references.

AR_P generation completed: asset 83473053005445, tag Assistant-29dea797-c83b-4952-b4a8-c6e888637b27.
AR_O generation completed: asset 99669741795450, tag Assistant-a8909a4d-5f29-4853-9292-7c4955feb603.

Additional running jobs:
SMG_F c155ec86-9939-4e5e-a6ab-eb733e691773
SMG_H bdbc8bf1-bc95-4136-b4bf-bce2d756bad0
Pistol_G d386a63f-5016-4e59-bc1a-18f59ea4e2d2
EN_HEAT 7cadd850-84f6-4809-96f5-c9079170f041
EN_BURST 05c536ed-2caa-4ab7-91be-0a6e05f44e12
SG_PUMP 9bc000a1-4d0f-4b94-b427-9818ac79b096
SG_AUTO c785d326-d7fc-4700-a8f7-5ce364d3b8c6

## Recovery check — 2026-11-25

All ten additional jobs report Completed. Together with AR_P and AR_O, all twelve generated candidates are present as tagged Workspace models. No regeneration is needed. Completed results and asset IDs are preserved in generation-jobs.json. Visual/geometry review and gameplay integration remain pending; generation alone does not implement burst, shotgun, heat, charge or dual-wield behaviour.

The intervening weapon-continuation-review handoff resumed an older milestone by mistake. This refresh is the current task, including retained-weapon replacements, two shotguns with Shells, two energy weapons and dual-wield pistol support. Preserve originals and do not restore deleted loot.

## Feedback continuation — 2026-11-27

Current task is the user's gun-framing/arm/reload/strafe feedback, not Mixamo import. Direct implementation ownership was explicitly granted. Source and native place contain thirteen active guns and twelve generated replacements; older candidate-only implementation blockers are historical. Keep archived originals and liked 1x/2x source optics. Current reload balance and framing are documented in roblox/WEAPON_PROTOTYPE.md.
