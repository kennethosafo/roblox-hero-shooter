# Miasma v2 round-trip audit — 2026-11-27

**Updated after repair:** inspecting the complete existing model asset clarified the diagnosis. Raw MeshSize/FBX Geometry axes alone are not a reliable world-space validation for this skinned import. The complete asset renders correctly; its 17 source bones are represented by 15 imported Motor6Ds plus two root Bones. The broken installation discarded those matching part origins, joint frames and root hierarchy during mesh swapping. For example, the imported UpperTorso waist C1 X is approximately -.00819 versus -.69380 on the reused v1 joint; shoulder C0 X values differ by the same approximately .6856 studs. The repair retains the complete import and adapts that rig to the gameplay root/socket conventions. Earlier dimension comparisons below are observations, not proof of a malformed FBX. See miasma-complete-import-repair.md.

Owner: Codex. Branch codex/phase-0-collaboration, uncommitted. Read-only diagnosis of active templates and local export; temporary comparison clones removed. No source character replaced, asset uploaded, game published or Blender file overwritten.

## Confirmed findings

- `Miasma_v2.fbx` is binary FBX 7400 with 17 LimbNode bones and 255 skin Cluster records (15 meshes × 17 bone groups). Export and rig reports pass their weight-count checks. Those checks do not validate a Roblox round trip.
- PROGRESS records installation by swapping the imported meshes into a v1 character clone, retaining its R15 joints and equipment. Both active StarterCharacter and ServerStorage.HeroCharacters.Miasma carry BodyVersion=2; v1 backups remain intact.
- The installed v2 has zero Bone instances, fifteen AnimationConstraints. This is not by itself proof that an R15 rig is invalid; the original also has zero Bone instances. It does establish that the FBX bone hierarchy is not present as an imported Bone rig in the installed template.
- Intended dimensions in `v2_report.json` explicitly use Roblox X/Y-up/Z order. Installed mesh dimensions and raw FBX Geometry bounds instead match the other Y/Z order on several parts:

| Part | Intended Roblox XYZ (studs) | Installed MeshSize XYZ |
|---|---|---|
| UpperTorso | 1.90, 1.59, 2.28 | 1.898, 2.284, 1.589 |
| Head | 1.27, 1.36, 1.56 | 1.271, 1.557, 1.357 |
| RightFoot | .86, 1.40, .58 | .858, .583, 1.404 |

- FBX contains an armature object rotation near -90° X; its bind/rest transforms matter. Mesh-part swapping must not discard these transforms or assume unchanged local origins after proportion changes and isolated-geometry cleanup.
- Corresponding constraint anchor pairs align within approximately .000003 studs in Edit for v1, active v2 and StarterCharacter. Disconnected joint endpoints are not the explanation for the visible rest-geometry mismatch.
- Side-by-side loaded comparison shows displaced/misshapen torso and leg geometry on v2 despite aligned joint anchors. First screenshot caught unloaded mesh assets and is not evidence of missing geometry. Subsequent flat-material/double-sided/material-restoration checks showed meshes load; normals/materials were not established as the cause.
- The rebuild has only the standard 17-bone skeleton. Its rig script explicitly defers fingers. Re-rigging the body therefore does not add item-specific finger articulation. Existing pose code and item offsets also need fitting to changed limb lengths; Claude's progress entry notes med/shield offsets remain from v1.

## Repair direction

Keep v1 and Blender source intact. Validate a complete imported candidate in isolation, preserving object/bind transforms, skinning and the skeleton together. Compare rest mesh bounds, origins, handedness, joint frames and materials against Blender before substituting a playable character. If choosing a mesh-swap R15 pipeline instead, bake each mesh into the intended Roblox part-local frame and regenerate the matching attachments/joint frames consistently. Do not blindly rotate joint offsets or stretch MeshPart.Size to mask the mismatch. Then fit real rifle/frag/cell/battery/med poses and test deformation from front and sides. Add properly weighted finger bones or authored hand shapes for fine wrapping.

## Validation limits

Inspected scripts/reports, parsed FBX geometry and hierarchy directly, inspected active Studio templates and v1 backups, checked anchor alignment and rendered temporary comparisons. Blender safe-launch preflight reported no accessible Metal device; Blender was not launched and deformation was not rerun. A complete imported FBX candidate and its import settings were not available in the active DataModel, so the exact operation that discarded/misapplied transforms still needs tracing during reimport.
