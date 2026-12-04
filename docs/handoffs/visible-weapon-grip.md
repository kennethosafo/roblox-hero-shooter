# Visible weapon grip correction

Date / milestone / owner / branch: 2026-11-25 / supervised weapon grip / Codex / codex/phase-0-collaboration.

Base SHA: 6fcd85475939e84b501fa4e77cb66ba628077970. Changes uncommitted; existing shared checkout preserved.

Scope: fix visible weapon holding using Miasma's original gloves. No replacement gun/scope generation.

Result: native palm contact frames replace centre-of-hand offsets. Body placement uses shoulder midpoint rather than offset torso origin. Grip/support markers fit separate pistol grips, underbarrels, foregrips and pistol holds. Forward FPS rig framing and downward elbow preference improve arm placement. World gun stays right-hand welded; presentation scale is independent of authoritative FPS muzzle markers.

Baked original-glove curl variants preserve textures and source skinning. Relaxed originals restore outside weapon holding. Source samples, GLB baker, asset manifest and Studio reconstruction script are included. Runtime EditableMesh path was removed after the disabled API blocked it; no setting changed. Two Model assets created and updated once each; no image uploads or paid generation.

Validation: 70 rendered variants; contact error <.000082 studs, sampled sight error <1 px. 1,481 shared and 600 actual server checks passed; hit-line error <.000039 studs. Runtime glove restoration passed. Rifle hip/ADS/world, SMG and pistol captures inspected. Final console clean. Team Create version 66 saved, not published; Edit mode; Play fixtures removed.

Review: functional checks pass; human art/feel approval pending. Baked fingers are not independently animated. Bespoke gun/reload animation, third-person aim pitch and remote-client validation remain unfinished. Nothing merged.
