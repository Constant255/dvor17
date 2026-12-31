extends SceneTree
var g
var dt=1./120.
var total=0
var fails=0
func _initialize():call_deferred("run")
func check(b,n):
 total+=1
 if not b: fails+=1
 print("OK " if b else "FAIL ",n)

func run():
 g=load("res://Dvor.tscn").instantiate()
 root.add_child(g)
 g.set_physics_process(false)
 g.set_process(false)
 await physics_frame
 await physics_frame
 g.start(true)
 var p=g.pawn
 p.yaw=0.
 for i in 20:g.advance(dt,Vector2.ZERO,false,false)
 var initial=p.position
 for j in 3:
  p.request_dash=true
  for i in 26:g.advance(dt,Vector2.RIGHT,false,false)
 check(p.charge<1.,"spent three charges")
 p.request_dash=true
 g.advance(dt,Vector2.RIGHT,false,false)
 check(p.dash<=0.,"empty blocks dash")
 for i in 320:g.advance(dt,Vector2.ZERO,false,false)
 check(p.charge==3.,"recharge")
 p.position=Vector3(0,.1,18)
 p.velocity=Vector3.ZERO
 for i in 12:g.advance(dt,Vector2.ZERO,false,false)
 p.request_slide=true
 for i in 18:g.advance(dt,Vector2(0.,1.),true,false)
 check(p.low and p.eye_y>0.,"slide hold")
 p.jump_buf=.13
 for i in 2:g.advance(dt,Vector2(0.,1.),false,true)
 check(not p.low and p.velocity.y>10.,"standing on leap")
 for i in 37:g.advance(dt,Vector2.ZERO,false,false)
 var apex=p.position.y
 check(apex>2.05 and apex<2.4,"vertical apex")
 for i in 60:g.advance(dt,Vector2.ZERO,false,false)
 g.start(true)
 p.position=Vector3(0.,0.,18.)
 p.yaw=0.
 p.pitch=-.096
 p.view(.1)
 g.spawn(2)
 var a=g.mob[0]
 a.position=Vector3(0.,0.,14.)
 g.fire(1)
 check(a.hp<30.,"double barrel at four metres")
 g.start(true)
 g.spawn(0)
 a=g.mob[0]
 p.position=Vector3(2.35,0.,-1.)
 p.yaw=0.
 p.pitch=0.
 p.view(.1)
 a.position=Vector3(2.35,0.,-5.6)
 g.fire(0)
 check(a.hp==a.top,"solid cover")
 g.start(true)
 g.spawn(2)
 a=g.mob[0]
 p.position=Vector3(0.,0.,18.)
 a.position=Vector3(0.,0.,11.)
 g.toss(a,Vector3(0,1.2,15.6),Vector3(0,1.2,18))
 p.parry=.15
 for i in 24:g.move_missiles(dt)
 check(a.dying and g.deflects==1 and g.missiles.size()==0,"bottle hits sender")
 g.start(true)
 g.spawn(1)
 g.mob[0].position=Vector3(1.,0.,19.)
 p.position=Vector3(.0,0.,18.)
 g.shockwave(p.position)
 check(g.mob[0].dying,"slam area")
 g.start(true)
 p.position=Vector3(0.,0.,18.)
 for i in 10:
  g.spawn(i%3)
 for i in 480:
  g.advance(dt,Vector2(cos(i*.024),sin(i*.024)),i%100<20,i%130<16)
  g._process(dt)
 var valid=p.position.is_finite()
 for target in g.mob:
  if not target.position.is_finite():valid=false
 check(valid and p.hp==100,"practice stress and invulnerability")
 g.menu()
 check(g.mob.is_empty() and g.missiles.is_empty() and g.state=="title","return to menu")
 print("total ",total," failed ",fails)
 g.queue_free()
 await physics_frame
 quit(fails)
