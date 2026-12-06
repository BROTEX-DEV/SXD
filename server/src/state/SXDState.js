import { Schema, MapSchema, defineTypes } from "@colyseus/schema";

export class SXDPlayer extends Schema {
  constructor() {
    super();
    this.nickname = "Player";
    this.x = 0;
    this.z = -9;
    this.yaw = 0;
    this.running = false;
  }
}
defineTypes(SXDPlayer, {
  nickname: "string",
  x: "number",
  z: "number",
  yaw: "number",
  running: "boolean"
});

export class SXDState extends Schema {
  constructor() {
    super();
    this.players = new MapSchema();
    this.monsterX = 0;
    this.monsterZ = 8;
    this.collected = 0;
    this.tokenMask = "000";
    this.status = "waiting";
    this.winner = "";
    this.map = "abandoned_hospital";
  }
}
defineTypes(SXDState, {
  players: { map: SXDPlayer },
  monsterX: "number",
  monsterZ: "number",
  collected: "number",
  tokenMask: "string",
  status: "string",
  winner: "string",
  map: "string"
});