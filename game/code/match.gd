extends Node3D
const Block=preload("res://code/block.gd")
const Actor=preload("res://code/resident.gd")
const Player=preload("res://code/runner.gd")
const Boom=preload("res://code/burst.gd")
const DvorHUD=preload("res://code/panel.gd")
const Radio=preload("res://code/audio.gd")
const Routes=preload("res://code/navigation.gd")
const WAVES=[[0,1,2,3],[1,3,0,2,3],[0,2,3,2,1,3],[2,3,1,3,0,2,3,1],[3,1,2,0,2,1,3,1,2,3]]
var map_id="yard"
var exhibits=[]
var props=[]
var voice_index=0
var targets_hit=0
var warming=false
var net=preload("res://code/network.gd").new()
var cfg={"fov":72.,"sensitivity":1.,"shake":.8,"audio":.85,"music":.43,"wet":true,"fullscreen":false,"fps":false,"easy":false,"best":0}
var pawn=Player.new()
var yard=Block.new()
var fx=Boom.new()
var hud=DvorHUD.new()
var sound=Radio.new()
var route=Routes.new()
var state="title"
var previous="title"
var practice=false
var match_time=0.
var wall_time=0.
var wave=0
var delay=0.
var waiting=[]
var spawn_delay=0.
var score=0
var multi=1
var chain=0.
var kills=0
var deflects=0
var mob=[]
var missiles=[]
var freeze=0.
var title_cast=[]
var marks=[]
var hit_time=0.
var kill_time=0.
var tint_time=0.
var shout=""
var shout_left=0.
var bonus=""
var bonus_left=0.
var spawn_i=0
var game_time=0.
var is_focused=true

func _ready():
 seed(176301)
 var config=ConfigFile.new()
 if config.load("user://dvor.cfg")==OK:
  for k in cfg:cfg[k]=config.get_value("options",k,cfg[k])
 Input.use_accumulated_input=false
 Engine.max_fps=240
 add_child(yard)
 yard.init()
 route.init(yard.obstacles)
 add_child(sound)
 sound.setup()
 add_child(fx)
 fx.init()
 add_child(pawn)
 pawn.init(self)
 var layer=CanvasLayer.new()
 add_child(layer)
 layer.add_child(hud)
 hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 hud.init(self)
 for i in 3:
  var guy=Actor.new()
  add_child(guy)
  guy.init(yard,i,Vector3.ZERO,true)
  guy.rotation.y=[-.34,.16,-.54][i]
  title_cast.append(guy)
 apply()
 menu()
 get_viewport().size_changed.connect(update_size)
 update_size()
 net.name="Network"
 add_child(net)
 net.init(self)

func apply():
 sound.set_mix(cfg.music,cfg.audio)
 yard.reflections(cfg.wet)
 if DisplayServer.get_name()!="headless":
  var mode=DisplayServer.WINDOW_MODE_FULLSCREEN if cfg.fullscreen else DisplayServer.WINDOW_MODE_WINDOWED
  if DisplayServer.window_get_mode()!=mode:
   DisplayServer.window_set_mode(mode)

func update_size():
 var sz=get_viewport().get_visible_rect().size
 if sz.x>0 and sz.y>0:
  yard.mirror.size=Vector2i(int(360*sz.aspect()),360)

func persist():
 var c=ConfigFile.new()
 for k in cfg:c.set_value("options",k,cfg[k])
 c.save("user://dvor.cfg")

func _notification(what):
 if what==NOTIFICATION_APPLICATION_FOCUS_OUT:
  is_focused=false
  if state=="run" and is_node_ready():pause_game()
 elif what==NOTIFICATION_APPLICATION_FOCUS_IN:
  is_focused=true

func change_map(id):
 map_id=id
 if yard.key!=id:
  yard.load_map(id)
  route=Routes.new()
  route.init(yard.obstacles)
 fx.drops.visible=id=="yard"
 yard.reflections(cfg.wet)
 sound.scene(id)

