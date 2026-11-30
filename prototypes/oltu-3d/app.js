import * as THREE from './vendor/three.module.js';
import {OrbitControls} from './vendor/OrbitControls.js';
import {beadGeometry} from './model.js';
import {themes,createMaterial,createInclusions,disposeInclusions} from './materials.js';
const host=document.querySelector('#scene');
try {
 const renderer=new THREE.WebGLRenderer({antialias:true,alpha:true,powerPreference:'high-performance'});
 renderer.setPixelRatio(Math.min(devicePixelRatio,2));renderer.setClearColor(0x000000,0);
 renderer.toneMapping=THREE.ACESFilmicToneMapping;renderer.toneMappingExposure=1.08;
 renderer.shadowMap.enabled=true;renderer.shadowMap.type=THREE.PCFSoftShadowMap;
 host.append(renderer.domElement);
 const scene=new THREE.Scene(), camera=new THREE.PerspectiveCamera(34,1,.1,40);
 camera.position.set(3.3,1.65,6.3);
 const controls=new OrbitControls(camera,renderer.domElement);
 controls.enablePan=false;controls.enableDamping=true;controls.dampingFactor=.08;
 controls.minDistance=3.8;controls.maxDistance=10;controls.target.set(0,0,0);
 controls.autoRotateSpeed=1.4;controls.saveState();
 const group=new THREE.Group();scene.add(group);
 let current=createMaterial('oltu'), material=current.material;
 let inclusions=createInclusions('oltu');group.add(inclusions);
 const bead=new THREE.Mesh(beadGeometry(),material);bead.castShadow=true;bead.receiveShadow=true;group.add(bead);
 // Three wound strands remain separate geometry, including inside the bore.
 const cordMat=new THREE.MeshStandardMaterial({color:0x777165,roughness:.86});
 for(let strand=0;strand<3;strand++){
  const pts=[];for(let i=0;i<=200;i++){const y=-1.72+i/200*3.44,a=y*55+strand*2*Math.PI/3;pts.push(new THREE.Vector3(Math.cos(a)*.032,y,Math.sin(a)*.032));}
  const path=new THREE.CatmullRomCurve3(pts);group.add(new THREE.Mesh(new THREE.TubeGeometry(path,240,.021,5,false),cordMat));
 }
 const floor=new THREE.Mesh(new THREE.PlaneGeometry(200,200),new THREE.ShadowMaterial({opacity:.22}));
 floor.rotation.x=-Math.PI/2;floor.position.y=-1.77;floor.receiveShadow=true;scene.add(floor);
 const key=new THREE.DirectionalLight(0xfff1df,1.6);key.position.set(-3,5,4);key.castShadow=true;
 key.shadow.mapSize.set(1024,1024);key.shadow.camera.left=-3;key.shadow.camera.right=3;key.shadow.camera.top=3;key.shadow.camera.bottom=-3;key.shadow.normalBias=.025;scene.add(key);
 scene.add(new THREE.HemisphereLight(0xcbd8e4,0x252018,.28));
 const pmrem=new THREE.PMREMGenerator(renderer);let envTarget;
 function environment(alternate=false){
  const studio=new THREE.Scene();studio.background=new THREE.Color(.055,.055,.055);
  function panel(x,y,z,w,h,power,color=0xffffff){const p=new THREE.Mesh(new THREE.PlaneGeometry(w,h),new THREE.MeshBasicMaterial({color,side:THREE.DoubleSide}));p.material.color.multiplyScalar(power);p.position.set(x,y,z);p.lookAt(0,0,0);studio.add(p);}
  panel(alternate?3:-3,1,3,1.3,5.5,5.8,0xfff3e2);
  // A soft surround and a narrower core soften the reflection's boundary.
  panel(alternate?3.12:-3.12,1,3.12,1.65,5.8,1.3,0xfff6ec);
  panel(alternate?-4:4,.2,2,.55,4,4.2,0xd9e6ff);
  panel(0,5,0,3,2,2.4);panel(0,-2,-4,3,2,.8);
  const next=pmrem.fromScene(studio,.04,.1,30);scene.environment=next.texture;
  envTarget?.dispose();envTarget=next;
  studio.traverse(o=>{o.geometry?.dispose();o.material?.dispose();});
 }
 environment();
 // A real studio backdrop gives transmitted light a visible neutral background.
 const backdrop=new THREE.Mesh(new THREE.SphereGeometry(18,32,16),new THREE.MeshBasicMaterial({color:0x343536,side:THREE.BackSide}));scene.add(backdrop);
 let auto=false,raf=0,remaining=0,hidden=document.hidden,rendering=false;
 function tick(){raf=0;if(hidden)return;rendering=true;controls.update();renderer.render(scene,camera);rendering=false;if(auto||remaining-->0)raf=requestAnimationFrame(tick);}
 function invalidate(){remaining=45;if(!raf&&!hidden&&!rendering)raf=requestAnimationFrame(tick);}
 controls.addEventListener('change',()=>{if(!raf&&!hidden&&!rendering)raf=requestAnimationFrame(tick);});
 controls.addEventListener('start',invalidate);controls.addEventListener('end',invalidate);
 new ResizeObserver(()=>{const w=host.clientWidth,h=host.clientHeight;renderer.setSize(w,h);camera.aspect=w/h;camera.updateProjectionMatrix();invalidate();}).observe(host);
 document.querySelector('#rotate').onclick=e=>{auto=!auto;controls.autoRotate=auto;e.currentTarget.setAttribute('aria-pressed',auto);e.currentTarget.textContent=auto?'Dönüşü durdur':'Otomatik döndür';invalidate();};
 let alternate=false;document.querySelector('#light').onclick=()=>{alternate=!alternate;environment(alternate);key.position.x=alternate?3:-3;invalidate();};
 document.querySelector('#polish').oninput=e=>{const v=Number(e.target.value)/100;material.roughness=v;material.clearcoatRoughness=v*(['kuka','pelesenk'].includes(material.name)?.85:.6);document.querySelector('#finish-label').textContent=v<.23?'Parlak':v<.33?'İpeksi':'Saten';invalidate();};
 document.querySelector('#reset').onclick=()=>{controls.reset();invalidate();};
 host.addEventListener('keydown',e=>{if(e.key==='ArrowLeft'||e.key==='ArrowRight'){group.rotation.y+=(e.key==='ArrowLeft'?-1:1)*.15;e.preventDefault();invalidate();}});
 document.addEventListener('visibilitychange',()=>{hidden=document.hidden;if(hidden){cancelAnimationFrame(raf);raf=0;}else invalidate();});
 renderer.domElement.addEventListener('webglcontextlost',e=>{e.preventDefault();document.querySelector('#error').hidden=false;document.querySelector('#error').textContent='3D görüntü durakladı. Sayfayı yenileyerek tekrar açabilirsin.';});
 const select=document.querySelector('#theme');
 themes.forEach(t=>{const option=document.createElement('option');option.value=t.id;option.textContent=t.name;select.append(option);});
 function selectTheme(id){
  const theme=themes.find(t=>t.id===id)||themes[0];
  const next=createMaterial(theme.id);bead.material=next.material;current.dispose();current=next;material=next.material;
  group.remove(inclusions);disposeInclusions(inclusions);inclusions=createInclusions(theme.id);group.add(inclusions);
  bead.castShadow=material.transmission<.5;
  document.querySelector('#theme-name').textContent=theme.name;
  document.querySelector('#theme-description').textContent=theme.description;
  host.setAttribute('aria-label',theme.name+' 3D tanesi. Sürükleyerek döndür.');
  select.value=theme.id;document.querySelector('#polish').value=Math.round(theme.roughness*100);
  document.querySelector('#finish-label').textContent=theme.roughness<.23?'Parlak':theme.roughness<.33?'İpeksi':'Saten';
  cordMat.color.set(material.transmission>.5?0xb4a58a:0x777165);
  document.title='İmame • '+theme.name+' 3D';
  history.replaceState(null,'','#'+theme.id);invalidate();
 }
 select.onchange=()=>selectTheme(select.value);
 document.querySelector('#previous').onclick=()=>selectTheme(themes[(themes.findIndex(t=>t.id===select.value)+themes.length-1)%themes.length].id);
 document.querySelector('#next').onclick=()=>selectTheme(themes[(themes.findIndex(t=>t.id===select.value)+1)%themes.length].id);
 selectTheme(location.hash.slice(1)||'oltu');
 invalidate();
} catch(error){const el=document.querySelector('#error');el.hidden=false;el.textContent='3D görüntü açılamadı. Güncel Safari veya Chrome ile yeniden dene.';console.error(error);}
