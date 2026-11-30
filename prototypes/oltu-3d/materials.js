import * as THREE from './vendor/three.module.js';
import {stoneTexture} from './model.js';
export const themes = [
 ['oltu','Oltu','Cilalı siyah taş', '#292727',.18],
 ['kehribar','Ateş Kehribar','Kızıl reçine · ışık geçirgen', '#bb3a0d',.14],
 ['bal_kehribar','Bal Kehribar','Şeffaf bal rengi · doğal kapanımlar', '#e5a52b',.13],
 ['damla_kehribar','Damla Kehribar','Sütlü altın tonları · reçine dokusu', '#eac66d',.23],
 ['visne_kehribar','Vişne Kehribar','Koyu vişne · geçirgen kenarlar', '#8b142a',.14],
 ['kuka','Kuka','İnce gözenekli sıcak kahverengi', '#86502b',.29],
 ['pelesenk','Pelesenk','Kızıl kahverengi · uzun ahşap damarları', '#672a19',.24],
 ['lapis','Lapis Lazuli','Lacivert taş · seyrek pirit benekleri', '#2448a0',.2],
 ['akik','Yemen Akiki','Kızıl akik · doğal katmanlar', '#b14a2f',.18],
 ['firuze','Firuze','Turkuaz taş · ince mineral damarları', '#28aaa9',.25],
 ['kaplan_gozu','Kaplan Gözü','Altın kahverengi · lifli ışık yansıması', '#9a671f',.22],
 ['sedef','Sedef','Fildişi · açıyla değişen sedef yansıması', '#e9e3d2',.2],
 ['ametist','Ametist','Mor kuvars · kristal kapanımlar', '#7b49a6',.13],
 ['malakit','Malakit','Yeşil taş · kıvrımlı mineral bantları', '#247447',.2],
 ['gumus','925 Gümüş','Opak metal · soğuk stüdyo yansıması', '#ced2d6',.19],
 ['saf_altin','Saf Altın','Opak metal · sıcak altın yansıması', '#e9bb48',.19],
].map(([id,name,description,swatch,roughness])=>({id,name,description,swatch,roughness}));
const fract=x=>x-Math.floor(x);
function hash(x,y){return fract(Math.sin(x*127.1+y*311.7)*43758.5453);}
function noise(x,y){const i=Math.floor(x),j=Math.floor(y);let a=fract(x),b=fract(y);a=a*a*(3-2*a);b=b*b*(3-2*b);return (hash(i,j)*(1-a)+hash(i+1,j)*a)*(1-b)+(hash(i,j+1)*(1-a)+hash(i+1,j+1)*a)*b;}
function fbm(x,y){return noise(x,y)*.57+noise(x*2,y*2)*.28+noise(x*4,y*4)*.15;}
const mix=(a,b,t)=>a.map((v,i)=>v+(b[i]-v)*Math.max(0,Math.min(1,t)));
// Cellular mineral boundaries avoid regular, painted-looking sine stripes.
function mineralBoundary(x,y){
 const ix=Math.floor(x),iy=Math.floor(y);let a=9,b=9;
 for(let j=-1;j<=1;j++)for(let i=-1;i<=1;i++){
  const dx=ix+i+.18+.64*hash(ix+i,iy+j)-x;
  const dy=iy+j+.18+.64*hash(ix+i+71,iy+j+13)-y;
  const d=dx*dx+dy*dy;if(d<a){b=a;a=d;}else if(d<b)b=d;
 }
 return Math.sqrt(b)-Math.sqrt(a);
}
function surfaceMaps(id){
 const size=256,heights=new Uint8Array(size*size*4),rough=new Uint8Array(size*size*4);
 const wood=['kuka','pelesenk'].includes(id),metal=['gumus','saf_altin'].includes(id);
 for(let y=0;y<size;y++)for(let x=0;x<size;x++){
  const u=x/size,v=y/size,flow=noise(u*9,v*3);
  const grain=wood?noise(u*110+flow*5,v*9):metal?.5+.5*Math.sin(v*1100+noise(u*50,v*5)*.2):noise(u*110,v*110);
  const h=wood?grain*.65+noise(u*22,v*3)*.35:grain;
  const i=(y*size+x)*4;
  heights[i]=heights[i+1]=heights[i+2]=Math.round(100+h*55);heights[i+3]=255;
  rough[i]=rough[i+1]=rough[i+2]=Math.round(205+grain*48);rough[i+3]=255;
 }
 function make(data){const t=new THREE.DataTexture(data,size,size);t.wrapS=t.wrapT=THREE.RepeatWrapping;t.magFilter=THREE.LinearFilter;t.minFilter=THREE.LinearMipmapLinearFilter;t.generateMipmaps=true;t.needsUpdate=true;return t;}
 return {bump:make(heights),roughness:make(rough)};
}
function textureFor(id){
 const size=512,data=new Uint8Array(size*size*4);
 for(let y=0;y<size;y++)for(let x=0;x<size;x++){
  const u=x/size,v=y/size,n=fbm(u*7,v*8),fine=noise(u*145,v*130),warp=fbm(u*4,v*4);
  let c=[255,255,255];
  if(id==='kuka'||id==='pelesenk'){
   const grain=noise(u*155+warp*9,v*8),flow=noise(u*32+Math.sin(v*9)*2,v*3);
   const dark=id==='kuka'?[62,32,14]:[39,12,9],light=id==='kuka'?[150,98,48]:[127,49,25];
   c=mix(dark,light,grain*.6+flow*.4);if(fine>.88)c=c.map(a=>a*.72);
  }else if(id==='lapis'){
   c=mix([12,25,76],[39,69,163],n);if(n>.77)c=mix(c,[178,185,189],(n-.77)*2.5);
   if(hash(x,y)>.993&&fine>.58)c=[193,156,62];
  }else if(id==='firuze'){
   c=mix([18,130,137],[65,197,191],n);
   const veins=mineralBoundary(u*7+warp*.9,v*8+n*.6);if(veins<.055)c=mix(c,[57,44,28],.85*(1-veins/.055));
  }else if(id==='malakit'){
   const r=Math.hypot((u-.42)*1.35,v-.37)+warp*.13;
   const band=.5+.5*Math.sin(r*115+Math.sin(r*30)*2);
   c=mix([5,48,27],[55,151,83],Math.pow(band,.7));
   if(Math.sin(r*220)>.88)c=mix(c,[120,187,117],.38);
  }else if(id==='kaplan_gozu'){
   const fiber=.5+.5*Math.sin(u*680+warp*12),band=.5+.5*Math.sin(u*29+warp*5);
   c=mix([42,23,8],[171,113,37],band*.67+fiber*.33);
  }else if(id==='sedef'){
   c=mix([195,188,172],[248,244,228],n);
  }else if(id==='akik'){
   const band=.5+.5*Math.sin(v*47+warp*9);
   c=mix([87,20,13],[199,75,39],band*.6+n*.4);
   if(Math.sin(v*76+warp*11)>.94)c=mix(c,[224,149,103],.33);
  }else if(id==='damla_kehribar'){
   const cloud=Math.pow(n,1.3);c=mix([174,99,24],[251,224,154],cloud);
  }else if(id==='ametist'){
   c=mix([190,160,220],[251,242,255],n);
  }else if(['kehribar','bal_kehribar','visne_kehribar'].includes(id)){
   c=mix([231,207,167],[255,252,238],n);
  }
  const i=(y*size+x)*4;data[i]=c[0];data[i+1]=c[1];data[i+2]=c[2];data[i+3]=255;
 }
 const tex=new THREE.DataTexture(data,size,size);tex.colorSpace=THREE.SRGBColorSpace;
 tex.wrapS=tex.wrapT=THREE.RepeatWrapping;tex.magFilter=THREE.LinearFilter;
 tex.minFilter=THREE.LinearMipmapLinearFilter;tex.generateMipmaps=true;tex.needsUpdate=true;return tex;
}
export function createMaterial(id){
 const theme=themes.find(t=>t.id===id);if(!theme)throw new Error('Unknown theme: '+id);
 const metal=id==='gumus'||id==='saf_altin';
 const map=metal?null:id==='oltu'?stoneTexture():textureFor(id);
 const surface=surfaceMaps(id);
 const wood=['kuka','pelesenk'].includes(id);
 const glassIds=['kehribar','bal_kehribar','visne_kehribar','damla_kehribar','ametist','akik'];
 const options={map,bumpMap:surface.bump,bumpScale:wood?.018:metal?.0012:.003,roughnessMap:surface.roughness,roughness:theme.roughness,metalness:metal?1:0,clearcoat:metal?0:wood?.42:glassIds.includes(id)?1:.72,clearcoatRoughness:theme.roughness*(wood?.85:.6),envMapIntensity:1.5,ior:1.55};
 if(metal)options.color=id==='gumus'?0xe9eef4:0xffd269;
 if(id==='sedef')Object.assign(options,{iridescence:.35,iridescenceIOR:1.32,iridescenceThicknessRange:[220,440]});
 if(id==='kaplan_gozu')Object.assign(options,{anisotropy:.85,anisotropyRotation:Math.PI/2});
 const glass={kehribar:[0xffb46a,0xd94808,2.1,.8],bal_kehribar:[0xffecc1,0xe9a420,3.4,.92],visne_kehribar:[0xfda6a0,0x8f061d,1.35,.83],ametist:[0xe6c9ff,0x7424b2,2.1,.86],damla_kehribar:[0xffe8b5,0xd59826,1.6,.28],akik:[0xffffff,0xb63718,1.4,.12]}[id];
 if(glass)Object.assign(options,{color:glass[0],attenuationColor:new THREE.Color(glass[1]),attenuationDistance:glass[2],transmission:glass[3],thickness:1.6,ior:id==='ametist'?1.54:1.55});
 const material=new THREE.MeshPhysicalMaterial(options);
 material.name=id;
 return {material,dispose(){map?.dispose();surface.bump.dispose();surface.roughness.dispose();material.dispose();}};
}
export function createInclusions(id){
 const group=new THREE.Group();
 if(!['kehribar','bal_kehribar','visne_kehribar','ametist','damla_kehribar'].includes(id))return group;
 const crystal=id==='ametist';
 const geometry=new THREE.IcosahedronGeometry(1,0);
 const material=new THREE.MeshStandardMaterial({color:crystal?0xc3a9df:id==='visne_kehribar'?0x75181b:0xa66a24,roughness:.75});
 const mesh=new THREE.InstancedMesh(geometry,material,52),dummy=new THREE.Object3D();
 for(let i=0;i<52;i++){
  const a=hash(i,1)*Math.PI*2,r=.24+hash(i,3)*.38;
  dummy.position.set(Math.cos(a)*r,(hash(i,2)-.5)*1.65,Math.sin(a)*r);
  dummy.rotation.set(hash(i,5)*3,hash(i,6)*3,hash(i,7)*3);
  const s=.008+hash(i,8)*.025;dummy.scale.set(s*(crystal?4:2),s*.4,s*3);dummy.updateMatrix();mesh.setMatrixAt(i,dummy.matrix);
 }
 group.add(mesh);
 // Thin, irregular fracture membranes occupy actual depth inside the stone.
 // They render in the opaque pass, so the outer transmitting shell refracts them.
 const filmGeometry=new THREE.BufferGeometry(),vertices=[];
 for(let sheet=0;sheet<(crystal?9:5);sheet++){
  const a=hash(sheet,31)*6.283,r=.3+hash(sheet,32)*.16;
  const cx=Math.cos(a)*r,cz=Math.sin(a)*r,cy=(hash(sheet,33)-.5)*1.15;
  const w=.04+hash(sheet,34)*.09,h=.10+hash(sheet,35)*.18;
  for(let k=0;k<5;k++){
   const t0=k/5,t1=(k+1)/5;
   const x0=cx+Math.sin(t0*5+sheet)*w,x1=cx+Math.sin(t1*5+sheet)*w;
   const y0=cy+(t0-.5)*h,y1=cy+(t1-.5)*h,z0=cz+Math.sin(t0*3)*.035,z1=cz+Math.sin(t1*3)*.035;
   vertices.push(x0,y0,z0,x1,y1,z1,x0+w*.22,y0+.012,z0+.007);
  }
 }
 filmGeometry.setAttribute('position',new THREE.Float32BufferAttribute(vertices,3));filmGeometry.computeVertexNormals();
 const filmMaterial=new THREE.MeshStandardMaterial({color:crystal?0x9771b0:id==='visne_kehribar'?0x6b1322:0xb87f30,roughness:.45,side:THREE.DoubleSide});
 group.add(new THREE.Mesh(filmGeometry,filmMaterial));
 return group;
}
export function disposeInclusions(group){group.traverse(o=>{o.geometry?.dispose();o.material?.dispose();if(o.isInstancedMesh)o.dispose();});}
