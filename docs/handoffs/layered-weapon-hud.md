# Layered weapon HUD

2026-11-27 / Codex / codex/phase-0-collaboration / base 6fcd854 / uncommitted.
Scope: replace the bottom-right text panel using the supplied reference and the user's softer UI direction.
Changes: WeaponHUD shared UI module, InventoryHUD integration and Rojo mapping. Selected gun appears in front with model silhouette, supported attachment badges, magazine/reserve counts and ammo colour. Second weapon stays behind with its own attachment badges. Stowed weapons retain the last selected foreground slot. Empty slots clear stale data; reserve-fed energy weapons expose heat.
Validation: native switch, stow, fire, reload, single/empty loadouts and inventory-open checks passed. Reviewed screenshot and final spacing. Console clean. Saved Team Create version 97, Edit; no publishing/merge. Original source assets preserved; previews use temporary clones.
Risks: single-client UI validation; final creative approval remains with user.
Next: authorized user feedback on HUD readability/placement.
