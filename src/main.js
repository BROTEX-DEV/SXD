import { Engine, Scene, UniversalCamera, Vector3, HemisphericLight, DirectionalLight, MeshBuilder, StandardMaterial, Color3, Color4 } from "@babylonjs/core";
import { Client } from "colyseus.js";
import "./style.css";
// SXD multiplayer client prototype v0.2.1

const canvas=document.getElementById("renderCanvas");
const engine=new Engine(canvas,true,{antialias:true,adaptToDeviceRatio:true});
const scene=new Scene(engine);
scene.clearColor=new Color4(.035,.045,.075,1);
const camera=new UniversalCamera("camera",new Vector3(0,1.65,-9),scene);
camera.inputs.clear();
new HemisphericLight("ambient",new Vector3(0,1,0),scene).intensity=.72;
const sun=new DirectionalLight("sun",new Vector3(-.4,-1,.3),scene);
sun.position=new Vector3(0,12,-8);sun.intensity=.7;

function mat(name,hex,emissive=false){
 const m=new StandardMaterial(name,scene);m.diffuseColor=Color3.FromHexString(hex);
 if(emissive)m.emissiveColor=Color3.FromHexString(hex).scale(.35);
 return m;
}
const floorMat=mat("floor","#34394b"),wallMat=mat("walls","#555b70"),trimMat=mat("trim","#777f98"),itemMat=mat("collectible","#ffc857",true),exitMat=mat("exit","#39d98a",true),monsterMat=mat("monster","#a46bdb"),darkMat=mat("dark","#22283a");
const floor=MeshBuilder.CreateGround("floor",{width:28,height:28},scene);floor.material=floorMat;
function wall(name,x,z,w,h,d){const m=MeshBuilder.CreateBox(name,{width:w,height:h,depth:d},scene);m.position.set(x,h/2,z);m.material=wallMat;}
wall("north",0,14,28,4,.5);wall("south",0,-14,28,4,.5);wall("east",14,0,.5,4,28);wall("west",-14,0,.5,4,28);
for(const [x,z,s] of [[-5,2,2],[4,4,2.4],[-3,-5,1.8],[7,-3,1.6],[0,8,2]]){
 const c=MeshBuilder.CreateBox("crate",{width:s,height:s,depth:s},scene);c.position.set(x,s/2,z);c.material=darkMat;
 const b=MeshBuilder.CreateBox("crate-band",{width:s+.03,height:.12,depth:s+.03},scene);b.position.set(x,s*.65,z);b.material=trimMat;
}
const player=new Vector3(0,1.65,-9);
let yaw=0,pitch=0,running=false,ended=false,room=null,localSessionId=null,gameStarted=false,lastSend=0;
camera.position.copyFrom(player);
const tokenPositions=[[-8,7],[7,8],[8,-7]];
const items=tokenPositions.map(([x,z])=>{const m=MeshBuilder.CreateSphere("token",{diameter:.65,segments:12},scene);m.position.set(x,1.15,z);m.material=itemMat;return m;});
const exit=MeshBuilder.CreateBox("exit",{width:2.4,height:3.1,depth:.35},scene);exit.position.set(0,1.55,13.55);exit.material=exitMat;
const monster=MeshBuilder.CreateSphere("monster",{diameter:1.55,segments:12},scene);monster.position.set(0,.95,8);monster.material=monsterMat;
const eyeMat=mat("eyes","#fff2c6",true);
for(const x of [-.25,.25]){const e=MeshBuilder.CreateSphere("eye",{diameter:.18},scene);e.parent=monster;e.position.set(x,.22,-.65);e.material=eyeMat;}
const remoteMeshes=new Map();
const keys=new Set();
window.addEventListener("keydown",e=>keys.add(e.key.toLowerCase()));
window.addEventListener("keyup",e=>keys.delete(e.key.toLowerCase()));
let joyX=0,joyY=0,joyPointer=null;
const joystick=document.getElementById("joystick"),stick=document.getElementById("stick");
function updateJoy(e){const r=joystick.getBoundingClientRect(),cx=r.left+r.width/2,cy=r.top+r.height/2,dx=e.clientX-cx,dy=e.clientY-cy,max=38,len=Math.hypot(dx,dy),scale=len>max?max/len:1;joyX=dx*scale/max;joyY=dy*scale/max;stick.style.transform=`translate(${joyX*38}px,${joyY*38}px)`;}
joystick.addEventListener("pointerdown",e=>{joyPointer=e.pointerId;joystick.setPointerCapture(e.pointerId);updateJoy(e)});
joystick.addEventListener("pointermove",e=>{if(e.pointerId===joyPointer)updateJoy(e)});
function releaseJoy(){joyPointer=null;joyX=joyY=0;stick.style.transform="translate(0,0)";}
joystick.addEventListener("pointerup",releaseJoy);joystick.addEventListener("pointercancel",releaseJoy);
let lookPointer=null,lastX=0,lastY=0;
canvas.addEventListener("pointerdown",e=>{if(e.pointerType==="touch"){lookPointer=e.pointerId;lastX=e.clientX;lastY=e.clientY;}});
canvas.addEventListener("pointermove",e=>{if(e.pointerId!==lookPointer)return;yaw-=(e.clientX-lastX)*.006;pitch=Math.max(-1.1,Math.min(1.1,pitch+(e.clientY-lastY)*.004));lastX=e.clientX;lastY=e.clientY;});
canvas.addEventListener("pointerup",()=>lookPointer=null);canvas.addEventListener("pointercancel",()=>lookPointer=null);
document.getElementById("runButton").addEventListener("pointerdown",()=>running=true);
["pointerup","pointerleave","pointercancel"].forEach(ev=>document.getElementById("runButton").addEventListener(ev,()=>running=false));

