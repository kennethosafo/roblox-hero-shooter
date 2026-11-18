# Local coordinator setup handoff

Date: 2026-11-18. Owner: Codex. Branch: codex/phase-0-collaboration. Base: 9cc76d5. Head: uncommitted; includes earlier Phase 0 corrections.

Scope: documentation-only local collaboration infrastructure. Added collab wrapper, Python coordinator, guide, tests and ignore rules. Updated agent/collaboration instructions to describe automatic file-queue exchange. No gameplay, modeling or tool installation.

Capabilities inspected: Claude Code 2.1.197 print/JSON/schema/budget/tools controls; Codex CLI 0.155.1 exec/schema/read-only sandbox; gh and launchctl. Claude logged out, gh authentication invalid, Codex logged in via ChatGPT.

Validation: 15 tests pass, including real temporary Git worktree/commit/push with mocked agents/PR operations; dry-run CLI queue completed; diff whitespace check passed. No paid AI calls or actual PR creation. launchctl bootstrap returned error 5; scheduler remains unloaded. Stop confirms no loaded service.

Safeguards: serial file lock; persistent crash-blocked states; isolated allowlisted documentation edits; three-cycle cap; per-call timeout and cumulative AI runtime; daily call/reservation caps; Claude budget flag. Codex dollar reservation is not a hard billing cap. No merge command.

Next: review/commit infrastructure, authenticate in Terminal, configure safeguards, run start --dry-run in the GUI session, then stop and start live with a bounded documentation task. Full live CLI compatibility and GitHub PR flow remain unverified. Modeling/gameplay remain unauthorized.
