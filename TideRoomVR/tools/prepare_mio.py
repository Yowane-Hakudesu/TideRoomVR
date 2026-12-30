"""Expand the handmade ink-width channel for Godot; keep the source GLB intact."""
import sys,json,pathlib,struct,numpy as np
P=pathlib.Path(__file__).resolve().parents[1]
src=pathlib.Path(sys.argv[1]) if len(sys.argv)>1 else P.parent/'WhaleMaid_Blender/game/Mio.glb'
data=src.read_bytes()
jl=struct.unpack_from('<I',data,12)[0]; j=json.loads(data[20:20+jl])
blob=bytearray(data[28+jl:])
# Surface codes for the shared VR shader. One draw per deforming channel.
SURFACE=['generic','skin','cheeks','eye','gloss','liner3d','lip','mouth','ivory','water','flush','velvet','hair','fabric','lace','satin','fin','gold','thread','gem','paint','line','luster','fiber']
for mesh in j['meshes']:
 p=mesh['primitives'][0]
 a=j['accessors'][p['attributes'].pop('_INK')]
 b=j['bufferViews'][a['bufferView']]
 ink=np.frombuffer(blob,dtype='f',count=a['count'],offset=b['byteOffset']).copy()
 # The original vertex paint is linear. Store higher-precision dark tones by encoding to sRGB.
 ca=j['accessors'][p['attributes']['COLOR_0']];cv=j['bufferViews'][ca['bufferView']]
 colors=np.frombuffer(blob,dtype='<u2',offset=cv['byteOffset'],count=ca['count']*4).reshape(-1,4)
 orig=colors[:,:3]/65535
 colors[:,:3]=np.rint(np.clip(np.where(orig<=.0031308,orig*12.92,1.055*orig**(1/2.4)-.055),0,1)*65535)
 del colors
 tag=np.zeros_like(ink)
 for region,style in zip(mesh['extras']['regions'],mesh['extras'].get('surfaces',[])):
  first,n=region[1:3]
  if style in SURFACE:tag[first:first+n]=SURFACE.index(style)/32.
 packed=np.stack([ink/.004,tag],axis=1).astype('f').tobytes()
 p['attributes']['TEXCOORD_1']=len(j['accessors'])
 j['accessors'].append(dict(componentType=5126,type='VEC2',count=a['count'],bufferView=len(j['bufferViews'])))
 j['bufferViews'].append(dict(buffer=0,byteOffset=len(blob),byteLength=len(packed),target=34962))
 blob.extend(packed)
j['buffers'][0]['byteLength']=len(blob)
if 'facialTints' in j['extras']:
 (P/'game/actor/mio_colors.gd').write_text('# Generated from source/expressions.py\nextends RefCounted\nconst TINT = '+json.dumps(j['extras']['facialTints'],ensure_ascii=False,indent=1)+'\nconst BULK = '+json.dumps(j['extras'].get('cheekVolume',{}),indent=1)+'\n',encoding='utf8')
meta=json.dumps(j,ensure_ascii=False,separators=(',',':')).encode()
meta+=b' '*((-len(meta))%4)
(P/'game/art/mio.glb').write_bytes(struct.pack('<4sIII4s',b'glTF',2,28+len(meta)+len(blob),len(meta),b'JSON')+meta+struct.pack('<II',len(blob),0x004E4942)+blob)

