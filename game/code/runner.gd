extends CharacterBody3D
const Block=preload("res://code/block.gd")
const WALK=10.6
const JUMP=11.85
const GRAV=32.
var eye=Camera3D.new()
var group=Node3D.new()
var grip=Node3D.new()
var revolver
var shotgun
var support
var ads=0.
var aiming=false
var rifle
var fist
var net_id=0
var dying=false
var radius=.4
var height:
 get:return .99 if low else 1.98
const INTERVAL=[.227,.695,1.04]
var muzzle
var mat
var helmet
var g
var hp=100
var yaw=0.
var pitch=0.
var side=0.
var eye_y=1.58
var lean=0.
var charge=3.
var slide=false
var slam=false
var slide_dir=Vector3.ZERO
var dash_dir=Vector3.ZERO
var dash=0.
var dash_lag=0.
var slide_time=0.
var immunity=0.
var jump_buf=0.
var attack_buf=0.
var punch_buf=0.
var jump_late=0.
var wall_late=0.
var wall=Vector3.ZERO
var walls_left=3
var landing=0.
var bounce=0.
var leap_cd=0.
var sway=Vector2.ZERO
var aim=Vector2.ZERO
var sway_time=0.
var step_time=0.
var running=0.
var weapon=0
var delay=[0.,0.,0.]
var pump=0.
var kick=0.
var jolt=0.
var swapped=0.
var cut=0.
var cut_cd=0.
var flash=0.
var parry=0.
var boost=0.
var forward=Vector3.FORWARD
var right=Vector3.RIGHT
var recoil=0.
var anim_clock=0.
var last_dir=1.
var low=false
var hit=0.
var hurt_from=0.
var request_dash=false
var request_slide=false
var fire_held=false

func init(match_node):
 g=match_node
 collision_layer=2
 collision_mask=1
 floor_snap_length=.26
 floor_stop_on_slope=false
 wall_min_slide_angle=0.
 safe_margin=.002
 max_slides=6
 helmet=CollisionShape3D.new()
 helmet.shape=CapsuleShape3D.new()
 helmet.shape.radius=.334
 helmet.shape.height=1.84
 helmet.position.y=.92
 add_child(helmet)
 add_child(eye)
 eye.near=.006
 eye.far=124.
 eye.current=true
 eye.add_child(group)
 group.add_child(grip)
 mat=g.yard.world_mat.duplicate()
 mat.set_shader_parameter("handgun",true)
 revolver=Block.model(grip,"revolver",mat,4)
 shotgun=Block.model(grip,"shotgun",mat,4)
 support=Block.model(grip,"support",mat,4)
 rifle=Block.model(grip,"rifle",mat,4)
 fist=Block.model(group,"fist",mat,4)
 muzzle=Block.lamp(grip,Vector3.ZERO,.041,Color("ff842a"),2.)
 muzzle.layers=4
 reset()

func reset():
 dying=false
 ads=0.
 aiming=false
 position=Vector3(-1.74,.057,13.54)
 yaw=-.082
 pitch=.033
 velocity=Vector3.ZERO
 hp=100
 charge=3.
 jump_buf=0.
 jump_late=0.
 wall_late=0.
 leap_cd=0.
 walls_left=3
 dash=0.
 dash_lag=0.
 bounce=0.
 slide=false
 slam=false
 request_slide=false
 request_dash=false
 eye_y=1.58
 aim=Vector2.ZERO
 immunity=0.
 fire_held=false
 attack_buf=0.
 punch_buf=0.
 weapon=0
 delay=[0.,0.,0.]
 pump=0.
 kick=0.
 recoil=0.
 jolt=0.
 sway=Vector2.ZERO
 lean=0.
 landing=0.
 swapped=.9
 cut=0.
 cut_cd=0.
 flash=0.
 parry=0.
 hit=0.
 boost=0.
 running=0.
 group.visible=true
 low=false
 helmet.shape.height=1.84
 helmet.position.y=.92
 eye.fov=g.cfg.fov
 view(.001)

func rotate_eye(rel):
 var k=.00176*g.cfg.sensitivity*lerp(1.,[.78,.85,.289][weapon],ads)
 yaw-=rel.x*k
 pitch=clamp(pitch-rel.y*k,-1.524,1.524)
 aim=(aim+rel*k*.32).limit_length(.087)

