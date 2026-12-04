#!/usr/bin/env python3
"""Preflight local Metal access before starting Blender. Never changes permissions."""
import argparse
import ctypes
import os
from pathlib import Path
import subprocess
import sys

DEFAULT_BLENDER=Path('/Applications/Blender.app/Contents/MacOS/Blender')

def metal_available():
    if sys.platform!='darwin':
        raise RuntimeError('This preflight is for macOS Metal builds of Blender')
    metal=ctypes.CDLL('/System/Library/Frameworks/Metal.framework/Metal')
    metal.MTLCreateSystemDefaultDevice.argtypes=[]
    metal.MTLCreateSystemDefaultDevice.restype=ctypes.c_void_p
    return bool(metal.MTLCreateSystemDefaultDevice())

def launch(binary,args,probe_only=False):
    if not binary.is_file() or not os.access(binary,os.X_OK):
        print(f'Blender executable unavailable: {binary}',file=sys.stderr)
        return 2
    try: available=metal_available()
    except (OSError,RuntimeError) as exc:
        print(f'Cannot verify Metal access; Blender was not launched: {exc}',file=sys.stderr)
        return 2
    if not available:
        print('Blender was not launched: no Metal device is accessible to this process.\n'
              'Blender 5.1.1 can crash during startup in this condition.\n'
              'Open Blender from Finder in the logged-in Mac desktop session, or run this launcher from your normal Terminal.\n'
              'No security settings, preferences, or model files were changed.',file=sys.stderr)
        return 3
    print('Metal device accessible.',flush=True)
    if probe_only:return 0
    # A successful probe avoids the observed nil-device failure, not every possible crash.
    return subprocess.call([str(binary),*args])

def main():
    p=argparse.ArgumentParser(description=__doc__)
    p.add_argument('--blender',type=Path,default=DEFAULT_BLENDER)
    p.add_argument('--check',action='store_true')
    p.add_argument('blender_args',nargs=argparse.REMAINDER)
    a=p.parse_args()
    args=a.blender_args
    if args[:1]==['--']:args=args[1:]
    return launch(a.blender,args,a.check)

if __name__=='__main__':sys.exit(main())
