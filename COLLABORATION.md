# Collaboration protocol

## Ownership and shared specifications
The user owns scope, creative decisions, and milestone approval. Codex is architect, reviewer, and coordinator. Claude Code implements authorized milestones. Communication happens through Git documents and concise handoffs. The user-authorized local coordinator now exchanges structured results and feedback through an ignored file queue; see tools/coordinator/README.md. It can process bounded documentation tasks only.

Read MASTER_PLAN.md, DECISIONS.md, PROGRESS.md, this file, and the approved image before planning work. MASTER_PLAN.md defines scope; DECISIONS.md records approved changes; PROGRESS.md records observed status. Proposed changes must be labeled proposed until approved. Resolve conflicts explicitly rather than silently changing specifications.

## Branches and concurrent work
- Keep main as the reviewed baseline. Use codex/<milestone>-<topic> for architecture/review documents and claude/<milestone>-<topic> for implementation.
- One owner per task and branch. Record owner, scope, base SHA, and allowed files in the milestone handoff before work starts.
- Never switch branches underneath another active session in the same checkout. Use separate Git worktrees for concurrent work, or work sequentially.
- Fetch before branching when network and permissions allow; start from the accepted main commit. Make small, descriptive commits. Never force-push shared history.
- Review a PR or a precise base-SHA-to-head-SHA diff. Do not merge uncommitted work. Re-review changes made after review.
- Codex records pass, changes requested, or blocked with evidence. User approval releases the next milestone; a review pass alone does not authorize modeling or gameplay.
- Merge reviewed work into main, update status and decisions, and have the next owner sync to that commit. Remote branch protection is recommended but has not been configured.

## Milestone gates
| Milestone | Deliverables | Review evidence |
|---|---|---|
| Phase 0 | Shared specifications, exact approved image, collaboration protocol, unresolved decisions | Document consistency, image provenance, Git diff, user scope approval |
| Phase 1, pending authorization | Miasma concept/model/rig/import proof | Editable source, reproducible exports, image comparison, deformation/import results, performance evidence |
| Later phases, pending authorization | Scope from MASTER_PLAN.md, one bounded milestone at a time | Relevant tests, Studio playtests, replication/security checks, profiling, screenshots/video |

Use applicable evidence only; documentation work does not require a Studio import. Do not invent performance results or mark unrun checks as passed. Decide camera and rig requirements before authorizing dependent asset production. Resolve kits before implementing abilities.

## Handoff template (maximum 250 words)
Date / milestone / owner / branch:
Base SHA / head SHA (or explicitly uncommitted):
Scope and acceptance criteria:
Changed files and resulting behavior:
Validation performed and results:
Blockers, risks, and pending decisions:
Review verdict and reviewed SHA (reviewer fills in):
Next bounded task and authorization status:

Save milestone handoffs under docs/handoffs/. Update PROGRESS.md and DECISIONS.md when status or approved decisions change. Keep speculative architecture out of approved decisions.

## Asset handling
Import the exact approved lineup to references/character-lineup.png and record its source and SHA-256. Do not regenerate it. Review the ZIP inventory before extracting; preserve original specification text and document subsequent amendments. Decide Git LFS strategy before adding large Blender or export files. Do not install tools during Phase 0.
