import { Room } from "colyseus";
import { SXDPlayer, SXDState } from "../state/SXDState.js";
const MAPS = ["abandoned_hospital","dark_school","haunted_house","toy_factory","foggy_forest","abandoned_hotel"];
const TOKENS = [{x:-8,z:7},{x:7,z:8},{x:8,z:-7}];
function cleanNickname(value) {
  const name = String(value ?? "Player").trim().replace(/[<>]/g, "").slice(0,16);
  return name || "Player";
}
export class SXDRoom extends Room {
  maxClients = 4;
  onCreate(options) {
    this.state = new SXDState();
    this.code = String(options.code ?? "").toUpperCase().replace(/[^A-Z0-9]/g, "").slice(0,6);
    if (!/^[A-Z0-9]{6}$/.test(this.code)) throw new Error("Invalid room code");
    this.setMetadata({code:this.code});
    this.tokens = new Set();
    this.lastMove = new Map();
    this.state.map = MAPS.includes(options.map) ? options.map : MAPS[0];
    this.onMessage("move", (client,data) => {
      if (this.state.status !== "playing") return;
      const player = this.state.players.get(client.sessionId);
      if (!player || !data) return;
      const now=Date.now(), last=this.lastMove.get(client.sessionId) ?? 0;
      if (now-last<35) return;
      this.lastMove.set(client.sessionId,now);
      const x=Number(data.x), z=Number(data.z), yaw=Number(data.yaw);
      if (!Number.isFinite(x)||!Number.isFinite(z)||!Number.isFinite(yaw)) return;
      player.x=Math.max(-12.5,Math.min(12.5,x));
      player.z=Math.max(-12.5,Math.min(12.5,z));
      player.yaw=yaw; player.running=Boolean(data.running);
      TOKENS.forEach((token,index)=>{
        if (!this.tokens.has(index)&&Math.hypot(player.x-token.x,player.z-token.z)<1.35) {
          this.tokens.add(index); this.state.collected=this.tokens.size;
          this.state.tokenMask = [0,1,2].map(i => this.tokens.has(i) ? "1" : "0").join("");
          this.broadcast("token_collected",{index,by:player.nickname});
        }
      });
      if (this.state.collected===TOKENS.length&&Math.hypot(player.x,player.z-13.1)<2.2) {
        this.state.status="won"; this.state.winner=player.nickname;
        this.broadcast("game_over",{result:"won",winner:player.nickname});
      }
    });
    this.onMessage("start",client=>{
      if(this.state.status==="waiting"&&this.state.players.has(client.sessionId)){
        this.state.status="playing"; this.broadcast("game_started");
      }
    });
    this.setSimulationInterval(()=>this.updateMonster(),50);
  }
  onJoin(client,options) {
    const player=new SXDPlayer();
    player.nickname=cleanNickname(options.nickname);
    player.x=(this.state.players.size%2===0)?-1.5:1.5;
    player.z=-9+Math.floor(this.state.players.size/2)*1.5;
    this.state.players.set(client.sessionId,player);
    this.broadcast("player_joined",{nickname:player.nickname});
  }
  onLeave(client) {
    const player=this.state.players.get(client.sessionId);
    if(player)this.broadcast("player_left",{nickname:player.nickname});
    this.state.players.delete(client.sessionId);
    this.lastMove.delete(client.sessionId);
    if(this.state.players.size===0)this.disconnect();
  }
  updateMonster() {
    if(this.state.status!=="playing"||this.state.players.size===0)return;
    let target=null,nearest=Infinity;
    this.state.players.forEach((player,id)=>{
      const d=Math.hypot(player.x-this.state.monsterX,player.z-this.state.monsterZ);
      if(d<nearest){nearest=d;target={player,id};}
    });
    if(!target)return;
    const dx=target.player.x-this.state.monsterX,dz=target.player.z-this.state.monsterZ,d=Math.max(.001,Math.hypot(dx,dz));
    if(d>1.1){this.state.monsterX+=(dx/d)*.105;this.state.monsterZ+=(dz/d)*.105;}
    else {
      this.state.status="caught";this.state.winner=target.player.nickname;
      this.broadcast("game_over",{result:"caught",winner:target.player.nickname});
    }
  }
}