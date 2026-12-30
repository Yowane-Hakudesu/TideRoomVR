// Secondary geometry for standalone headsets. Keep the close-up facial mesh intact.
import {readFileSync,writeFileSync} from 'node:fs';
import {pathToFileURL,fileURLToPath} from 'node:url';
import {join,resolve} from 'node:path';
const base=fileURLToPath(new URL('../',import.meta.url));
const lib=process.env.MESHOPT || join(base,'../WhaleMaid_Blender/work/verify/node_modules/three/examples/jsm/libs/meshopt_simplifier.module.js');
const {MeshoptSimplifier:S}=await import(pathToFileURL(resolve(lib)));
await S.ready;
const root=join(base,'game/art');
const Type={5121:Uint8Array,5123:Uint16Array,5125:Uint32Array,5126:Float32Array};
const Dim={VEC2:2,VEC3:3,VEC4:4,MAT4:16,SCALAR:1};
const targets=(process.argv[3]?process.argv[3].split(','):['mio','cove','coast']).flatMap(id=>id==='mio'?['mio','mio_far']:id==='hands'?['palm_right','palm_left']:[id]);
let mirror=null;
for(const label of targets){
 const far=label==='mio_far',key=far?'mio':label;
 const blob=readFileSync(join(root,key+'.glb')), body=key==='mio',hand=key.startsWith('palm_');
 const size=blob.readUInt32LE(12);
 const json=JSON.parse(blob.subarray(20,20+size).toString());
 const out=structuredClone(json);
 out.accessors=[];out.bufferViews=[];
 if(body){delete out.animations;delete out.extras;out.meshes.length=1;while(out.nodes.at(-1).mesh>0){out.nodes.pop();out.scenes[0].nodes.pop();}}
 const arrays=[];
 let pointer=0,start=0,end=0;
 function get(a){
  let info=json.accessors[a],b=json.bufferViews[info.bufferView];
  return new Type[info.componentType](blob.buffer,blob.byteOffset+28+size+(b.byteOffset||0)+(info.byteOffset||0),Dim[info.type]*info.count);
 }
 function add(a,values){
  let info={...json.accessors[a]};
  const dim=Dim[info.type],n=values.length/dim;
  info.count=n;
  if(info.max){
   info.max=Array(dim).fill(-Infinity);info.min=Array(dim).fill(Infinity);
   for(let i=0;i<values.length;i++){
    info.max[i%dim]=Math.max(info.max[i%dim],values[i]);
    info.min[i%dim]=Math.min(info.min[i%dim],values[i]);
   }
  }
  const b={...json.bufferViews[info.bufferView],byteOffset:pointer,byteLength:values.byteLength};
  const bytes=Buffer.from(values.buffer,values.byteOffset,values.byteLength);
  arrays.push(bytes);pointer+=bytes.length;
  if(pointer%4){arrays.push(Buffer.alloc(4-pointer%4));pointer+=4-pointer%4;}
  info.bufferView=out.bufferViews.push(b)-1;
  return out.accessors.push(info)-1;
 }
 if(body||hand)add(0,get(0));
 for (const mesh of out.meshes){
  const p=mesh.primitives[0],m=p.attributes,pos=get(m.POSITION),normal=get(m.NORMAL),col=get(m.COLOR_0),uv2=get(hand?m.TEXCOORD_0:m.TEXCOORD_1),ix=get(p.indices);
  const scale=body?65535:255;
  const skin=hand?get(m.WEIGHTS_0):null,joint=hand?get(m.JOINTS_0):null;
  const weights=hand?[.008,.008,.008,.043,.043,.043,.039,.0,.021,.021,.021,.021,.021,.021,.021,.021]:body?(far?[.004,.004,.004,.026,.026,.026,.003,.016]:[.007,.007,.007,.036,.036,.036,.005,.016]):[.016,.016,.016,.057,.057,.057,.067,.049];
  const extras=new Float32Array(pos.length/3*weights.length);
  for(let j=0;j<pos.length/3;j++) {
   let o=j*weights.length;
   for(let k=0;k<3;k++){extras[o+k]=normal[j*3+k];extras[o+3+k]=col[j*4+k]/scale;}
   extras[o+6]=uv2[j*2];extras[o+7]=uv2[j*2+1];
   // Penalise errors in the finger flexion gradient at each joint.
   if(hand)for(let k=0;k<4;k++) extras[o+8+(joint[j*4+k]%8)]+=skin[j*4+k];
  }
  const ratio=hand?(Number(process.argv[2])||.302):body?(far?.097:(Number(process.argv[2])||.262)):key==='coast'?({Tide_sails:.88,Deck:.361,Sea_wall:.384,Garden:.208,Lantern_cape:.344,Windblown_clouds:.251,Distant_hills:.388,Rowboat:.55,Saffron:.629,Deep_blue:.57,Wingbeats:.738,Village:.338}[mesh.name]||.224):({Maple_floor:.099,Compass_carpet:.347,Rafters:.298,Seaside_settee:.331,Bay_tables:.38,Bakery:.29,Reading_nook:.259,Aquarium_corner:.224,Sleep_room:.244}[mesh.name]||.207);
  const protect=new Uint8Array(pos.length/3);
  const part=new Uint8Array(protect.length)
  if(body) {
   for(const [name,first,n] of mesh.extras.regions){
    const id=parseInt(name,10)||0;
    part.fill(id,first,first+n);
   }
   delete mesh.extras;
  }
  for(let v=0;v<protect.length;v++){
    const r=col[v*4]/scale,g=col[v*4+1]/scale,b=col[v*4+2]/scale;
    const y=pos[v*3+1],x=pos[v*3],z=pos[v*3+2];
    if(body){
     // The sockets are a shared boundary with the deforming cheeks.
     // Anchor them plus small high-contrast accents instead of globally
     // increasing the density of the hidden underskirt or hair interior.
     const id=part[v];
     if(id==1 && z>.098 && y<.81 && y>.474 && (v%2 || !far))protect[v]=1;
     if(!far){
      if(id===14 && v%3===1)protect[v]=1;
      if((id===31||id===32||id===57||id===41||id===55||id===56||id===53) && v%6===3)protect[v]=1;
      if((id===27||id===51||id===40||id===66||id===67) && v%11===2)protect[v]=1;
      if((id===30||id===54||id===47) && v%5===1)protect[v]=1;
      if(id>=11 && id<=13 && y<.685 && v%4===1)protect[v]=1;
      if(r-g>.065 && g-b>.082 && y<.366 && v%5===1)protect[v]=1;
     }else{
      if((id==14||id==54||id===41||id===30)&&v%10===5)protect[v]=1;
      if((id===57||id===56)&&v%5===1)protect[v]=1;
     }
    }
    if(key==='coast'){
      const mode=col[v*4+3]>>5;
      if(mode===3 || (mesh.name==='Deck' && Math.abs(x)<.68 && Math.abs(z+7.337)<.68 && y>.002) ||
       (mesh.name==='Lantern_cape' && y>2.12 && v%6===3))protect[v]=1;
    }
    if(mesh.name==='Rafters' && Math.abs(x)>1.42 && y>2.81 && y<3.395 && (Math.abs(z-3.333)<.059 || Math.abs(z+2.192)<.059)){
      if(r<.46 || v%3===0)protect[v]=1;
    }
    if(mesh.name==='Compass_carpet' && r-b>.172 && v%5===0)protect[v]=1;
  }
  let [result,err]=S.simplifyWithAttributes(ix,pos,3,extras,weights.length,weights,protect,Math.floor(ix.length/3*ratio)*3,hand?.022:body?(far?.045:.014):.086,(hand||(body&&!far)||mesh.name==='Rafters'||mesh.name==='Compass_carpet')?['Permissive','RegularizeLight']:['Permissive','Prune','RegularizeLight']);
  if(hand&&key==='palm_right')mirror=result.slice();
  if(hand&&key==='palm_left'&&mirror){
    result=mirror;
    for(let j=0;j<result.length;j+=3) [result[j],result[j+1]]=[result[j+1],result[j]];
  }
  const mapping=new Int32Array(pos.length/3).fill(-1),new_indices=new ix.constructor(result.length),remap=[];
  for(let i=0;i<result.length;i++) {
   let old=result[i];
   if(mapping[old]<0)mapping[old]=remap.push(old)-1;
   new_indices[i]=mapping[old];
  }
  for(let id in m) {
   const a=m[id],source=get(a),dim=Dim[json.accessors[a].type],values=new source.constructor(dim*remap.length);
   for(let i=0;i<remap.length;i++)for(let t=0;t<dim;t++)values[i*dim+t]=source[remap[i]*dim+t];
   m[id]=add(a,values);
  }
  p.indices=add(p.indices,new_indices);
  start+=ix.length/3;end+=result.length/3;
  console.log(mesh.name,ix.length/3,result.length/3,'e',err.toFixed(6));
 }
 out.buffers[0].byteLength=pointer;
 let text=Buffer.from(JSON.stringify(out));
 text=Buffer.concat([text,Buffer.alloc((4-text.length%4)%4,32)]);
 const header=Buffer.alloc(20),chunk=Buffer.alloc(8);
 header.write('glTF');header.writeUInt32LE(2,4);header.writeUInt32LE(28+text.length+pointer,8);header.writeUInt32LE(text.length,12);header.write('JSON',16);
 chunk.writeUInt32LE(pointer);chunk.write('BIN',4);
 writeFileSync(join(root,key+(far?'_far':'_lite')+'.glb'),Buffer.concat([header,text,chunk,...arrays]));
 console.log('TOTAL',label,start,end,pointer);
}
