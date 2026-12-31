extends Node
var g
var srv=false
var client=false
var pending=false
var mode="coop"
var address="127.0.0.1"
var message=""
var board=[]
var echoes={}
var points=0
var ending=0.
var phase=0
var epoch=0
var limit=15
var slot=0
var rebirth=0.
var result=""
var players={}
var idle
func init(game):
 g=game
 idle=g.pawn
 var args={}
 multiplayer.peer_connected.connect(connected)
 multiplayer.peer_disconnected.connect(disconnected)
 multiplayer.connection_failed.connect(failed)
 multiplayer.server_disconnected.connect(failed)
 for arg in OS.get_cmdline_user_args():
  var pair=arg.trim_prefix("--").split("=",true,1)
  args[pair[0]]=pair[1] if pair.size()>1 else "1"
 var port=int(args.get("port","27717"))
 if args.has("server"):
  level=args.get("map","yard")
  mode=args.get("mode","coop")
  seats=int(args.get("players","4"))
  limit=int(args.get("limit","15"))
  if level not in ["yard","school"] or mode not in ["dm","coop"] or seats<2 or seats>4 or port<1 or port>65535 or limit<1 or limit>100:
   printerr("Invalid --mode=coop|dm --map=yard|school --players=2..4 --port=1..65535 --limit=1..100")
   get_tree().quit(2)
   return
  peer=ENetMultiplayerPeer.new()
  peer.set_bind_ip(args.get("bind","*"))
  var err=peer.create_server(port,seats)
  if err:
   printerr("UDP bind failed ",port," ",error_string(err))
   get_tree().quit(3)
   return
  srv=true
  g.cfg.easy=false
  Engine.max_fps=120
  g.state="lobby"
  multiplayer.server_relay=false
  multiplayer.multiplayer_peer=peer
  print("DVOR17 READY ",mode," ",level," UDP ",port," slots=",seats)
 elif args.has("join"):
  join(args.join+":"+str(port))

const Player=preload("res://code/runner.gd")
const Actor=preload("res://code/resident.gd")
const Block=preload("res://code/block.gd")
const Routes=preload("res://code/navigation.gd")
var seats=4
var peer
var level="yard"
var frame=0
var seq=0
var history={}
var outgoing=[]
var projectiles={}
var time_out=0.
var dirty=false

func join(target):
 if pending or client or srv:return
 var pair=target.strip_edges().split(":",true,1)
 var host=pair[0]
 var udp=int(pair[1]) if pair.size()>1 and pair[1].is_valid_int() else (27717 if pair.size()==1 else 0)
 g.state="join"
 g.hud.reset()
 if host.is_empty() or udp<=0 or udp>65535:
  message="Нужен адрес сервера и порт от 1 до 65535"
  return
 address=target.strip_edges()
 peer=ENetMultiplayerPeer.new()
 if peer.create_client(host,udp)!=OK:
  message="Проверь адрес сервера"
  return
 pending=true
 time_out=8.
 message="Подключение…"
 multiplayer.multiplayer_peer=peer

func clear_remote():
 for a in echoes.values():
  if is_instance_valid(a.object):a.object.queue_free()
 for v in projectiles.values():v.node.queue_free()
 echoes.clear()
 projectiles.clear()
 g.mob.clear()
 board.clear()
 history.clear()
 outgoing.clear()

func stop():
 if not client and not pending:return
 client=false
 pending=false
 clear_remote()
 if peer:
  peer.close()
  multiplayer.multiplayer_peer=OfflineMultiplayerPeer.new()
 peer=null
 epoch=0
 phase=0
 message=""
 ending=0.

func failed():
 if client or pending:
  dirty=true
  call_deferred("lost")

func lost():
 dirty=false
 if not (pending or client):return
 stop()
 g.menu()
 g.state="join"
 message="Сервер недоступен или соединение прервано"