const lobby=document.getElementById("lobby"),statusEl=document.getElementById("lobbyStatus"),roomInfo=document.getElementById("roomInfo"),roomCodeValue=document.getElementById("roomCodeValue"),playersList=document.getElementById("playersList");
const hud=document.getElementById("hud"),hint=document.getElementById("hint"),objective=document.getElementById("objective"),message=document.getElementById("message"),endScreen=document.getElementById("endScreen");
let collected=0;
function makeCode(){return Math.random().toString(36).slice(2,8).toUpperCase().padEnd(6,"X");}
function serverAddress(){let value=document.getElementById("serverUrl").value.trim();if(!value)throw new Error("آدرس سرور آنلاین را وارد کن.");if(value.startsWith("ws://"))value="http://"+value.slice(5);if(value.startsWith("wss://"))value="https://"+value.slice(6);if(!/^https?:\/\//i.test(value))value="https://"+value;return value.replace(/\/$/,"");}
function showGame(){lobby.style.display="none";hud.style.display="flex";document.getElementById("crosshair").style.display="block";joystick.style.display="grid";document.getElementById("runButton").style.display="block";message.style.display="block";}
function updatePlayers(state){
 const names=[];
 state.players.forEach((p,id)=>{
  names.push(p.nickname+(id===localSessionId?" (شما)":""));
  if(id===localSessionId){player.x=p.x;player.z=p.z;return;}
  let mesh=remoteMeshes.get(id);
  if(!mesh){mesh=MeshBuilder.CreateCapsule("remote-"+id,{height:1.7,radius:.38},scene);mesh.material=mat("remoteMat-"+id,"#55b7d9");remoteMeshes.set(id,mesh);}
  mesh.position.set(p.x,.85,p.z);
 });
 for(const [id,mesh] of remoteMeshes){if(!state.players.has(id)){mesh.dispose();remoteMeshes.delete(id);}}
 playersList.textContent=names.length?names.join("، "):"در انتظار بازیکنان...";
 collected=state.collected;objective.textContent=`مهره‌ها: ${collected} / 3`;
 for(let i=0;i<3;i++){const exists=state.tokenMask?state.tokenMask[i]!=="1":i>=collected;if(!exists&&items[i])items[i].setEnabled(false);}
 monster.position.x=state.monsterX;monster.position.z=state.monsterZ;
 gameStarted=state.status==="playing";
 if(state.status==="playing"){message.textContent="بازی شروع شد؛ با هم مهره‌ها را پیدا کنید.";document.getElementById("startGame").disabled=true;}
 if(state.status==="won"||state.status==="caught"){finish(state.status==="won",state.winner);}
}
function finish(win,winner=""){
 if(ended)return;ended=true;document.getElementById("endTitle").textContent=win?"نجات پیدا کردید!":"هیولا گرفتتون!";
 document.getElementById("endText").textContent=win?`${winner} گروه را به خروجی رساند.`:"هیولا یکی از بازیکنان را گرفت.";
 endScreen.hidden=false;
}
async function connect(create){
 try{
  statusEl.textContent="در حال اتصال به سرور...";
  const nickname=document.getElementById("nickname").value.trim().slice(0,16)||"Player";
  const code=create?makeCode():document.getElementById("roomCode").value.trim().toUpperCase();
  if(!create&&!/^[A-Z0-9]{6}$/.test(code))throw new Error("کد اتاق باید ۶ حرف یا عدد باشد.");
  const client=new Client(serverAddress());
  room=create?await client.create("sxd",{code,nickname}):await client.join("sxd",{code,nickname});
  localSessionId=room.sessionId;
  roomCodeValue.textContent=code;roomInfo.hidden=false;statusEl.textContent="اتصال برقرار شد. کد را برای دوستانت بفرست.";
  room.onStateChange(state=>updatePlayers(state));
  room.onMessage("game_over",data=>finish(data.result==="won",data.winner));
  room.onMessage("token_collected",data=>{if(items[data.index])items[data.index].setEnabled(false);});
  room.onLeave(()=>{if(!ended)statusEl.textContent="ارتباط با اتاق قطع شد.";});
  document.getElementById("createRoom").disabled=true;document.getElementById("joinRoom").disabled=true;
  message.textContent="کد اتاق: "+code+" | منتظر شروع";
 }catch(err){statusEl.textContent="اتصال ناموفق: "+(err?.message||"خطای ناشناخته");}
}
document.getElementById("createRoom").addEventListener("click",()=>connect(true));
document.getElementById("joinRoom").addEventListener("click",()=>{document.getElementById("codeLabel").hidden=false;document.getElementById("confirmJoin").hidden=false;});
document.getElementById("confirmJoin").addEventListener("click",()=>connect(false));
document.getElementById("startGame").addEventListener("click",()=>{if(room)room.send("start");});
document.getElementById("restartButton").addEventListener("click",()=>location.reload());

scene.onBeforeRenderObservable.add(()=>{
 if(!room||ended||!gameStarted)return;
 const dt=Math.min(engine.getDeltaTime()/1000,.04);
 const forward=(keys.has("w")||keys.has("arrowup")?-1:0)+(keys.has("s")||keys.has("arrowdown")?1:0)-joyY;
 const side=(keys.has("d")||keys.has("arrowright")?1:0)-(keys.has("a")||keys.has("arrowleft")?1:0)+joyX;
 const speed=running||keys.has("shift")?6:3.7;
 const fx=-Math.sin(yaw),fz=Math.cos(yaw),rx=Math.cos(yaw),rz=Math.sin(yaw);
 player.x=Math.max(-12.5,Math.min(12.5,player.x+(fx*forward+rx*side)*speed*dt));
 player.z=Math.max(-12.5,Math.min(12.5,player.z+(fz*forward+rz*side)*speed*dt));
 camera.position.set(player.x,player.y,player.z);camera.rotation.set(pitch,yaw,0);
 const now=performance.now();
 if(now-lastSend>50){room.send("move",{x:player.x,z:player.z,yaw,running});lastSend=now;}
 items.forEach((orb,i)=>{if(orb.isEnabled()){orb.rotation.y+=dt*1.8;orb.position.y=1.15+Math.sin(now*.003+i)*.12;}});
 if(collected===3)hint.textContent="همه مهره‌ها جمع شد؛ به در سبز برو!";
 if(collected===3&&Math.hypot(player.x-exit.position.x,player.z-exit.position.z)<2.1)message.textContent="به خروجی رسیدی؛ منتظر ثبت نتیجه سرور...";
 else if(Math.hypot(player.x-monster.position.x,player.z-monster.position.z)<5)message.textContent="هیولا نزدیک است! فرار کن!";
});
engine.runRenderLoop(()=>scene.render());
window.addEventListener("resize",()=>engine.resize());