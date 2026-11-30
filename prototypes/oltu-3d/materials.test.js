import assert from 'node:assert/strict';
import {themes,createMaterial,createInclusions,disposeInclusions} from './materials.js';
assert.equal(themes.length,16);assert.equal(new Set(themes.map(t=>t.id)).size,16);
assert.ok(!themes.some(t=>t.id==='yesim'));
const maps=new Set();
for(const t of themes){
 const resource=createMaterial(t.id),m=resource.material;
 assert.ok(m.isMeshPhysicalMaterial);assert.ok(m.bumpMap&&m.roughnessMap);assert.equal(m.bumpMap.colorSpace,'');assert.equal(m.roughnessMap.colorSpace,'');assert.ok(m.roughness>=0&&m.roughness<=1);
 if(['gumus','saf_altin'].includes(t.id)){assert.equal(m.metalness,1);assert.equal(m.transmission,0);}
 if(['kehribar','bal_kehribar','visne_kehribar','ametist'].includes(t.id))assert.ok(m.transmission>.5);
 if(m.map){let checksum=0;for(const value of m.map.image.data)checksum=(Math.imul(checksum,31)+value)>>>0;maps.add(checksum);}
 const group=createInclusions(t.id);disposeInclusions(group);resource.dispose();
}
assert.ok(maps.size>=12,'Materials should have distinct textures, not only tint changes');
console.log('16 themes passed: unique IDs, distinct maps, opaque metals, transmitting resin/crystal, disposal.');
