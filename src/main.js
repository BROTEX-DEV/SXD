import { Engine, Scene, ArcRotateCamera, Vector3, HemisphericLight, DirectionalLight, MeshBuilder, StandardMaterial, Color3, Color4 } from "@babylonjs/core";
import "./style.css";

const canvas = document.getElementById("renderCanvas");
const engine = new Engine(canvas, true, { antialias: true, adaptToDeviceRatio: true });
const scene = new Scene(engine);
scene.clearColor = new Color4(0.035, 0.045, 0.075, 1);

const camera = new ArcRotateCamera("camera", -Math.PI / 2, Math.PI / 2.25, 0.1, new Vector3(0, 1.65, 0), scene);
camera.detachControl();
camera.lowerRadiusLimit = 0.1;
camera.upperRadiusLimit = 0.1;
camera.inputs.clear();
camera.position = new Vector3(0, 1.65, -7);
camera.rotation = Vector3.Zero();

new HemisphericLight("ambient", new Vector3(0, 1, 0), scene).intensity = 0.72;
const sun = new DirectionalLight("sun", new Vector3(-0.4, -1, 0.3), scene);
sun.position = new Vector3(0, 12, -8);
sun.intensity = 0.7;

function mat(name, hex, emissive = false) {
  const m = new StandardMaterial(name, scene);
  m.diffuseColor = Color3.FromHexString(hex);
  if (emissive) m.emissiveColor = Color3.FromHexString(hex).scale(0.35);
  return m;
}
const floorMat = mat("floor", "#34394b");
const wallMat = mat("walls", "#555b70");
const trimMat = mat("trim", "#777f98");
const itemMat = mat("collectible", "#ffc857", true);
const exitMat = mat("exit", "#39d98a", true);
const monsterMat = mat("monster", "#a46bdb");
const darkMat = mat("dark", "#22283a");

const floor = MeshBuilder.CreateGround("floor", {width: 28, height: 28}, scene);
floor.position.y = 0;
floor.material = floorMat;

function wall(name, x, z, w, h, d) {
  const mesh = MeshBuilder.CreateBox(name, {width:w, height:h, depth:d}, scene);
  mesh.position.set(x, h/2, z);
  mesh.material = wallMat;
  return mesh;
}
wall("north", 0, 14, 28, 4, .5);
wall("south", 0, -14, 28, 4, .5);
wall("east", 14, 0, .5, 4, 28);
wall("west", -14, 0, .5, 4, 28);

// Simple blockout props
for (const [x,z,s] of [[-5,2,2],[4,4,2.4],[-3,-5,1.8],[7,-3,1.6],[0,8,2]]) {
  const crate = MeshBuilder.CreateBox("crate", {width:s,height:s,depth:s}, scene);
  crate.position.set(x,s/2,z);
  crate.material = darkMat;
  const band = MeshBuilder.CreateBox("crate-band", {width:s+0.03,height:.12,depth:s+0.03}, scene);
  band.position.set(x,s*.65,z);
  band.material = trimMat;
}

const player = new Vector3(0, 1.65, -9);
let yaw = 0, pitch = 0, collected = 0, ended = false, running = false;
camera.position.copyFrom(player);
camera.rotation = new Vector3(0, yaw, 0);

const items = [];
for (const [x,z] of [[-8,7],[7,8],[8,-7]]) {
  const orb = MeshBuilder.CreateSphere("token", {diameter:.65, segments:12}, scene);
  orb.position.set(x,1.15,z);
  orb.material = itemMat;
  items.push(orb);
}
const exit = MeshBuilder.CreateBox("exit", {width:2.4,height:3.1,depth:.35}, scene);
exit.position.set(0,1.55,13.55);
exit.material = exitMat;

const monster = MeshBuilder.CreateSphere("monster", {diameter:1.55, segments:12}, scene);
monster.position.set(0,.95,8);
monster.material = monsterMat;
const eyeMat = mat("eyes", "#fff2c6", true);
for (const x of [-.25,.25]) {
  const eye = MeshBuilder.CreateSphere("eye", {diameter:.18}, scene);
  eye.parent = monster;
  eye.position.set(x,.22,-.65);
  eye.material = eyeMat;
}

const keys = new Set();
window.addEventListener("keydown", e => keys.add(e.key.toLowerCase()));
window.addEventListener("keyup", e => keys.delete(e.key.toLowerCase()));

