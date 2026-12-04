# Safe local Blender launch

Use the preflight launcher instead of repeatedly starting Blender from a restricted process:

```sh
python3 tools/blender/safe_launch.py --check
python3 tools/blender/safe_launch.py -- overnight-output/miasma/Miasma.blend
```

The launcher verifies access to an actual Metal device before spawning Blender. If access is absent or unknown it exits without launching Blender, changing preferences, or touching scenes. This prevents the observed Blender 5.1.1 nil-device startup crash. It does not guarantee protection against unrelated Blender faults.

On 2026-11-20 this session sees zero Metal devices despite system_profiler reporting Apple M1 Pro with Metal support. Blender crashes in supports_barycentric_whitelist / metal_is_supported before Python executes. Factory startup did not resolve it; this build supports only the Metal backend. CPU rendering settings cannot fix a failure that happens before scene/script execution.

Open Blender normally from Finder in the logged-in Mac session. Recheck there before trying a build. Do not disable security protections, modify the installed Blender binary, or repeatedly retry the restricted launch. Do not run the refinement script over unsaved work: it clears its scene. A working normal GUI launch has not yet been observed in this session.

Evidence: https://projects.blender.org/blender/blender/issues/163272

Tests: python3 -m unittest discover -s tests -p test_blender_safe_launch.py -v