func gallery():
 for i in 5:
  var a=Actor.new()
  add_child(a)
  a.init(yard,i,Vector3(-13+i*3,.398,4.5),true)
  exhibits.append(a)
 for i in 8:
  var tag=["revolver","shotgun","rifle","fist","bottle","rock","tin","shell"][i]
  var m=Block.model(self,tag,yard.world_mat)
  m.scale=Vector3.ONE*[1.38,1.1,.855,1.87,1.8,2.2,2.7,6.4][i]
  m.position=Vector3(4.5+3.*(i%4),1.84,6.28 if i<4 else 15.63)
  m.rotation.y=-1.24 if i<3 else .25
  if i==3:m.rotation.x=1.14
  props.append(m)
 targets_hit=0

func dispose():
 for a in exhibits+props:a.queue_free()
 exhibits.clear()
 props.clear()
 for b in mob:b.queue_free()
 for a in missiles:a.node.queue_free()
 mob.clear()
 missiles.clear()
 waiting.clear()
 fx.clear()
 marks.clear()

func menu():
 net.stop()
 dispose()
 change_map("yard")
 state="title"
 previous="title"
 sound.song.stop()
 sound.song.stream_paused=false
 pawn.group.visible=false
 Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
 for a in title_cast:a.visible=true
 hud.reset()
 title_frame(.0)
 yard.refresh(pawn.eye,Vector4.ZERO)

func title_frame(dt):
 var e=pawn.eye
 e.global_position=Vector3(-1.32+.064*sin(wall_time*.23),1.13+.025*sin(wall_time*.47),13.71)
 e.rotation=Vector3(.075,.047+sin(wall_time*.19)*.011,0.)
 e.fov=52.
 var aspect=get_viewport().get_visible_rect().size.aspect()
 for i in 3:
  var a=title_cast[i]
  var d=[3.45,2.957,4.19][i]
  var x=[.701,.489,.858][i]
  a.position=Vector3(-1.32-.047*d+(x-.5)*d*.975*clampf(aspect,1.59,2.05),0.,13.71-d)
  a.animate(dt)

func start(warm=false,id=""):
 dispose()
 change_map(map_id if id=="" else id)
 practice=warm or map_id=="lab"
 state="run"
 previous="pause"
 for a in title_cast:a.visible=false
 Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
 pawn.reset()
 if map_id=="lab":
  gallery()
  pawn.position=Vector3(-7.,.05,11.)
  pawn.yaw=0.
 if map_id=="school":
  pawn.position=Vector3(-2.2,.05,14.6)
  pawn.yaw=-.146
  pawn.pitch=.085
 score=0
 multi=1
 chain=0.
 match_time=0.
 game_time=0.
 wave=0
 spawn_delay=.0
 freeze=0.
 delay=0.
 kills=0
 hit_time=0.
 kill_time=0.
 deflects=0
 tint_time=0.
 bonus_left=0.
 spawn_i=0
 hud.reset()
 sound.song.stream_paused=false
 sound.song.stop()
 if not practice:
  sound.play_song(int(map_id=="school"))
  sound.say("hero",int(map_id=="school"),true)
  if not net.srv and not net.client:next_wave()
 else:
  notify("ПОЛИГОН" if map_id=="lab" else "РАЗМИНКА",1.4)
 sound.fx("clack",-3.)

func pause_game():
 state="pause"
 previous="pause"
 Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
 sound.song.stream_paused=true
 pawn.aiming=false
 pawn.fire_held=false
 pawn.attack_buf=0.
 pawn.punch_buf=0.
 hud.reset()

func resume():
 state="run"
 Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
 sound.song.stream_paused=false
 pawn.aiming=false
 pawn.fire_held=false
 pawn.request_dash=false
 pawn.request_slide=false
 hud.reset()

func finish(win):
 if net.srv:
  net.end_round("ДВОР НАШ" if win else "ОТРЯД ВЫБИТ")
  return
 state="win" if win else "out"
 Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
 sound.song.stream_paused=true
 if score>cfg.best and not practice:
  cfg.best=score
  persist()
 hud.reset()
 sound.fx("clang" if win else "bang",-2.,.76)

func notify(s,t):
 shout=s
 shout_left=t

