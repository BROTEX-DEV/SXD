import http from "node:http";
import { WebSocketServer, WebSocket } from "ws";
import { randomInt } from "node:crypto";

const port = Number(process.env.PORT || 10000);
const rooms = new Map();
const server = http.createServer((req, res) => {
  res.writeHead(200, {"content-type":"application/json"});
  res.end(JSON.stringify({name:"NIGHT SHIFT realtime",status:"online",rooms:rooms.size}));
});
const wss = new WebSocketServer({server});
const code = () => {
  const chars="ABCDEFGHJKLMNPQRSTUVWXYZ23456789";
  let out="";
  for(let i=0;i<6;i++) out+=chars[randomInt(chars.length)];
  return out;
};
const send = (ws, type, data={}) => {
  if(ws.readyState===WebSocket.OPEN) ws.send(JSON.stringify({type,...data}));
};
const broadcast = (room,type,data={},except=null) => {
  for(const client of room.clients) if(client!==except) send(client,type,data);
};
function leave(ws) {
  const room=ws.room;
  if(!room) return;
  room.clients.delete(ws);
  room.players.delete(ws.id);
  broadcast(room,"player_left",{id:ws.id});
  if(room.clients.size===0) rooms.delete(room.code);
  ws.room=null;
}
wss.on("connection",ws=>{
  ws.id=Math.random().toString(36).slice(2,10);
  ws.on("message",raw=>{
    let msg;
    try { msg=JSON.parse(raw.toString()); } catch { return send(ws,"error",{message:"Invalid message"}); }
    if(msg.type==="create" || msg.type==="join") {
      leave(ws);
      let room;
      if(msg.type==="create") {
        let c=code(); while(rooms.has(c)) c=code();
        room={code:c,clients:new Set(),players:new Map(),items:3,started:false};
        rooms.set(c,room);
      } else {
        const c=String(msg.code||"").toUpperCase().replace(/[^A-Z0-9]/g,"").slice(0,6);
        room=rooms.get(c);
        if(!room) return send(ws,"error",{message:"اتاق پیدا نشد"});
      }
      if(room.clients.size>=6) return send(ws,"error",{message:"ظرفیت اتاق تکمیل است"});
      room.clients.add(ws); ws.room=room;
      const name=String(msg.name||"Player").trim().slice(0,16)||"Player";
      const player={id:ws.id,name,x:0,y:0,z:0,yaw:0};
      room.players.set(ws.id,player);
      send(ws,"joined",{id:ws.id,code:room.code,players:[...room.players.values()],items:room.items});
      broadcast(room,"player_joined",{player},ws);
      return;
    }
    const room=ws.room;
    if(!room) return send(ws,"error",{message:"اول وارد یک اتاق شو"});
    if(msg.type==="move") {
      const p=room.players.get(ws.id); if(!p) return;
      for(const k of ["x","y","z","yaw"]) if(Number.isFinite(msg[k])) p[k]=Math.max(-100,Math.min(100,msg[k]));
      broadcast(room,"move",{id:ws.id,x:p.x,y:p.y,z:p.z,yaw:p.yaw},ws);
    } else if(msg.type==="collect") {
      if(room.items>0) room.items--;
      broadcast(room,"items",{items:room.items});
    } else if(msg.type==="start") {
      room.started=true; broadcast(room,"started",{});
    } else if(msg.type==="ping") send(ws,"pong");
  });
  ws.on("close",()=>leave(ws));
  ws.on("error",()=>leave(ws));
});
server.listen(port,"0.0.0.0",()=>console.log("NIGHT SHIFT server listening on "+port));