Date / milestone / owner / branch: 2026-11-29 / floor shimmer / Codex / codex/phase-0-collaboration
Base/head: uncommitted existing working tree.
Scope: remove coplanar road/foundation faces and thin metallic floor grids causing shimmer.
Changed: roblox/studio/RepairPOIFloors.luau; combat-pois.snapshot.json.zstd; PROGRESS.md. Original 344 road parts + 42 grid strips archived in native ServerStorage.BeforeFloorSurfaceRepair. Footprints rebuilt as 161 merged, disjoint pavement rectangles with separated elevations and matte material. Buildings, terrain, spawn locations and characters untouched.
Validation: zero pavement overlap pairs; low-angle/overview screen inspection. 14/15 spawn path checks passed. Echo Spawn1→3 NoPath also reproduced with original roads restored and replacement removed; remains an existing navigation limitation. Still captures do not certify temporal aliasing on every graphics configuration.
No publishing, purchases, installations or merge. Final creative approval remains with user.