func next_wave():
 wave+=1
 waiting=WAVES[wave-1].duplicate()
 spawn_delay=0.
 delay=0.
 if wave>1:
  if net.srv:
   for v in net.players.values():
    if v.p.hp>0:
     v.p.hp=mini(100,v.p.hp+22)
     v.p.charge=3.
  else:pawn.hp=min(100,pawn.hp+22)
  pawn.charge=3.
 notify("ВОЛНА   %02d" % wave,1.04)
 for j in min(4,waiting.size()):
  spawn(waiting.pop_front())
 spawn_delay=1.34

func spawn(kind):
 var best=Vector3.ZERO
 if wave==1 and spawn_i<3 and map_id=="yard":
  best=[Vector3(-2.78,0,4.0),Vector3(3.73,0,2.04),Vector3(-7.82,0,-2.47)][spawn_i]
 else:
  var farthest=-1.
  for j in 12:
   var p=Block.vec(yard.data.spawns[(spawn_i*5+j)%12])
   var dist=p.distance_to(pawn.position)
   if dist>farthest:
    best=p
    farthest=dist
   if dist>11. and dist<33. and not crowded(p):
    best=p
    break
 spawn_i+=1
 var a=Actor.new()
 add_child(a)
 a.init(yard,kind,best)
 mob.append(a)
 var d=pawn.position-a.position
 a.rotation.y=atan2(d.x,d.z)
 if match_time>.5:fx.circle(a.position+Vector3.UP*.076,.79,Boom.GOLD)

func crowded(p):
 for a in mob:
  if a.position.distance_to(p)<2.41:return true
 return false

func _input(e):
 if not is_node_ready():return
 if e is InputEventKey and e.pressed and not e.echo:
  if e.keycode==KEY_F11 or (e.alt_pressed and e.keycode==KEY_ENTER):
   cfg.fullscreen=not cfg.fullscreen
   apply()
   persist()
   return
  if e.keycode==KEY_ESCAPE:
   if state=="run": pause_game()
   elif state=="pause": resume()
   elif state in ["out","win","maps","join"]:menu()
   elif state=="settings" or state=="keys":
    state=previous
    persist()
    hud.reset()
   return
  if e.physical_keycode==KEY_R and (state=="out" or state=="win"):
   start(practice)
   return
  if state=="run" and e.physical_keycode==KEY_M:
   sound.play_song(sound.current+1)
   notify(sound.titles[sound.current],1.5)
   return
  if state=="run" and practice:
   if e.physical_keycode==KEY_V:
    var n=voice_index%23
    for tag in ["hero","granny","gop","drunk","kid"]:
     if n<sound.speech[tag].size():
      sound.say(tag,n,true)
      break
     n-=sound.speech[tag].size()
    voice_index+=1
    return
   if e.physical_keycode==KEY_H:
    for a in mob:a.queue_free()
    for b in missiles:b.node.queue_free()
    mob.clear()
    missiles.clear()
    return
   if e.physical_keycode==KEY_T:
    start(false,"yard" if map_id=="lab" else map_id)
    return
   if e.physical_keycode==KEY_G and mob.size()<10:
    spawn(spawn_i%4)
    return
 if state=="run":
  if pawn.hp>0 and net.ending<=0:pawn.controls(e)
 else: hud.command(e)

func _physics_process(dt):
 if net.srv:
  net.server_step(dt)
  return
 if net.client or net.pending:
  net.client_step(dt)
  return
 if state!="run" or freeze>0: return
 advance(dt,pawn.move_input(),Input.is_physical_key_pressed(KEY_CTRL) or Input.is_physical_key_pressed(KEY_C),Input.is_physical_key_pressed(KEY_SPACE))

func advance(dt,move,slide,jump):
 match_time+=dt
 pawn.tick(dt,move,slide,jump)
 advance_world(dt)

func advance_world(dt):
 chain=max(0.,chain-dt)
 if chain<=0:multi=1
 if not net.srv and not mob.is_empty():route.update(pawn.position)
 for a in mob:
  if net.srv:
   pawn=net.nearest(a.position)
   if pawn==net.idle:return
  a.tick(self,dt)
  if state!="run":return
 move_missiles(dt)
 if net.srv:
  pawn=net.nearest(Vector3.ZERO)
  if pawn==net.idle:return
 if state!="run":return
 for j in range(mob.size()-1,-1,-1):
  if mob[j].dying:
   mob[j].queue_free()
   mob.remove_at(j)
 if practice:return
 if waiting.size()>0:
  spawn_delay-=dt
  if spawn_delay<=0.:
   spawn(waiting.pop_front())
   spawn_delay=1.22
 elif mob.is_empty():
  if delay<=0:
   delay=2.2
   for b in missiles:b.node.queue_free()
   missiles.clear()
   notify("ЧИСТО",.87)
   sound.say("hero",3 if map_id=="school" else 4)
  delay-=dt
  if delay<=0.:
   if wave>=WAVES.size():finish(true)
   else:next_wave()

