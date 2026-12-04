Historical preparation handoff. Superseded by unity-weapon-import-completion.md; saved place version 35.

Date / milestone / owner / branch: 2026-11-20 / weapon import preparation / Codex / existing branch.
Base SHA / head SHA: uncommitted; other working changes preserved.
Scope: user authorized importing five local Unity weapon packs into FPS SHOOTER; visual asset import, not combat implementation.
Changes: read-only FBX/archive inventory tool and manifest, import plan, PROGRESS.md; ignore derived staging folder. Source folders untouched; no binary asset payloads committed or extracted.
Validation: 34 main weapons, 162 unique FBX files; all canonical FBX archive payloads resolved to existing files. Binary FBX parser counted triangles and axis/unit metadata. Four distinct 512×512 palette pixel contents confirmed. One mesh (smg1, 48,440 triangles) exceeds documented 20,000-per-mesh limit. asset:read/write permission probes returned 200; creator account verified.
Blockers: source/staging upload-folder approval cannot be read or changed through MCP; user must confirm it. User approved lossless splitting; validated in memory as 18,000/18,000/12,440 triangles with all original faces, positions, normals, UVs, materials and transforms retained. Pilot SMG_F upload was rejected by the approved-upload-directory policy before an asset operation was created. Materials, source world dimensions and orientation need pilot verification before batch upload. No standalone license docs found; no legal compatibility certification.
Review verdict / SHA: inspection complete, import blocked on folder approval; uncommitted.
Next: approve source parent Assets and repo asset-imports staging directories; export the validated split only after staging permission is confirmed; pilot import, verify and batch deduplicated assets with persistent ID manifest. No uploads, scene edits, purchases, publish or merge occurred. Place remains saved version 30.
