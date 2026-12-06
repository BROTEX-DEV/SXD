import { Server } from "colyseus";
import { SXDRoom } from "./rooms/SXDRoom.js";
const port=Number(process.env.PORT||2567);
const gameServer=new Server();
gameServer.define("sxd",SXDRoom).filterBy(["code"]);
gameServer.listen(port).then(()=>console.log("SXD multiplayer server listening on "+port)).catch(error=>{console.error(error);process.exit(1);});