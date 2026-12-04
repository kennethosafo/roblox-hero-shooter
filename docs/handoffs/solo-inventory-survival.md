# Solo inventory and survival

2026-11-27 / Codex / codex/phase-0-collaboration / base 6fcd854 / uncommitted.

Scope: per-gun attachment policy, solo health/shield HUD, two weapon slots with compatible attachment positions, backpack, native supply pickups and timed recovery. Subsequent user feedback requests softer, friendlier UI; rounded slate-blue cards, mint accents, lighter typography and native model previews replace the initial square presentation.

Controls: Tab or B opens inventory; 1/2 selects weapons; click a compatible attachment slot for stored options; click supplies to use; right-click backpack items to drop; G cycles the quick item; H uses the selected supply; N cancels use. F picks up world loot. Empty weapon slots have no attachment positions. Inventory releases the cursor and pauses movement/fire input.

Server owns inventory counts, stack capacity, healing timers, damage, shield overflow and EVO progression. Consumables cost one item only after completion. Damage, death, switching or cancellation interrupts use. Default passive health regeneration is disabled for supply-based recovery. The free-standing lab prompt explicitly offers 25 damage for testing.

6x is sniper-exclusive. Per-weapon optic/muzzle/grip rules share one policy for pickup, equip, visuals and damage modifiers. Incompatible/spare attachments can be stored. Original weapons/optic assets are preserved.

Tactical/ultimate HUD and level-up indicators are included as presentation; tactical/ultimate abilities and selectable upgrade effects remain unimplemented and are labelled accordingly. No teammates, account persistence, purchases, installations, publication or merge.

Validation and saved version: see PROGRESS.md. Test fixtures are Play-only. Final art/feel acceptance belongs to the user.
