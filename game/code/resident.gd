extends Node3D
const Block=preload("res://code/block.gd")
var kind
var rig
var mat
var arms=[]
var legs=[]
var telegraph
var floor_mark
var tempo=0.
var cooldown=0.
var stagger=0.
var wind=0.
var sway=1.
var dash=0.
var hit_timer=0.
var hp=0.
var top=0.
var dying=false
var speed=0.
var delta_v=Vector3.ZERO
var lunge=Vector3.ZERO
var heading=Vector3.ZERO
var scale_factor=1.
var aim_point=Vector3.ZERO
var height=1.
var radius=.45
var spec
var ghost=false
var popped=0.
var throw_time=0.

func init(yard,i,where,show=false):
 kind=i
 ghost=show
 position=where
 height=[1.92,1.63,2.26,2.07,2.07][i]
 radius=[.47,.36,.5,.404,.404][i]
 speed=[3.95,6.35,3.16,7.31,6.][i]
 hp=[130.,66.,165.,114.,100.][i]
 top=hp
 tempo=randf()*6.
 sway=[1.,-1.].pick_random()
 cooldown=randf_range(.64,1.75)
 rig=Node3D.new()
 add_child(rig)
 mat=yard.world_mat.duplicate()
 mat.set_shader_parameter("character",true)
 Block.model(rig,"b"+str(i),mat)
 for side in [-1,1]:
  var a=Block.model(rig,"a"+str(i)+("L" if side==-1 else "R"),mat)
  a.position=Vector3(side*[.373,.274,.408,.37,.37][i],[1.216,.938,1.465,1.472,1.472][i],0)
  arms.append(a)
  var l=Block.model(rig,"l"+str(i),mat)
  l.position=Vector3(side*[.154,.118,.182,.161,.161][i],[.59,.487,.805,.844,.844][i],0)
  legs.append(l)
 floor_mark=MeshInstance3D.new()
 floor_mark.mesh=PlaneMesh.new()
 floor_mark.mesh.size=Vector2(1.87,1.26)*(.75 if i==1 else 1.)
 var shadow=ShaderMaterial.new()
 shadow.shader=preload("res://art/shadow.gdshader")
 floor_mark.material_override=shadow
 floor_mark.layers=2
 floor_mark.position.y=.018
 add_child(floor_mark)
 telegraph=Block.lamp(rig,Vector3(.34,height*.77,.438),.69,Color("ff6b19"),1.4)
 telegraph.visible=false
 return self

func animate(dt,motion=0.):
 tempo+=dt*(2.9+motion*8.2)
 var swing=sin(tempo)*motion
 var prep=clampf(wind/.38,0.,1.)
 rig.position.y=abs(swing)*.094+sin(tempo)*.013-prep*.058
 rig.rotation.x=motion*.086-sin(prep*PI*.74)*.14+(.31 if dash>0 else 0.)-hit_timer*1.19
 rig.rotation.z=.049*swing+sin(tempo*.57)*(.079 if kind==2 else .021)
 for j in 2:
  var s=j*2.-1.
  legs[j].rotation.x=swing*.72*s
  arms[j].rotation.x=-swing*.46*s-.11-.078*cos(tempo)
  arms[j].rotation.z=s*(.07+.03*sin(tempo-.6))
 arms[1].rotation.x+=-2.54*(prep if wind>0 else throw_time/.26)
 if dash>0: arms[0].rotation.x=-1.46
 if ghost:
  arms[1].rotation.x+=[-.25,-.75,-1.04,-.15,-.1][kind]
  arms[0].rotation.z-=.095
 if kind==0:
  arms[0].rotation.x=-.03+.14*swing
  arms[0].rotation.z=-.116
 if kind>=3:
  arms[0].rotation.x=-.14+swing*.24-(.82 if dash>0 else .0)
  arms[1].rotation.x=-.21-swing*.24+.67*prep
  rig.rotation.y=-.42*prep+(.52 if dash>0 else 0.)
  arms[0].position.z=.325 if dash>0 else 0.
 telegraph.visible=wind>0.
 hit_timer=max(0.,hit_timer-dt)
 mat.set_shader_parameter("blink",clamp(hit_timer*15.,0.,.88))

func wound(power,kick):
 hp-=power
 delta_v+=kick
 hit_timer=.091
 stagger=.114
 if hp<=0: dying=true

func tick(g,dt):
 if dying: return
 var diff=g.pawn.global_position-global_position
 var dy=diff.y
 diff.y=0.
 var dist=diff.length()
 var f=diff.normalized()
 var r=Vector3(f.z,0,-f.x)
 var muzzle=position+Vector3.UP*height*.688
 var goal=g.pawn.global_position+Vector3.UP*(g.pawn.eye_y*.72)
 cooldown-=dt
 throw_time=max(throw_time-dt,0.)
 stagger-=dt
 var wish=Vector3.ZERO
 var visible_target=g.clear_line(muzzle,goal)
 if wind>0:
  wind-=dt
  if wind<=0:
   throw_time=.26
   if kind in [0,3]:
    lunge=f
    dash=.285 if kind==0 else .19
    cooldown=1.45 if kind==0 else .84
    g.sound.fx("swish",-7.,.78)
   else:
    g.toss(self,muzzle,aim_point)
    cooldown=randf_range(1.3,2.05) if kind==1 else randf_range(2.02,2.81)
    sway*=-1
  elif wind>.099: aim_point=goal+g.pawn.velocity.limit_length(8)*.126
 elif dash>0:
  dash-=dt
  wish=lunge*16.
  if dist<1.94 and abs(dy)<1.86 and visible_target:
   g.hurt(18 if kind==0 else 13,position)
   dash=0.
 elif stagger<=0:
  var range_ok=dist<3.94 if kind==3 else (dist<6. if kind==0 else dist<24.)
  if cooldown<0 and visible_target and range_ok and (kind not in [0,3] or abs(dy)<1.86):
   g.sound.say(["granny","kid","drunk","gop"][kind])
   wind=[.38,.46,.62,.264][kind]
   aim_point=goal
   g.sound.fx("warn",-12.,[.91,1.6,.64,1.25][kind])
  elif not visible_target:
   wish=g.steer(position,f)*speed
  elif kind in [0,3]:
   wish=f*speed
   if kind==3:wish+=r*sin(tempo*.43)*2.7
  else:
   var ideal=9. if kind==1 else 12.5
   wish=(f*clamp((dist-ideal)*.34,-.84,1.)+r*sway*(.71 if kind==1 else .34)).limit_length(1.)*speed
 if dash<=0: rotation.y=lerp_angle(rotation.y,atan2(f.x,f.z),1.-exp(-dt*10.))
 for other in g.mob:
  if other==self or other.dying: continue
  var d=position-other.position
  if d.length_squared()<1.38: wish+=d.normalized()*max(0.,1.18-d.length())*11.
 if dist<.94: wish-=f*(.94-dist)*13.
 delta_v.y=0.
 var move=(wish+delta_v)*dt
 delta_v=delta_v.move_toward(Vector3.ZERO,dt*29.)
 position=g.solve_walk(position,move,radius)
 animate(dt,min(1.,wish.length()/speed))
