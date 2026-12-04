"""Create a precise antialiased circular scope mask using only the standard library."""
import math, struct, zlib
from pathlib import Path
ROOT=Path(__file__).resolve().parents[2]
def chunk(kind,data):return struct.pack('>I',len(data))+kind+data+struct.pack('>I',zlib.crc32(kind+data)&0xffffffff)
n=1024;radius=n*.48
rows=bytearray()
for y in range(n):
 rows.append(0)
 for x in range(n):
  d=math.hypot(x+.5-n/2,y+.5-n/2)-radius
  alpha=round(255*max(0,min(1,d+.5)))
  rows.extend((0,0,0,alpha))
raw=b'\x89PNG\r\n\x1a\n'+chunk(b'IHDR',struct.pack('>IIBBBBB',n,n,8,6,0,0,0))+chunk(b'IDAT',zlib.compress(rows,9))+chunk(b'IEND',b'')
for path in [ROOT/'asset-imports/scope-mask.png',ROOT/'references/ui/scope-mask.png']:
 path.parent.mkdir(parents=True,exist_ok=True);path.write_bytes(raw)
print('Scope mask:',len(raw),'bytes; 1024x1024 RGBA; transparent optical centre')
