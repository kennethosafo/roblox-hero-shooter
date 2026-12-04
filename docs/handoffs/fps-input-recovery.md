# FPS input recovery

Date: 2026-11-20. Owner: Codex. Branch: codex/phase-0-collaboration; source changes uncommitted.

User reported no movement and confusion about the Miasma display. Reproduced W held with zero movement while GuiService.MenuIsOpen was true; reviewed stale event-based focus/menu gating.

Changed roblox/client/MovementController.client.luau: explicit click-to-play/resume capture, live keyboard polling and menu-state reads, frame-based mouse delta, recapture settling, and physics-friendly AlignOrientation for body yaw. Added a preview label to Miasma in Studio; did not replace the player character.

Validation: fresh spawn requires capture, click then W moves ~16 studs/s; ESC releases capture, closing menu and clicking Resume recovers movement; sampled sprint reaches ~27 with matching server state. No final-session controller errors. Human play-feel remains to assess. Saved FPS SHOOTER version 9, not published; left Edit mode.

Next: user presses Play, clicks the visible capture button and checks keyboard/mouse feel. Separate approval needed to make Miasma playable; no skins decision or merge made.