func select_gun(n):
 if n==weapon: return
 weapon=n
 ads=0.
 swapped=1.
 kick=0.
 g.sound.fx("clack",-5.,1.15)

func controls(e):
 if e is InputEventMouseMotion:
  rotate_eye(e.screen_relative)
 elif e is InputEventMouseButton:
  if e.button_index==MOUSE_BUTTON_LEFT:
   fire_held=e.pressed
   if e.pressed: attack_buf=.126
  elif e.button_index==MOUSE_BUTTON_RIGHT:aiming=e.pressed
  elif e.pressed:
   match e.button_index:
    MOUSE_BUTTON_MIDDLE: punch_buf=.118
    MOUSE_BUTTON_WHEEL_UP: select_gun((weapon+2)%3)
    MOUSE_BUTTON_WHEEL_DOWN: select_gun((weapon+1)%3)
 elif e is InputEventKey and e.pressed and not e.echo:
  match e.physical_keycode:
   KEY_SPACE: jump_buf=.137
   KEY_SHIFT: request_dash=true
   KEY_CTRL,KEY_C: request_slide=true
   KEY_F,KEY_E: punch_buf=.123
   KEY_1: select_gun(0)
   KEY_2: select_gun(1)
   KEY_3: select_gun(2)
   KEY_Q: select_gun((weapon+1)%3)

func move_input():
 var x=float(Input.is_physical_key_pressed(KEY_D))-float(Input.is_physical_key_pressed(KEY_A))
 var y=float(Input.is_physical_key_pressed(KEY_W))-float(Input.is_physical_key_pressed(KEY_S))
 return Vector2(x,y).limit_length(1.)

