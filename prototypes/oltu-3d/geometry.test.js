import assert from 'node:assert/strict';
import {beadGeometry,stoneTexture} from './model.js';
const g=beadGeometry(),p=g.getAttribute('position'),n=g.getAttribute('normal');
assert.ok(g.index.count>10000);
let minRadius=Infinity;
for(let i=0;i<p.count;i++){
 assert.ok(Number.isFinite(p.getX(i)+p.getY(i)+p.getZ(i)));
 assert.ok(Number.isFinite(n.getX(i)+n.getY(i)+n.getZ(i)));
 minRadius=Math.min(minRadius,Math.hypot(p.getX(i),p.getZ(i)));
}
assert.ok(minRadius>.11,'The string bore must stay open through both ends');
assert.ok(g.boundingBox.max.y>1.16 && g.boundingBox.max.y<1.20);
assert.ok(g.boundingBox.max.x>.94 && g.boundingBox.max.x<.97);
assert.equal(stoneTexture().image.data.length,256*256*4);
console.log('Geometry passed: finite vertices/normals, open bore, barrel proportions, texture.');
