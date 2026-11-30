import * as THREE from './vendor/three.module.js';
// Closed radial cross-section: exterior, rounded lips, and an actual through-bore.
export function beadGeometry() {
  const profile = [
    [.13,-1.08],[.15,-1.14],[.25,-1.17],[.57,-1.17],
    [.68,-1.14],[.76,-1.07],[.81,-.94],[.88,-.65],
    [.93,-.32],[.95,0],[.93,.32],[.88,.65],[.81,.94],
    [.76,1.07],[.68,1.14],[.57,1.17],[.25,1.17],
    [.15,1.14],[.13,1.08],[.13,.6],[.13,0],[.13,-.6],[.13,-1.08]
  ];
  const curve = new THREE.CatmullRomCurve3(profile.map(([x,y])=>new THREE.Vector3(x,y,0)),false,'centripetal');
  const points = curve.getPoints(144).map(p=>new THREE.Vector2(p.x,p.y));
  const geometry = new THREE.LatheGeometry(points,128);
  geometry.computeBoundingBox();
  return geometry;
}
export function stoneTexture() {
  const size=256, data=new Uint8Array(size*size*4);
  // Deterministic subtle jet striations: the material stays black, not marble.
  let state=2187;
  const random=()=>{state=(Math.imul(state,1664525)+1013904223)>>>0;return state/4294967296;};
  for(let y=0;y<size;y++)for(let x=0;x<size;x++){
    const vein=Math.pow(.5+.5*Math.sin(x*.24+Math.sin(y*.035)*.7),14);
    const value=16+random()*3+vein*2;
    const i=(y*size+x)*4;data[i]=value+1;data[i+1]=value;data[i+2]=value;data[i+3]=255;
  }
  const texture=new THREE.DataTexture(data,size,size);
  texture.colorSpace=THREE.SRGBColorSpace;texture.wrapS=texture.wrapT=THREE.RepeatWrapping;
  texture.magFilter=THREE.LinearFilter;texture.minFilter=THREE.LinearMipmapLinearFilter;
  texture.generateMipmaps=true;texture.needsUpdate=true;return texture;
}
