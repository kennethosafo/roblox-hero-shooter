"""Small lossless binary FBX reader/writer for static-mesh partitioning."""
from dataclasses import dataclass
import struct
import zlib

@dataclass
class Property:
    kind: str
    value: object

@dataclass
class Node:
    name: str
    properties: list
    children: list
    terminated: bool = False

    def child(self, name):
        return next((n for n in self.children if n.name == name), None)

SCALARS = {'Y':'h','C':'?','I':'i','F':'f','D':'d','L':'q'}
ARRAYS = {'f':'f','d':'d','l':'q','i':'i','b':'b','c':'b'}

class Document:
    def __init__(self, data):
        if not data.startswith(b'Kaydara FBX Binary  \x00\x1a\x00'):
            raise ValueError('Only binary FBX is supported')
        self.header = data[:27]
        self.version = struct.unpack_from('<I',data,23)[0]
        self.fmt,self.width = ('<QQQB',25) if self.version >= 7500 else ('<IIIB',13)
        def prop(offset):
            kind=chr(data[offset]); offset+=1
            if kind in SCALARS:
                fmt='<'+SCALARS[kind]
                return Property(kind,struct.unpack_from(fmt,data,offset)[0]),offset+struct.calcsize(fmt)
            if kind in ('S','R'):
                n=struct.unpack_from('<I',data,offset)[0];offset+=4
                return Property(kind,data[offset:offset+n]),offset+n
            if kind in ARRAYS:
                n,encoding,size=struct.unpack_from('<III',data,offset);offset+=12
                raw=data[offset:offset+size]
                if encoding:raw=zlib.decompress(raw)
                return Property(kind,list(struct.unpack('<'+str(n)+ARRAYS[kind],raw))),offset+size
            raise ValueError('Unsupported property type '+kind)
        def node(offset):
            end,count,_,length=struct.unpack_from(self.fmt,data,offset)
            if end==0:return None,offset+self.width
            cursor=offset+self.width
            name=data[cursor:cursor+length].decode('utf8');cursor+=length
            properties=[]
            for _ in range(count):
                p,cursor=prop(cursor);properties.append(p)
            children=[];terminated=False
            while cursor<end:
                child,cursor=node(cursor)
                if child is None:terminated=True;break
                children.append(child)
            if cursor!=end:raise ValueError('Invalid FBX node boundary')
            return Node(name,properties,children,terminated),end
        self.nodes=[];cursor=27
        while cursor<len(data)-self.width:
            item,cursor=node(cursor)
            if item is None:break
            self.nodes.append(item)
        self.footer=data[cursor:]

    def child(self,name):return next((n for n in self.nodes if n.name==name),None)

    def dumps(self):
        def prop(p):
            kind=p.kind;prefix=kind.encode('ascii')
            if kind in SCALARS:return prefix+struct.pack('<'+SCALARS[kind],p.value)
            if kind in ('S','R'):return prefix+struct.pack('<I',len(p.value))+p.value
            raw=struct.pack('<'+str(len(p.value))+ARRAYS[kind],*p.value)
            compressed=zlib.compress(raw)
            return prefix+struct.pack('<III',len(p.value),1,len(compressed))+compressed
        def node(n,offset):
            name=n.name.encode('utf8');properties=b''.join(prop(p) for p in n.properties)
            cursor=offset+self.width+len(name)+len(properties);children=[]
            for child in n.children:
                data=node(child,cursor);children.append(data);cursor+=len(data)
            if n.children or n.terminated:children.append(bytes(self.width));cursor+=self.width
            return struct.pack(self.fmt,cursor,len(n.properties),len(properties),len(name))+name+properties+b''.join(children)
        chunks=[self.header];offset=27
        for n in self.nodes:
            raw=node(n,offset);chunks.append(raw);offset+=len(raw)
        return b''.join(chunks)+bytes(self.width)+self.footer

def text(prop):return prop.value.decode('utf8',errors='strict')
