2026-11-29 / small public queue unblock / Codex / codex/phase-0-collaboration; uncommitted working tree.
Scope: two separate solos stuck on Searching / Global.
Changed: PlaytestConfig GlobalMatchmaking=false; PlaytestService queue scope THIS SERVER; PlaytestLobby labels NEED 2 SQUADS; flow docs/status.
Behavior: ready opponents in the same server use the proven local queue with a five-second batch. Cross-server matchmaking intentionally disabled for this small test; users in different instances must join each other.
Evidence: live queue read showed zero tickets, so prior failure cause unresolved. Hash-map read permission absent. No bypass attempted. Native two-client test formed two solo squads in one match after 5.241s, duration120s; changed sources compile. Temporary native QA script removed.
Pending: user publish and testers rejoin the same new server. Global bridge diagnosis/live validation remains outstanding. No automatic publication, restart, purchase or merge.