func connected(id):
 if not srv:return
 var free=1
 var occupied=[]
 for v in players.values():occupied.append(v.slot)
 while free in occupied:free+=1
 if free>seats:
  peer.disconnect_peer(id)
  return
 var p=Player.new()
 g.add_child(p)
 p.init(g)
 p.net_id=id
 players[id]={"p":p,"slot":free,"points":0,"epoch":0,"queue":[],"ack":0,"last":0,"respawn":0.,"credits":6.,"route":null,"silence":0.}
 print("JOIN ",free," peers=",players.size())
 if players.size()==1:begin()
 else:welcome(id)

func disconnected(id):
 if not srv or not players.has(id):return
 var p=players[id].p
 if p==g.pawn:g.pawn=idle
 p.queue_free()
 players.erase(id)
 print("LEFT peers=",players.size())
 if players.is_empty():
  g.pawn=idle
  g.dispose()
  g.state="lobby"
  ending=0.

func begin():
 phase+=1
 ending=0.
 result=""
 g.pawn=idle
 g.start(false,level)
 for id in players:
  players[id].points=0
  welcome(id)
 if mode=="coop":g.next_wave()
 print("ROUND ",phase)

func welcome(id):
 var v=players[id]
 v.route=Routes.new()
 v.route.init(g.yard.obstacles)
 open_round.rpc_id(id,level,mode,phase,v.slot,limit)
 spawn_player(id,true)

func spawn_player(id,initial):
 var v=players[id]
 var p=v.p
 v.epoch+=1
 v.respawn=0.
 v.queue.clear()
 v.last=0
 v.ack=0
 v.credits=6.
 v.silence=0.
 p.reset()
 var pos=Vector3.ZERO
 if initial and mode=="coop":
  pos=Vector3([-1.74,1.62,-4.21,4.19][v.slot-1],.06,13.54)
 else:
  var best=-1.
  for xyz in g.yard.data.spawns:
   var at=Block.vec(xyz)
   var closest=99.
   for other in players.values():
    if other.p!=p and other.p.hp>0:closest=minf(closest,at.distance_to(other.p.position))
   for a in g.mob:closest=minf(closest,at.distance_to(a.position))
   if closest>best:
    best=closest
    pos=at+Vector3.UP*.07
 p.position=pos
 p.yaw=atan2(pos.x,pos.z)
 p.pitch=0.
 p.immunity=1.42
 p.view(.01)
 revive.rpc_id(id,phase,v.epoch,p.position,p.yaw)

func nearest(at):
 var best=INF
 var target=idle
 for v in players.values():
  if v.p.hp<=0:continue
  var d=at.distance_squared_to(v.p.position)
  if d<best:
   target=v.p
   best=d
 if target!=idle:
  g.route=players[target.net_id].route
  g.route.update(target.position)
 return target

func opponents():
 var out=[]
 for v in players.values():
  if v.p!=g.pawn and not v.p.dying:out.append(v.p)
 return out

func end_round(reason):
 if ending>0.:return
 ending=6.
 result=reason
 print("END ",phase," ",reason)

func down(p):
 if p.dying:return
 p.dying=true
 players[p.net_id].respawn=3.
 if mode=="coop" and nearest(p.position)==idle:end_round("ОТРЯД ВЫБИТ")

func deal(target,n,point):
 if target.hp<=0 or target.immunity>0:return
 target.hp=maxi(0,target.hp-roundi(n))
 note.rpc(6 if target.hp==0 else 5,g.pawn.net_id,point,target.position,roundi(n))
 note.rpc_id(target.net_id,8,target.net_id,g.pawn.position,point,0)
 if target.hp==0:
  down(target)
  var v=players[g.pawn.net_id]
  v.points+=1
  g.pawn.hp=mini(100,g.pawn.hp+12)
  print("FRAG ",v.slot," ",v.points)
  if v.points>=limit:end_round("ИГРОК %02d   /   ПОБЕДА"%v.slot)

