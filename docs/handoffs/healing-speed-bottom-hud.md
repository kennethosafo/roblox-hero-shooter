# Healing slowdown and bottom HUD

2026-11-27 / Codex / codex/phase-0-collaboration / base 6fcd854 / uncommitted.
Scope: slow running while healing and dock bottom HUD to screen bottom.
Changes: MovementController, MovementServer, SurvivalService and InventoryHUD. Healing/shield use blocks sprint at walk speed and caps existing horizontal momentum. Sliding cannot begin during supply use; use cannot begin mid-slide. Normal sprint returns on completion/cancellation. HUD uses actual ScreenGui dimensions with bottom/side docking and a centred inventory.
Validation: native W+Shift/H/N with continuous sampling recorded 28→18→28. Completed cell restored 25 shield. Final docking gaps ~5px vitals/item, 13–14px ability/weapon cards at 939×732; no errors. Initial tool snapshot after completion was not counted as a healing-speed check.
Saved Team Create 101, Edit. Temporary fixtures removed by stopping Play. No publish/merge/spend/install. User feel/layout approval pending.
