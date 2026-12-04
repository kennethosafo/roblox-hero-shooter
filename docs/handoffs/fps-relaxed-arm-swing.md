Date / milestone / owner / branch: 2026-11-20 / relaxed FPS arm swing / Codex supervised / codex/phase-0-collaboration.
Base SHA / head SHA: uncommitted working tree; earlier changes preserved.
Scope and acceptance criteria: user-approved relaxed arms out of view at rest; intermittent lower-frame walk swing, stronger/faster sprint swing; preserve loved Miasma geometry/materials.
Changed files and behavior: roblox/client/HeroViewmodel.client.luau, PROGRESS.md, DECISIONS.md, roblox/README.md. Relaxed shoulder/elbow targets replace raised guard; opposing phase/speed-based movement and smooth settling retained. Existing special movement pose overrides preserved.
Validation: idle screenshot shows clear view. Projected hand bounds below frame at idle (~2.56 viewport heights), walk visible 6/35 samples (top minimum .890), sprint 12/35 (.565), and both return below frame after stop (~2.55–2.57). Console clean. Saved FPS SHOOTER version 22, Edit mode; not published.
Blockers / risks / decisions: visual feel review pending; authored finger grips remain separate unfinished work. This check uses bounds and screenshots, not an AAA animation-quality certification.
Review verdict / SHA: supervised behavioral check passed; uncommitted.
Next bounded task: user playtest of idle/walk/run presentation; no new gameplay or asset changes authorized by this refinement.