# Authoritative fixed steps, three input ticks per packet on an ordered channel.
@rpc("any_peer","call_remote","reliable",1)
func commands(round_num:int,spawn_id:int,first:int,batch:Array):
 if not srv or round_num!=phase or batch.size()!=3:return
 var id=multiplayer.get_remote_sender_id()
 if not players.has(id):return
 var v=players[id]
 if v.epoch!=spawn_id or first!=v.last+1 or v.p.dying or ending>0.:return
 if v.queue.size()>72:
  peer.disconnect_peer(id)
  return
 for cmd in batch:
  if typeof(cmd)!=TYPE_ARRAY or cmd.size()!=6:return
  if not (cmd[0] is Vector2 and cmd[1] is float and cmd[2] is float and cmd[3] is int and cmd[4] is int and cmd[5] is bool):return
  if not cmd[0].is_finite() or cmd[0].length_squared()>1.01 or not is_finite(cmd[1]) or not is_finite(cmd[2]) or absf(cmd[1])>100000. or absf(cmd[2])>1.53:return
  if cmd[3]<0 or cmd[3]>255 or cmd[4]<0 or cmd[4]>2:return
 v.last+=3
 v.queue.append_array(batch)
 v.silence=0.

func replay(v,dt):
 var p=v.p
 v.silence+=dt
 v.credits=minf(v.credits+1.,18.)
 if p.dying:
  v.respawn-=dt
  if v.respawn<=0.:spawn_player(p.net_id,false)
  return
 if v.silence>.24:
  p.immunity=0.
  p.parry=0.
 for k in mini(3,mini(v.queue.size(),int(v.credits))):
  var cmd=v.queue.pop_front()
  v.credits-=1.
  v.ack+=1
  g.pawn=p
  p.yaw=cmd[1]
  p.pitch=cmd[2]
  if p.weapon!=cmd[4]:p.select_gun(cmd[4])
  p.aiming=cmd[5]
  var flags=cmd[3]
  p.request_dash=bool(flags&4)
  p.request_slide=bool(flags&8)
  if flags&16:p.jump_buf=.137
  if flags&32:p.punch_buf=.123
  if flags&64:p.attack_buf=.126
  p.fire_held=bool(flags&128)
  p.tick(dt,cmd[0],bool(flags&1),bool(flags&2))
  p.view(dt)
  if ending>0:return

func server_step(dt):
 if players.is_empty():return
 frame+=1
 if ending>0:
  ending-=dt
  if ending<=0:begin()
 else:
  for v in players.values():
   replay(v,dt)
   if ending>0:break
  g.pawn=nearest(Vector3.ZERO)
  if ending<=0 and g.pawn!=idle:
   g.match_time+=dt
   if mode=="coop":g.advance_world(dt)
  g.fx.tick(dt,g.match_time)
  g.marks.clear()
  g.freeze=0.
 if frame%4==0:
  var rows=[]
  var mobs=[]
  var shots=[]
  for id in players:
   var v=players[id]
   var p=v.p
   rows.append([id,v.slot,p.position,p.yaw,p.hp,v.points,v.respawn,v.ack,p.velocity,p.low,p.weapon,p.cut,v.epoch])
  for a in g.mob:
   if not a.dying:mobs.append([a.get_instance_id(),a.kind,a.position,a.rotation.y,a.hp,a.wind,a.dash])
  for b in g.missiles:shots.append([b.node.get_instance_id(),b.type,b.node.position,b.friendly])
  snapshot.rpc(phase,[g.match_time,g.wave,g.score,g.kills,g.multi,g.chain,ending,result],rows,mobs,shots)
 g.pawn=idle

