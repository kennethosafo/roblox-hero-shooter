# Unity weapon import — completed with two PBR follow-ups

Target: FPS SHOOTER, place 126676433392842; creator user 3501523353. Saved Team Create version **35**, not game-published. User approved source/staging upload directories and recommended lossless SMG splitting.

## Result
- ServerStorage.WeaponAssets/{AR3,Guns,Pistol2,Pistol3,SMG2}: 34 main weapon models, all supplied attachment/ammunition variants grouped per pack, 477 MeshParts. Byte-identical source files reuse inventory identities; logical copies within different packs retain the appropriate pack palette.
- Workspace.WeaponImportReview: 34 labelled anchored display copies on the clear left side of spawn, X −12 to −42 and Z 8 to 38 studs. Ground and overlap checks performed before placing. Miasma and movement-course objects were not changed.
- Six Model uploads (one reused pilot plus five bundles), 32 Image uploads. All upload operations completed and were approved. Exact model, texture, operation IDs and source hashes: weapon-upload-status.json, prepared-weapon-bundles.json. Automatically created mesh IDs and assigned image IDs: weapon-final-validation.json. No automatic image uploads were observed from the bundle importer because bundle external texture nodes were omitted and explicitly repaired using original source maps.

## Geometry and appearance
SMG1 original 48,440 triangles split into 18,000 / 18,000 / 12,440 triangles, then reassembled at shared source transforms. Preserved positions, corner normals, UVs, all faces and materials; no decimation. Source files untouched. All imported mesh counts match the source/bundle targets.

The four newer packs use four distinct 512×512 palettes. Low Poly Guns uses 14 original diffuse/normal pairs. Unity C# scripts, shaders, scenes and prefab behavior were not imported as Roblox functionality. No combat or equip system added.

Newer packs scaled at authored numeric metres / 0.28 to studs (Unity metadata disables file scale). Low Poly Guns has oversized numeric geometry and was uniformly normalized to 0.002 metres per source unit before conversion to studs. This is a project fit adjustment, not a claim about the asset's real-world dimensions. All shape proportions retained. Source/import dimensions and per-item targets are recorded in the prepared bundle and Studio verification reports. Model bounding boxes pad very thin accessories to 0.05 studs even where actual MeshPart sizes are smaller; source topology is unchanged.

Pilot orientation checked against muzzle +Z, charging bolt +X, Y up. Display models turn 90° for side-on viewing. All parts anchored/noncolliding; no SpawnLocation obstruction. No default-grey palette omissions remain in the displayed weapons.

## Remaining appearance limitations
Studio initially reported content-representation generation and NetFail errors. SMG mesh recovered using its existing asset ID. Sniper diffuse images successfully downloaded on a Decal preload retry. Their combined SurfaceAppearance materials still rendered white after bounded retries. Both snipers now use original diffuse maps via TextureID; original SurfaceAppearance objects and normal-map IDs are preserved in PendingPBRMaterial folders / PendingNormalMap attributes. Normal detail is pending for these two weapons. Other normal maps are assigned; exhaustive close-up visual approval of every accessory remains with the user.

Package links remain on imported collections/pilot. Texture, scale, grouping and anchoring repairs are local to this place. Reinserting raw uploaded assets or updating packages can overwrite these repairs. No package republish or unlink performed.

## Validation and boundaries
477 library meshes; 34 main models and 34 review displays; zero missing texture assignments, zero unanchored meshes, zero imported scripts. Binary FBX roundtrip and all-face split assertions passed; bundles below 20 MB and each mesh below the documented 20,000 triangle limit. Representative gallery, SMG split, palette weapons and sniper fallback screenshots inspected. No multiplayer or combat tests apply to this static import.

No purchases, paid APIs, installs, automatic merges or game publishing. Original Unity folders unchanged; derived binary bundles/palettes only in ignored asset-imports/. Local Git work remains uncommitted on the existing branch alongside earlier work. Next bounded task: user chooses a first weapon and authorizes FPS equip/handling; sniper PBR recovery remains a separate small visual repair.
