# Environment sources — 2026-11-29

| Asset | ID | Use |
| --- | --- | --- |
| Generated armored portal bay | 86937258907911 | Preserved source kit; final opening trim was removed with the user's simplification |
| Generated military cargo cover | 120894967979603 | Detailed hard cover and spawn sightline baffles |
| Generated filtration skid | 108940638337459 | Containment machinery |
| Generated signal kiosk | 102305068944633 | Military/signal utility props |
| Generated wall cladding | 120990811331732 | Shared modular steel façades/interiors |
| PolyHaven Modular Industrial Pipes01, Elttob | 12308956771 | Free Creator Store mesh pipe kit; small pressure manifolds in containment |
| Industrial system modular set, rubyonekenobi | 9561267430 | Inspected, script removed, retained in ServerStorage; not used in final POIs |
| Free glass shatter recording, Robloxianr6o6c6m1y | 139826391278483 | Deferred interaction service only; no active panes or playback hooks |

Creator Store source links:
- https://create.roblox.com/store/asset/12308956771
- https://create.roblox.com/store/asset/9561267430
- https://create.roblox.com/store/asset/139826391278483

Generated layout tags: Vanguard RBXAI-GeneratedLayout-f6ed8feec7e5; Echo RBXAI-GeneratedLayout-bc5d04b6ee7b; Miasma RBXAI-GeneratedLayout-31d5e882cfdc. The first extra wall-panel generation failed asset upload; the successful replacement is the ID above. No paid service or purchase. Native generated sources are archived in ServerStorage.POIGeneratedSources. The current edited layouts are saved in the place and in the property snapshot.

## Landscape expansion / BREAKLINE

- Free Creator Store **Rock Pack**, asset **8421400545**, creator **RedWood Roleplay GROUP**: https://create.roblox.com/store/asset/8421400545 . Inserted into ServerStorage first; inspection found zero scripts/package links. Source retained as `ServerStorage.RedwoodRockPackSource` with attribution metadata. Thirteen usable mesh variants; bridge excluded. 138 meshes placed across the three arenas, preserving source texture assets and using hull collision. UI footer credits the rock artist.
- Grass, leafy grass, dirt circuit, mud, sandstone, and basalt use native Roblox Terrain materials. Landscape generation is deterministic, and pre-write TerrainRegion backups are retained in `ServerStorage.BeforePOILandscape`.
- Existing wall-kit layers were separated and shared edges trimmed to eliminate coplanar faces. Original mesh transforms and sizes are retained as attributes; unmodified kit sources remain archived. The same corrected kit dresses the spawn screens.