@rpc("authority","call_remote","reliable")
func open_round(where:String,rule:String,round_num:int,number:int,goal:int):
 if srv or (not pending and not client) or where not in ["yard","school"] or rule not in ["coop","dm"]:return
 pending=false
 client=true
 phase=round_num
 level=where
 mode=rule
 limit=goal
 slot=number
 points=0
 epoch=0
 ending=0.
 message=""
 clear_remote()
 g.start(false,level)
 g.notify("КООПЕРАТИВ" if mode=="coop" else "КАЖДЫЙ ЗА СЕБЯ",1.7)
 print("ONLINE ",rule," ",where," slot=",slot," round=",phase)

@rpc("authority","call_remote","reliable")
func revive(round_num:int,spawn_id:int,at:Vector3,angle:float):
 if not client or phase!=round_num:return
 epoch=spawn_id
 history.clear()
 outgoing.clear()
 seq=0
 rebirth=0.
 g.pawn.reset()
 g.pawn.position=at
 g.pawn.yaw=angle
 g.pawn.pitch=0.
 g.pawn.view(.01)
 if epoch>1:g.notify("СНОВА В БОЮ",1.1)

func predict(dt,move,slide,jump):
 var p=g.pawn
 if epoch==0 or ending>0 or p.hp<=0:return
 var mask=int(slide)+2*int(jump)+4*int(p.request_dash)+8*int(p.request_slide)
 mask+=16*int(p.jump_buf>.132)+32*int(p.punch_buf>.112)+64*int(p.attack_buf>.122)+128*int(p.fire_held)
 outgoing.append([move,p.yaw,p.pitch,mask,p.weapon,p.aiming])
 p.tick(dt,move,slide,jump)
 seq+=1
 history[seq]=p.position
 history.erase(seq-360)
 if outgoing.size()>=3:
  commands.rpc_id(1,phase,epoch,seq-2,outgoing)
  outgoing=[]

func client_step(dt):
 if pending:
  time_out-=dt
  if time_out<=0:failed()
  return
 if dirty:return
 var play=g.state=="run"
 var move=g.pawn.move_input() if play else Vector2.ZERO
 predict(dt,move,play and (Input.is_physical_key_pressed(KEY_CTRL) or Input.is_physical_key_pressed(KEY_C)),play and Input.is_physical_key_pressed(KEY_SPACE))
 for v in echoes.values():
  var a=v.object
  var d=v.pos-a.position
  if d.length()>3.:a.position=v.pos
  else:a.position=a.position.lerp(v.pos,1.-exp(-dt*32.))
  a.rotation.y=lerp_angle(a.rotation.y,v.yaw,1.-exp(-dt*33.))
  a.animate(dt,minf(1.,d.length()*3.))
 for b in projectiles.values():
  b.node.position=b.node.position.lerp(b.pos,1.-exp(-dt*52.))
  b.node.rotate_x(dt*12.)

func proxy(key,kind,pos,yaw):
 if not echoes.has(key):
  var a=Actor.new()
  g.add_child(a)
  a.init(g.yard,kind,pos,true)
  a.rotation.y=yaw
  echoes[key]={"object":a,"pos":pos,"yaw":yaw,"gun":null,"slot":0,"weapon":-1}
  if kind!=4:g.mob.append(a)
 var e=echoes[key]
 e.pos=pos
 e.yaw=yaw
 return e

func accept_self(row):
 if row[12]!=epoch:return
 var p=g.pawn
 if p.hp>0 and row[4]<=0:g.sound.fx("bang")
 p.hp=row[4]
 p.group.visible=p.hp>0
 points=row[5]
 rebirth=row[6]
 var ack=row[7]
 if history.has(ack):
  var offset=row[2]-history[ack]
  if offset.length()>.32:
   p.position+=offset
   if offset.length()>1.65:p.velocity=row[8]
   for k in range(ack+1,seq+1):
    if history.has(k):history[k]+=offset
  history.erase(ack)

