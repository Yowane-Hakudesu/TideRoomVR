// The distant version uses the original joint palette and the exact same
// expression names and order. Collapse vertices in a space that also accounts
// for their displacement while talking, smiling and closing the eyelids.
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
const blob=readFileSync(join(root,'mio.glb'));
const size=blob.readUInt32LE(12), json=JSON.parse(blob.subarray(20,20+size));
const out=structuredClone(json), chunks=[], remapped=new Map();
delete out.extras;delete out.animations;
out.accessors=[];out.bufferViews=[];
let pointer=0;
function raw(desc,n,t){
 const view=json.bufferViews[desc.bufferView],C=Type[t];
 return new C(blob.buffer,blob.byteOffset+28+size+(view.byteOffset||0)+(desc.byteOffset||0),n);
}
function get(index){
 const a=json.accessors[index], d=Dim[a.type];
 if(!a.sparse) return a.bufferView===undefined?new Type[a.componentType](a.count*d):raw(a,a.count*d,a.componentType);
 const s=a.sparse, b=new Type[a.componentType](a.count*d);
 const ix=raw(s.indices,s.count,s.indices.componentType), val=raw(s.values,s.count*d,a.componentType);
 for(let i=0;i<s.count;i++) for(let k=0;k<d;k++)b[ix[i]*d+k]=val[i*d+k];
 return b;
}
function put(i,data){
 const info={...json.accessors[i]},n=Dim[info.type];
 delete info.sparse;delete info.byteOffset;
 info.count=data.length/n;
 if(info.max){
  info.max=Array(n).fill(-Infinity);info.min=Array(n).fill(Infinity);
  for(let j=0;j<data.length;j++){
   info.max[j%n]=Math.max(info.max[j%n],data[j]);
   info.min[j%n]=Math.min(info.min[j%n],data[j]);
  }
 }
 let bytes=Buffer.from(data.buffer,data.byteOffset,data.byteLength);
 info.bufferView=out.bufferViews.push({buffer:0,byteLength:bytes.length,byteOffset:pointer})-1;
 chunks.push(bytes);pointer+=bytes.length;
 if(pointer%4){chunks.push(Buffer.alloc(4-pointer%4));pointer+=4-pointer%4;}
 return out.accessors.push(info)-1;
}
for(const sk of out.skins)sk.inverseBindMatrices=put(sk.inverseBindMatrices,get(sk.inverseBindMatrices));
for(const [which,m] of out.meshes.entries()){
 const p=m.primitives[0],a=p.attributes;
 const pos=get(a.POSITION), col=get(a.COLOR_0),nrm=get(a.NORMAL),uv=get(a.TEXCOORD_1),ix=get(p.indices);
 const n=pos.length/3;
 const protect=new Uint8Array(n);
 const region=new Uint8Array(n);
 if(!which) {
  for(let [k,o,s] of m.extras.regions)region.fill(parseInt(k)||0,o,o+s);
  delete m.extras;
 }
 const morph=which?['Blink','Laugh','AA'].map(k=>get(p.targets[m.extras.targetNames.indexOf(k)].POSITION)):[];
 const weights=which?[.007,.007,.007,.025,.025,.025,.096,.75,.75,.75,.64,.64,.64,.53,.53,.53]:[.006,.006,.006,.023,.023,.023,.026,.008,.009,.009,.009,.009];
 const extras=new Float32Array(n*weights.length),bone=get(a.JOINTS_0),wt=get(a.WEIGHTS_0);
 for(let j=0;j<n;j++){
  const o=j*weights.length;
  for(let k=0;k<3;k++){
   extras[o+k]=nrm[3*j+k];extras[o+3+k]=col[4*j+k]/65535.;
   if(which)for(let m=0;m<3;m++)extras[o+7+3*m+k]=morph[m][3*j+k];
  }
  extras[o+6]=uv[2*j+1];
  if(!which){
   extras[o+7]=uv[2*j];
   for(let k=0;k<4;k++) extras[o+8+(bone[j*4+k]%4)]+=wt[j*4+k];
   const r=region[j];
   if((r==56||r==57)&&j%8===2 || r===54&&j%9===0 || (r===59||r===48||r===31||r===74)&&j%8===1 || (r===51||r===40||r===27)&&j%44===7)protect[j]=1;
   if(region[j]==1&&pos[j*3+2]>.116&&pos[3*j+1]>.47&&pos[3*j+1]<.82&&j%2)protect[j]=1;
  }
 }
 const fractions=[Number(process.argv[2]||.056),.278,.233,.247];
 const [result,err]=S.simplifyWithAttributes(ix,pos,3,extras,weights.length,weights,protect,Math.floor(ix.length/3*fractions[which])*3,which?.021:.087,which?['Permissive','RegularizeLight']:['Permissive','RegularizeLight']);
 const indices=new Uint16Array(result.length), mapping=new Int32Array(n).fill(-1),ids=[];
 for(let j=0;j<result.length;j++){
  const before=result[j];
  if(mapping[before]<0)mapping[before]=ids.push(before)-1;
  indices[j]=mapping[before];
 }
 if(ids.length>=65535)throw 'index width';
 json.accessors[p.indices].componentType=5123;
 p.indices=put(p.indices,indices);
 for(let dict of [p.attributes,...(p.targets||[])]){
  for(let key in dict){
   const i=dict[key],tag=which+':'+i;
   if(!remapped.has(tag)){
    let prev=get(i),d=Dim[json.accessors[i].type],values=new prev.constructor(ids.length*d);
    for(let j=0;j<ids.length;j++)for(let k=0;k<d;k++)values[j*d+k]=prev[ids[j]*d+k];
    remapped.set(tag,put(i,values));
   }
   dict[key]=remapped.get(tag);
  }
 }
 console.log(m.name,'vertices',n,ids.length,'tris',ix.length/3,result.length/3,'e',err.toFixed(6));
}
out.buffers=[{byteLength:pointer}];
let text=Buffer.from(JSON.stringify(out));
text=Buffer.concat([text,Buffer.alloc((4-text.length%4)%4,32)]);
const header=Buffer.alloc(20),chunk=Buffer.alloc(8);
header.write('glTF');header.writeUInt32LE(2,4);header.writeUInt32LE(28+text.length+pointer,8);header.writeUInt32LE(text.length,12);header.write('JSON',16);
chunk.writeUInt32LE(pointer);chunk.write('BIN',4);
writeFileSync(join(root,'mio_crowd.glb'),Buffer.concat([header,text,chunk,...chunks]));