func tick(dt,move,hold_slide,hold_jump):
 forward=Vector3(-sin(yaw),0,-cos(yaw))
 right=Vector3(cos(yaw),0,-sin(yaw))
 var wish=right*move.x+forward*move.y
 var along=wish.normalized() if wish.length_squared()>.01 else forward
 var h=Vector3(velocity.x,0,velocity.z)
 var on=is_on_floor()
 side=move.x
 if on:
  walls_left=3
  jump_late=.093
  wall_late=0.
 else:
  jump_late-=dt
  wall_late-=dt
 bounce-=dt
 dash_lag-=dt
 leap_cd-=dt
 immunity-=dt
 boost-=dt
 step_time-=dt
 delay[0]-=dt
 delay[1]-=dt
 delay[2]-=dt
 if pump>0:
  pump-=dt
  if pump<=0 and weapon==1:
   g.sound.fx("pump",-4.)
   for k in 2:
    g.fx.casing(eye.global_position+aim_ray()*.58+right*.22-Vector3.UP*.19,right*(1.8+k*.7)+Vector3.UP*(2.+k*.54))
 if dash<=0: charge=min(3.,charge+dt*1.21)
 if request_dash and charge>=1. and dash_lag<=0.:
  dash=.143
  dash_lag=.205
  charge-=1.
  immunity=max(.193,immunity)
  dash_dir=along
  slide=false
  slam=false
  boost=.31
  velocity.y=0
  jolt=.091
  g.sound.fx("dash",-3.)
 request_dash=false
 if request_slide and not on and dash<=0 and not slam:
  slam=true
  slide=false
  velocity.y=-34.
  g.sound.fx("swish",-6.,.72)
 if on and (hold_slide or request_slide) and not slide and dash<=0.:
  slide=true
  slide_time=0.
  slide_dir=along
  h=slide_dir*max(18.9,h.length())
  g.sound.fx("slide",-7.)
 request_slide=false
 if slide and (not hold_slide and slide_time>.083 or not on): slide=false
 if slide:
  slide_time+=dt
  var heading=slide_dir.lerp(along,dt*1.94).normalized() if move.length()>.1 else slide_dir
  slide_dir=heading
  h=heading*max(14.1,h.length()-dt*1.91)
 if dash>0.:
  h=dash_dir*34.1
  velocity.y=0.
  dash-=dt
  if dash<=0: h=dash_dir*15.8
 elif slam:
  h=h.move_toward(wish*5.,dt*58.)
  velocity.y=-39.
 elif not slide:
  if on:
   var jump_chain=hold_jump or jump_buf>0
   if not (jump_chain and h.length()>WALK):
    h=h.move_toward(wish*WALK,dt*(110. if move.length()>0. else 118.))
  else:
   if move.length()>.01:
    var gain=clampf(WALK-h.dot(along),0.,42.*dt)
    h+=along*gain
    var side_speed=h-along*h.dot(along)
    h-=side_speed*min(dt*2.45,1.)
   velocity.y=max(-42.,velocity.y-GRAV*dt)
 if (jump_buf>0 or (hold_jump and on)) and leap_cd<=0:
  if on or jump_late>0 or dash>0. or wall_late>0.:
   velocity.y=JUMP
   if dash>0.:
    h=dash_dir*23.
    dash=0.
    boost=.45
   elif bounce>0.:
    velocity.y=16.6
    bounce=0.
   elif slide:
    h=slide_dir*max(18.92,h.length())
    boost=.37
   elif not on and jump_late<=0. and wall_late>0. and walls_left>0:
    h=wall*12.+(h-wall*h.dot(wall))*.82+wish*3.
    walls_left-=1
    velocity.y=11.9
    jolt=.081
    boost=.16
   jump_late=0.
   leap_cd=.096
   wall_late=0.
   slam=false
   slide=false
   jump_buf=0.
   g.sound.fx("jump",-6.,randf_range(.95,1.04))
   landing=.043
 jump_buf-=dt
 if slide!=low:
  if slide or not test_move(global_transform,Vector3.UP*.845):
   low=slide
   helmet.shape.height=.995 if low else 1.84
   helmet.position.y=helmet.shape.height*.5
 if low and not slide and velocity.y>0.: velocity.y=0.
 velocity.x=h.x
 velocity.z=h.z
 if on and velocity.y<=0 and h.length_squared()>.2 and test_move(global_transform,h*dt):
  var step=Vector3.UP*.434
  var above=global_transform.translated(step)
  var check=KinematicCollision3D.new()
  if not test_move(global_transform,step) and not test_move(above,h*dt) and test_move(above.translated(h*dt),-step,check):
   var rise=.434+check.get_travel().y
   if rise>.006 and check.get_normal().y>.866:
    position.y+=rise+.004
    landing-=rise*.65
 var before=velocity.y
 move_and_slide()
 if is_on_wall() and walls_left>0:
  for i in get_slide_collision_count():
   var n=get_slide_collision(i).get_normal()
   if abs(n.y)<.16:
    wall=n
    wall_late=.126
    if velocity.y< -4.5 and not slam and move.length()>.1: velocity.y=-4.5
 if is_on_floor():
  if slam:
   slam=false
   bounce=.23
   landing=-.379
   jolt=.21
   g.shockwave(position)
  elif before< -4. and not on:
   landing=-min(.23,abs(before)*.013)
   g.sound.fx("land",-7.)
  if h.length()>3. and step_time<=0. and not slide and dash<=0. and velocity.y<=0:
   step_time=.249
   g.sound.fx("step",-15.,randf_range(.82,1.11))
 if is_on_ceiling() and velocity.y>0:velocity.y=0
 running=Vector2(velocity.x,velocity.z).length()
 if position.y< -2.:position=Vector3(0,2,12)
 cut_cd-=dt
 parry-=dt
 if punch_buf>0. and cut_cd<=0.:
  cut=.335
  cut_cd=.385
  parry=.167
  punch_buf=0.
  last_dir*=-1.
  g.punch()
 if (fire_held or attack_buf>0) and delay[weapon]<=0:
  attack_buf=0.
  delay[weapon]=INTERVAL[weapon]
  flash=1.
  kick=1.
  recoil+=.021 if weapon==0 else .057
  jolt=.084 if weapon==0 else .168
  if weapon==1:
   pump=.29
   if not is_on_floor():velocity+=aim_ray()*-4.
  if weapon==2:pump=.42
  g.fire(weapon)
 attack_buf-=dt
 punch_buf-=dt

func aim_ray():
 return Vector3(-sin(yaw)*cos(pitch),sin(pitch),-cos(yaw)*cos(pitch))