@rpc("authority","call_remote","unreliable_ordered",2)
func snapshot(round_num:int,info:Array,rows:Array,mobs:Array,shots:Array):
 if not client or phase!=round_num:return
 g.match_time=info[0]
 if g.wave!=info[1] and info[1]>0:
  g.notify("ВОЛНА   %02d"%info[1],1.25)
  if g.wave>0:g.sound.say("hero",3 if level=="school" else 4)
  g.pawn.charge=3.
 g.wave=info[1]
 g.score=info[2]
 g.kills=info[3]
 g.multi=info[4]
 g.chain=info[5]
 ending=info[6]
 result=info[7]
 board=rows
 var seen={}
 for row in rows:
  if row[0]==multiplayer.get_unique_id():accept_self(row)
  elif row[4]>0:
   var key=-row[0]
   var e=proxy(key,4,row[2],row[3]+PI)
   e.object.hp=row[4]
   e.slot=row[1]
   e.object.scale.y=.57 if row[9] else 1.
   e.object.dash=row[11]
   if e.weapon!=row[10]:
    if e.gun:e.gun.queue_free()
    e.weapon=row[10]
    e.gun=Block.model(e.object.rig,["revolver","shotgun","rifle"][e.weapon],g.yard.world_mat)
    e.gun.position=Vector3(-.32,1.49,.67)
    e.gun.rotation.y=PI
    e.gun.scale=Vector3.ONE*.57
   seen[key]=true
 for row in mobs:
  var a=proxy(row[0],row[1],row[2],row[3]).object
  if a.wind<=0 and row[5]>0:
   g.sound.fx("warn",-12.)
   g.sound.say(["granny","kid","drunk","gop"][a.kind])
  if a.hp>row[4]:a.hit_timer=.091
  a.hp=row[4]
  a.wind=row[5]
  a.dash=row[6]
  seen[row[0]]=true
 for key in echoes.keys():
  if not seen.has(key):
   var a=echoes[key].object
   g.mob.erase(a)
   a.queue_free()
   echoes.erase(key)
 seen.clear()
 for row in shots:
  var key=row[0]
  seen[key]=true
  if not projectiles.has(key):
   var obj=Block.model(g,"bottle" if row[1]==2 else "rock",g.yard.world_mat)
   Block.lamp(obj,Vector3.ZERO,.458,Color("ff943c"))
   obj.position=row[2]
   projectiles[key]={"node":obj,"pos":row[2]}
  projectiles[key].pos=row[2]
 for key in projectiles.keys():
  if not seen.has(key):
   g.fx.spray(projectiles[key].pos,5)
   projectiles[key].node.queue_free()
   projectiles.erase(key)

@rpc("authority","call_remote","unreliable",3)
func note(kind:int,who:int,a:Vector3,b:Vector3,value:int):
 if not client:return
 var mine=who==multiplayer.get_unique_id()
 if kind<3 and not mine:
  g.fx.ray(a,b,Color("ffbf4a"),.037)
  g.sound.fx(["gun","double","bang"][kind],-10.)
 elif kind==3 and not mine:g.sound.fx("swish",-11.)
 elif kind==4 and not mine:g.fx.circle(a,4.9,Color("ffc34a"))
 elif kind==5 or kind==6:
  g.fx.spray(a,24 if kind==6 else 5,Color("ffaf4f"),kind==6)
  if mine:
   g.hit_time=.15
   if kind==6:g.kill_time=.22
   g.sound.fx("mark",-4.)
   g.marks.append({"pos":a,"time":.55,"value":value,"fatal":kind==6})
 elif kind==7:
  g.fx.spray(a,11,Color("7dfdea"))
  if mine:
   g.sound.fx("clang")
   g.sound.say("hero",2)
   g.pawn.charge=minf(3.,g.pawn.charge+1.)
   g.tint_time=.164
 elif kind==8 and mine:
  g.pawn.hit=.44
  g.pawn.jolt=.269
  var d=a-g.pawn.position
  g.pawn.hurt_from=atan2(d.dot(g.pawn.right),d.dot(g.pawn.forward))
  g.sound.fx("pain")