func _process(dt):
 if net.srv:return
 dt=min(dt,.1)
 wall_time+=dt
 var effect=Vector4.ZERO
 if state in ["title","maps","join"] or ((state=="keys" or state=="settings") and previous=="title"):
  title_frame(dt)
  fx.tick(dt,wall_time)
 elif state=="run":
  game_time+=dt
  for a in exhibits:a.animate(dt)
  for i in props.size():
   props[i].position.y=1.84+.054*sin(game_time*2.+i)
   props[i].rotation.y=sin(game_time*.82+i*.21)*.35+(-1.41 if i<3 else 0.)
  freeze=max(0.,freeze-dt)
  var scaled=dt if freeze<=0. else dt*.19
  pawn.view(scaled)
  fx.tick(scaled,game_time)
  shout_left-=dt
  hit_time-=dt
  kill_time-=dt
  tint_time-=dt
  bonus_left-=dt
  var shot=pawn.eye.global_position+pawn.aim_ray()*1.1
  effect=Vector4(shot.x,shot.y,shot.z,pawn.flash*.94)
  for j in range(marks.size()-1,-1,-1):
   marks[j].time-=dt
   if marks[j].time<=0.:marks.remove_at(j)
 yard.refresh(pawn.eye,effect)
 hud.queue_redraw()

func steer(pos,backup):
 return route.steer(pos,backup)
func solve_walk(p,v,r):
 return route.walk(p,v,r)
func raycast(a,b):
 var ray=PhysicsRayQueryParameters3D.create(a,b,1)
 return get_world_3d().direct_space_state.intersect_ray(ray)
func clear_line(a,b):
 return raycast(a,b).is_empty()

func hurt(amount,origin):
 if pawn.immunity>0 or state!="run":return
 if not practice:
  pawn.hp=max(0,pawn.hp-(roundi(amount*.6) if cfg.easy else amount))
 pawn.immunity=.54
 pawn.hit=.459
 if pawn.hp<40:sound.say("hero",5)
 pawn.jolt=.275
 var d=origin-pawn.position
 pawn.hurt_from=atan2(d.dot(pawn.right),d.dot(pawn.forward))
 sound.fx("pain",-.6)
 chain=0.
 if net.srv:
  net.note.rpc_id(pawn.net_id,8,pawn.net_id,origin,pawn.position,0)
  if pawn.hp<=0:net.down(pawn)
 elif pawn.hp<=0:finish(false)

func toss(a,where,goal):
 var obj=Node3D.new()
 add_child(obj)
 obj.position=where
 var bottle=a.kind==2
 var vis=Block.model(obj,"bottle" if bottle else "rock",yard.world_mat)
 Block.lamp(obj,Vector3.ZERO,.457,Color("ff5a29") if bottle else Color("ffc14a"),1.32)
 var speed=(13.4 if bottle else 16.1)*( .8 if cfg.easy else 1.)
 var v=(goal-where).normalized()*speed
 var t=goal.distance_to(where)/speed
 var gravity=6.5 if bottle else 1.4
 v.y+=gravity*t*.5
 missiles.append({"node":obj,"model":vis,"velocity":v,"type":a.kind,"grav":gravity,"life":4.2,"friendly":false,"source":a})
 sound.fx("swish",-12.,1.53 if not bottle else 1.17)

