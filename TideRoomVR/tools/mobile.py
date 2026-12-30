"""Replace the body payload on an independent copy of the full character scene.
The standalone build can skip loading the heaviest mesh on startup. Keep the
original inverse binds, every animation sampler, and all three face layers.
"""
from pathlib import Path
import json,struct
art=Path(__file__).resolve().parents[1]/'game/art'
def load(name):
    d=(art/name).read_bytes()
    n=struct.unpack_from('<I',d,12)[0]
    return json.loads(d[20:20+n]),memoryview(d)[28+n:]
def body(doc):
    p=doc['meshes'][0]['primitives'][0]
    return dict(p['attributes'],indices=p['indices'])
def save(g,data):
    g['buffers'][0]['byteLength']=len(data)
    s=json.dumps(g,ensure_ascii=False,separators=(',',':')).encode('utf-8')
    s+=b' '*(-len(s)%4)
    return struct.pack('<4sIII4s',b'glTF',2,28+len(s)+len(data),len(s),b'JSON')+s+struct.pack('<II',len(data),0x004e4942)+data
def main():
    g,src=load('mio.glb')
    lite,geo=load('mio_lite.glb')
    assert g['skins']==lite['skins']
    assert [n.get('name') for n in g['nodes'][:len(lite['nodes'])]]==[n.get('name') for n in lite['nodes']]
    assert body(g).keys()==body(lite).keys()
    changed={}
    for key,idx in body(g).items():
        target=g['accessors'][idx]['bufferView']
        channel=lite['accessors'][body(lite)[key]]
        changed[target]=lite['bufferViews'][channel['bufferView']]
        g['accessors'][idx]=dict(channel,bufferView=target)
    g['meshes'][0].pop('extras',None)
    data=bytearray()
    for i,v in enumerate(g['bufferViews']):
        info=changed.get(i,v)
        offset=info.get('byteOffset',0)
        g['bufferViews'][i]=dict(info,byteOffset=len(data))
        data+=(geo if i in changed else src)[offset:offset+info['byteLength']]
        data+=bytes(-len(data)%4)
    target=art/'mio_mobile.glb'
    target.write_bytes(save(g,data))
    print('Mobile:',target.stat().st_size,'bytes,',len(g['animations']),'clips,',len(g['meshes']),'meshes')
if __name__=='__main__':main()
