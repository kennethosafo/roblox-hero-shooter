# Static weapon import utilities

The import is already completed in FPS SHOOTER version 35. Do not rerun uploads: persistent IDs/operations are in docs/imports/weapon-upload-status.json.

- inventory.py: read-only scan of the five supplied source packs. Regenerates the original inventory snapshot; do not use its original status string as current upload status.
- fbx_binary.py: typed binary FBX reader/writer preserving static object data and connections.
- split_smg.py: in-memory static-mesh split validation; optional --report path writes metadata, not binary assets. Verifies every corner, position, normal, UV and material. No Blender required.
- prepare_bundles.py: writes derived static FBX bundles and four palette files into the user-approved, ignored asset-imports/ directory. Never modifies sources. Omits Unity animation and external texture/video nodes, preserving static geometry/model/material connections. Texture assignments are repaired in Studio. Requires existing NumPy; no packages installed.

Studio Edit-mode repair and validation scripts are in roblox/weapon-import/. Organize and display scripts are one-shot operations and deliberately refuse to overwrite existing WeaponAssets / WeaponImportReview. The organizer embeds the completed import's exact asset IDs and project scale choices. validate-imports.luau is read-only and safe to rerun. Final live report: docs/imports/weapon-final-validation.json.

A subsequent manual inspection shortened gallery labels and added diffuse-only fallbacks for sniper1 and sniper2, whose PBR material packs failed to render. Their original materials remain under PendingPBRMaterial and normal-map IDs in PendingNormalMap attributes. Those post-import repairs are described in the completion plan; rerunning the one-shot organizer is not a recovery action.

Package links remain. Reinsert/update can undo this place's texture/scale/grouping repairs. Never republish, unlink, merge, buy credits, enable billing, or implement combat as an automatic import follow-up.