func return_shot(b):
 b.friendly=true
 if net.srv:net.note.rpc(7,pawn.net_id,b.node.position,pawn.position,0)
 b.grav=0.
 var target=pawn.aim_ray()
 if is_instance_valid(b.source):
  target=(b.source.position+Vector3.UP*b.source.height*.55-b.node.position).normalized()
 b.velocity=target*41.
 b.life=1.64
 fx.spray(b.node.position,13,Boom.AQUA)
 pawn.hp=min(100,pawn.hp+12)
 pawn.charge=min(3.,pawn.charge+1.)
 deflects+=1
 sound.say("hero",2)
 award(140,"ОТБИТО")
 freeze=.065
 tint_time=.164
 sound.fx("clang",-1.3)

func move_missiles(dt):
 var center=pawn.position+Vector3.UP*pawn.eye_y*.65
 for j in range(missiles.size()-1,-1,-1):
  var b=missiles[j]
  b.life-=dt
  var pos=b.node.position
  if net.srv:
   pawn=net.nearest(pos)
   if pawn==net.idle:return
   center=pawn.position+Vector3.UP*pawn.eye_y*.65
  var to_proj=pos-center
  if not b.friendly and pawn.parry>0. and to_proj.length()<3.41 and to_proj.normalized().dot(pawn.aim_ray())>-.24:
   return_shot(b)
  b.velocity.y-=b.grav*dt
  var end=pos+b.velocity*dt
  var contact=raycast(pos,end)
  var gone=not contact.is_empty() or b.life<=0.
  if not contact.is_empty():end=contact.position
  if not gone and not b.friendly:
   if Vector2(end.x-center.x,end.z-center.z).length()<.528 and end.y>pawn.position.y-.162 and end.y<pawn.position.y+pawn.eye_y+.33:
    hurt(17 if b.type==2 else 9,pos)
    gone=true
  elif not gone:
   for a in mob:
    if a.dying:continue
    var d=end-a.position
    if d.y>-.25 and d.y<a.height+.19 and Vector2(d.x,d.z).length()<a.radius+.226:
     damage(a,232.,end,b.velocity.normalized(),"РИКОШЕТ")
     gone=true
     break
  if gone:
   if b.type==2:
    if end.distance_to(center)<2.4 and not b.friendly and clear_line(end+Vector3.UP*.063,center):hurt(12,end)
    fx.circle(end+Vector3.UP*.062,1.42,Boom.RED)
    sound.fx("glass",-6.)
   fx.spray(end,7,Boom.GOLD)
   b.node.queue_free()
   missiles.remove_at(j)
  else:
   b.node.position=end
   b.model.rotate_x(dt*10.)
   if b.friendly:fx.ray(pos,end,Boom.AQUA,.047,.115)

func award(n,what):
 bonus=what
 bonus_left=1.14
 score+=n*multi
 chain=3.5
 multi=min(8,multi+1)
func damage(a,n,point,dir,type):
 if net.client or a.dying:return
 if net.srv and net.mode=="dm":
  net.deal(a,n,point)
  return
 a.wound(n,dir*min(15.,n*.073))
 if net.srv:
  net.note.rpc(6 if a.dying else 5,pawn.net_id,point,a.position,roundi(n))
  if a.dying:net.players[pawn.net_id].points+=1
 marks.append({"pos":point,"time":.55,"value":roundi(n),"fatal":a.dying})
 hit_time=.144
 if a.dying:
  kill_time=.218
  kills+=1
  a.visible=false
  fx.spray(a.position+Vector3.UP*.98,36,Boom.GOLD,true)
  freeze=max(freeze,.031)
  var close=pawn.position.distance_to(a.position)<4.85
  pawn.hp=min(100,pawn.hp+(15 if close else 5))
  if type=="":type="В УПОР" if close else "ВЫБИТ"
  if not pawn.is_on_floor() and type=="ВЫБИТ":type="С ЛЕТУ"
  award(125 if close else 100,type)
 else:fx.spray(point,6)

func targets():
 return net.opponents() if net.srv and net.mode=="dm" else mob

