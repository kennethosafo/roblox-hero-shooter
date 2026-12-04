# World locomotion

WorldLocomotion renders v3 player bodies on each observer, independently of the approved first-person viewmodel. The movement controller still supplies the original LocalGait* timing for first-person arms, camera code and unchanged movement physics. Only the world pose block consumes the new solver. CharacterHolding applies weapon/item hand contacts after locomotion and delegates free hands to the new world cycle.

New walk/run key curves separate foot contact, load, passing/recovery and push-off. Curves run in foot space and retarget through measured hip/knee/ankle offsets, with sole-roll compensation. Pelvis and chest counter-motion and contralateral free arms use the separate cycle. Slide blends to an asymmetric extended-lead-leg pose while the existing physical hip lowering stays unchanged. Crouch and zipline keep existing poses.

References consulted: [Animation Mentor walk tutorial](https://www.animationmentor.com/blog/tutorial-animating-human-walk-cycle/) and [run tutorial](https://www.animationmentor.com/blog/animating-dynamic-run-cycles/). Used as body-mechanics guidance; no animations or footage copied. Runtime joint transforms follow the existing PreAnimation restore / PreSimulation pose ordering.

This is handcrafted procedural animation, not a new uploaded motion-capture library. Foot trajectories are character-relative, not persistent ground-space foot locks. Fast game movement can still cause skating; slopes and true multiplayer observation need further validation and user visual approval.

Play-only fixture: tests/WorldLocomotionReview.client.luau. Do not add it to the Rojo tree. Install into PlayerScripts during Play for isolated front/side/rear inspection; stop Play to remove it. Native player sequence preview: ../references/world-locomotion-review.mp4.