func view(dt):
 anim_clock+=dt
 var pace=clamp(running/WALK,0.,1.)
 if not is_on_floor() or slide: pace*=.18
 sway_time+=dt*(13.4*pace+.24)
 eye_y=lerp(eye_y,.77 if low else 1.58,1.-exp(-26.*dt))
 lean=lerp(lean,-side*.029+(-.092 if slide else 0.),1.-exp(-13.*dt))
 var shake=g.cfg.shake
 var bob=sin(sway_time)*.019*pace*shake
 eye.position=Vector3(0,eye_y+landing*shake+bob,0)
 var jitter=randf_range(-1.,1.)*jolt*shake
 eye.rotation=Vector3(pitch+(recoil+jitter*.043)*shake,yaw+jitter*.033,lean*shake+jitter*.032)
 ads=move_toward(ads,1. if aiming and cut<=0 and dash<=0 and swapped<.27 else 0.,dt*(5.35 if weapon==2 else 7.6))
 var zoom=smoothstep(.0,1.,ads)
 var normal=g.cfg.fov+min(10.6,max(0.,running-11.)*.59)+(3. if boost>0. else 0.)
 eye.fov=lerp(eye.fov,lerp(normal,g.cfg.fov*[.75,.831,.296][weapon],zoom),1.-exp(-26.*dt))
 var f=tan(deg_to_rad(eye.fov)*.5)/.625
 group.scale=Vector3(.097,.097,.097*1.16/f)
 grip.scale=Vector3.ONE*[.83,.769,.641][weapon]
 var walk=cos(sway_time*.5)*.022*pace
 var drop=pow(swapped,1.5)*.34+sin(cut/.335*PI)*.22
 var shift=.025*sin(anim_clock*2.72)
 var fraction=clamp((g.get_viewport().get_visible_rect().size.aspect())/1.778,.74,1.19)
 grip.position=Vector3((.379+walk-aim.x)*fraction,-.388+bob*.83+shift*.24-aim.y+kick*.043-drop-clamp(velocity.y*.0025,-.043,.043),-.661+kick*.125)
 grip.rotation=Vector3(.061+kick*(.31 if weapon==0 else .239)-swapped*.49,.172-aim.x*.7,-.08+walk*1.61+kick*.115+swapped*.39)
 if weapon==1:grip.position+=Vector3(.018,-.009,-.041)
 if weapon==2:grip.position+=Vector3(.031,-.008,-.137)
 var ads_pose=Vector3(0.,[-.244,-.193,-.208][weapon]-drop+kick*.036,-.667+kick*.073)
 grip.position=grip.position.lerp(ads_pose,zoom)
 grip.rotation=grip.rotation.lerp(Vector3(.012+kick*.149,0.,0.),zoom)
 rifle.visible=weapon==2 and zoom<.933
 revolver.visible=weapon==0
 shotgun.visible=weapon==1
 support.visible=weapon==1 or rifle.visible
 support.position=Vector3(.047,.065,-.184) if weapon==2 else Vector3(0,0,sin(clamp(pump/.29,0.,1.)*PI)*.147)
 muzzle.position=Vector3(0,.089,[-1.087,-1.289,-2.01][weapon])
 muzzle.visible=flash>.15
 muzzle.mesh.size=Vector2.ONE*(.079 if weapon==0 else .101)*flash
 mat.set_shader_parameter("shot",Vector4(eye.global_position.x,eye.global_position.y,eye.global_position.z,flash))
 fist.visible=cut>0
 if fist.visible:
  var t=1.-clamp(cut/.335,0.,1.)
  var thrust=smoothstep(.0,.273,t)*(1.-smoothstep(.329,.99,t))
  fist.position=Vector3(-.452+.369*thrust,-.578+.378*thrust+.035*sin(t*PI),-.367-.245*thrust)
  fist.rotation=Vector3(.88-.18*thrust,-.212,.72-.63*thrust)
  fist.scale=Vector3.ONE*(.82+.13*thrust)
 aim=aim.lerp(Vector2.ZERO,1.-exp(-14.*dt))
 landing=lerp(landing,0.,1.-exp(-13.*dt))
 recoil*=exp(-18.*dt)
 kick*=exp(-16.*dt)
 swapped=max(0.,swapped-dt*7.4)
 jolt*=exp(-21.*dt)
 cut=max(0.,cut-dt)
 flash=max(0.,flash-16.*dt)
 hit=max(0.,hit-dt)