func fire(slot):
 var origin=pawn.position+Vector3.UP*pawn.eye_y
 var normal=pawn.aim_ray()
 var right=pawn.right
 var u=right.cross(normal)
 var origin_fx=origin+normal*.79+right*.155-u*.146
 var grouped={}
 var count=12 if slot==1 else 1
 sound.fx(["gun","double","bang"][slot],-.2)
 if slot==2:sound.fx("gun",-1.,1.24)
 for i in count:
  var a=float(i)*2.4+match_time*5.
  var spread=0. if i==0 else sqrt(i/11.)*lerp(.108,.063,pawn.ads)
  var d=(normal+(right*cos(a)+u*sin(a))*spread).normalized()
  var finish=origin+d*73.
  var solid=raycast(origin,finish)
  if solid:finish=solid.position
  if i==0 and map_id=="lab" and d.z<-.05:
   for j in range(-2,3):
    var bull=Vector3(j*4.73,1.86,-20.921+j*j*2.44)
    var t=(bull.z-origin.z)/d.z
    if t<0. or t>origin.distance_to(finish):continue
    var impact=origin+d*t
    var radial=impact.distance_to(bull)
    if radial<.89:
     finish=impact
     targets_hit+=1
     notify(("В ЯБЛОЧКО" if radial<.165 else "ПОПАДАНИЕ")+"   ×"+str(targets_hit),.7)
     fx.spray(impact,9,Boom.AQUA)
     hit_time=.14
     sound.fx("clang",-4.)
  var limit=finish.distance_to(origin)
  var body=null
  var head=false
  for target in targets():
   if target.dying:continue
   var c=target.position-origin
   var along=clampf((c+Vector3.UP*target.height*.54).dot(d),0.,limit)
   var yy=clamp((d*along-c).y,target.radius*.6,target.height-.175)
   var center=c+Vector3.UP*yy
   var near=d.dot(center)
   if near<-.15:continue
   var delta=center-d*near
   var r=target.radius+(.062 if slot==0 else .014)
   if yy>target.height-.51:r*=.88
   if delta.length_squared()<=r*r:
    var depth=max(.017,near-sqrt(max(.0,r*r-delta.length_squared())))
    if depth<limit:
     limit=depth
     body=target
     head=yy>=target.height-.47
  var end=origin+d*limit
  if i==0 and net.srv:net.note.rpc(slot,pawn.net_id,origin_fx,end,0)
  if body:
   var value=(114. if head else 68.) if slot==0 else (20. if head else 15.)
   if slot==2:value=360. if head else 205.
   if grouped.has(body):grouped[body].value+=value
   else:grouped[body]={"point":end,"value":value,"precision":head and slot!=1}
  elif solid and i<3:fx.spray(end,4)
  if slot==0 or i%2==0:fx.ray(origin_fx,end,[Boom.CREAM,Boom.GOLD,Boom.AQUA][slot],[.02,.012,.035][slot])
 for target in grouped:
  var entry=grouped[target]
  damage(target,entry.value,entry.point,normal,"ТОЧНО" if entry.precision else "")
 if not grouped.is_empty() and not net.client:sound.fx("mark",-4.3,1.1)

func punch():
 var origin=pawn.position+Vector3.UP*pawn.eye_y*.8
 sound.fx("swish",-3.)
 if net.client:return
 if net.srv:net.note.rpc(3,pawn.net_id,origin,origin,0)
 for a in targets():
  if a.dying:continue
  var p=a.position+Vector3.UP*a.height*.567
  var d=p-origin
  if d.length()<3.46 and (d.normalized().dot(pawn.aim_ray())>.236 or d.length()<1.21) and clear_line(origin,p):
   damage(a,119.,p,d.normalized(),"С КУЛАКА")
   sound.fx("mark",-2.,.74)
   freeze=.046
   if not net.srv or net.mode=="coop":pawn.hp=min(100,pawn.hp+8)

func shockwave(pos):
 fx.circle(pos+Vector3.UP*.063,4.92,Boom.CREAM,30)
 fx.circle(pos+Vector3.UP*.078,2.64,Boom.GOLD,24)
 fx.spray(pos,24,Boom.GOLD,true)
 if net.srv:net.note.rpc(4,pawn.net_id,pos,pos,0)
 for a in targets():
  var d=a.position-pos
  if d.length()<5.25 and clear_line(pos+Vector3.UP*.42,a.position+Vector3.UP):
   damage(a,clamp(181.-d.length()*23.,52.,160.),a.position+Vector3.UP,d.normalized(),"УДАР СВЕРХУ")
 sound.fx("bang",-.5)