let joyX=0, joyY=0, joyPointer=null;
const joystick = document.getElementById("joystick");
const stick = document.getElementById("stick");
function updateJoy(e) {
  const r=joystick.getBoundingClientRect(), cx=r.left+r.width/2, cy=r.top+r.height/2;
  const dx=e.clientX-cx, dy=e.clientY-cy, max=38, len=Math.hypot(dx,dy), scale=len>max?max/len:1;
  joyX=dx*scale/max; joyY=dy*scale/max;
  stick.style.transform=`translate(${joyX*38}px,${joyY*38}px)`;
}
joystick.addEventListener("pointerdown",e=>{joyPointer=e.pointerId;joystick.setPointerCapture(e.pointerId);updateJoy(e)});
joystick.addEventListener("pointermove",e=>{if(e.pointerId===joyPointer)updateJoy(e)});
function releaseJoy(){joyPointer=null;joyX=joyY=0;stick.style.transform="translate(0,0)"}
joystick.addEventListener("pointerup",releaseJoy); joystick.addEventListener("pointercancel",releaseJoy);

let lookPointer=null,lastX=0,lastY=0;
canvas.addEventListener("pointerdown",e=>{if(e.pointerType==="touch"){lookPointer=e.pointerId;lastX=e.clientX;lastY=e.clientY}});
canvas.addEventListener("pointermove",e=>{
  if(e.pointerId!==lookPointer)return;
  yaw-=(e.clientX-lastX)*.006;
  pitch=Math.max(-1.1,Math.min(1.1,pitch+(e.clientY-lastY)*.004));
  lastX=e.clientX;lastY=e.clientY;
});
canvas.addEventListener("pointerup",()=>lookPointer=null);
canvas.addEventListener("pointercancel",()=>lookPointer=null);
document.getElementById("runButton").addEventListener("pointerdown",()=>running=true);
document.getElementById("runButton").addEventListener("pointerup",()=>running=false);
document.getElementById("runButton").addEventListener("pointerleave",()=>running=false);

const hud=document.getElementById("objective");
const hint=document.getElementById("hint");
const message=document.getElementById("message");
const endScreen=document.getElementById("endScreen");
function finish(win){
  if(ended)return; ended=true;
  document.getElementById("endTitle").textContent=win?"نجات پیدا کردی!":"گرفتارت کرد!";
  document.getElementById("endText").textContent=win?"مرحله آزمایشی SXD تمام شد.":"این فقط نسخه آزمایشی است؛ دوباره تلاش کن.";
  endScreen.hidden=false;
}
document.getElementById("restartButton").addEventListener("click",()=>location.reload());

scene.onBeforeRenderObservable.add(()=>{
  if(ended)return;
  const dt=Math.min(engine.getDeltaTime()/1000,.04);
  const forward=(keys.has("w")||keys.has("arrowup")?-1:0)+(keys.has("s")||keys.has("arrowdown")?1:0)-joyY;
  const side=(keys.has("d")||keys.has("arrowright")?1:0)-(keys.has("a")||keys.has("arrowleft")?1:0)+joyX;
  const speed=running||keys.has("shift")?6.0:3.7;
  const fx=-Math.sin(yaw), fz=Math.cos(yaw), rx=Math.cos(yaw), rz=Math.sin(yaw);
  const moveX=(fx*forward+rx*side)*speed*dt, moveZ=(fz*forward+rz*side)*speed*dt;
  const nx=Math.max(-12.7,Math.min(12.7,player.x+moveX));
  const nz=Math.max(-12.7,Math.min(12.7,player.z+moveZ));
  player.x=nx; player.z=nz;
  camera.position.set(player.x,player.y,player.z);
  camera.rotation.set(pitch,yaw,0);
  monster.position.y=.95+Math.sin(performance.now()*.004)*.12;
  const dx=player.x-monster.position.x, dz=player.z-monster.position.z, dist=Math.hypot(dx,dz);
  if(dist>1.25){monster.position.x+=(dx/dist)*1.25*dt;monster.position.z+=(dz/dist)*1.25*dt}
  if(dist<1.15)finish(false);
  for(let i=items.length-1;i>=0;i--){
    const orb=items[i]; orb.rotation.y+=dt*1.8; orb.position.y=1.15+Math.sin(performance.now()*.003+i)*.12;
    if(Vector3.Distance(player,new Vector3(orb.position.x,player.y,orb.position.z))<1.25){
      orb.dispose();items.splice(i,1);collected++;hud.textContent=`مهره‌ها: ${collected} / 3`;
    }
  }
  if(collected===3){hint.textContent="همه مهره‌ها جمع شد؛ به در سبز برو!"}
  if(collected===3 && Math.hypot(player.x-exit.position.x,player.z-exit.position.z)<2.1)finish(true);
  if(dist<5)message.textContent="هیولا نزدیک است! فرار کن!";
  else if(collected===3)message.textContent="به خروجی سبز برو";
  else message.textContent="با جوی‌استیک حرکت کن؛ صفحه را بکش تا نگاه کنی";
});

engine.runRenderLoop(()=>scene.render());
window.addEventListener("resize",()=>engine.resize());