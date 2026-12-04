# Backpack tiers and compact HUD

2026-11-27 / Codex / codex/phase-0-collaboration / base 6fcd854 / uncommitted.
Scope: smaller white starting backpack, blue/purple collectible upgrades, clearer quick-use labels and smaller UI.
Changed: SurvivalConfig, WeaponInventory, WeaponService, SupplyVisual, BuildSurvivalLoot, InventoryHUD and existing survival QA fixture's dynamic-capacity expectation. White/blue/purple capacities 8/12/16. Shared server capacity protects ammo, supplies and spare attachments. Upgrade-only pickups preserve inventory; duplicates/downgrades rejected. Slots unlock in inventory as capacity grows.
Presentation: gameplay HUD at 78%, menu at 90%; explicit 4 Shield cell / 5 Health pack labels. Native bag models are generated locally.
Validation: capacity, mixed/partial-stack, overflow, upgrade/downgrade and snapshot checks; actual Blue/Purple collection yielded 12/16. First teleport-based pickup test was invalidated by client physics and repeated atomically; no failed pickup counted as a pass. Inspected white locked slots and smaller HUD; no runtime console errors.
Saved version 98, Edit. Temporary QA was Play-only. No publish/merge/purchase/install. Final creative acceptance pending.
