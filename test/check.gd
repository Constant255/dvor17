extends SceneTree
var game
var checks=0
var errors=0
func _initialize():
 call_deferred("test")
func expect(statement,n):
 checks+=1
 if not statement: errors+=1
 print(("OK " if statement else "FAIL ")+n)
func frame(n=1):
 for j in n:await physics_frame

func test():
 game=load("res://Dvor.tscn").instantiate()
 root.add_child(game)
 game.set_physics_process(false)
 game.set_process(false)
 await frame(2)
 var g=game
 var p=g.pawn
 var tick=1./120.
 g.start(true)
 await frame()
 for i in 18:g.advance(tick,Vector2.ZERO,false,false)
 expect(p.is_on_floor(),"ground")
 var start=p.position
 for i in 38:g.advance(tick,Vector2(0,1),false,false)
 expect(start.distance_to(p.position)>2.45,"start and friction")
 p.request_slide=true
 g.advance(tick,Vector2(0,1),true,false)
 expect(p.slide and p.running>=18.,"slide")
 p.jump_buf=.134
 g.advance(tick,Vector2(0,1),true,true)
 expect(p.velocity.y>10. and p.running>17.,"jump carry")
 p.request_dash=true
 g.advance(tick,Vector2.RIGHT,false,false)
 expect(p.dash>0. and p.charge==2 and p.velocity.x>22,"air dash")
 for i in 25:g.advance(tick,Vector2.RIGHT,false,false)
 p.position=Vector3(-1,5,12)
 p.request_slide=true
 for i in 19:g.advance(tick,Vector2.ZERO,true,false)
 expect(p.bounce>0 and p.is_on_floor(),"slam")
 for i in 5:g.advance(tick,Vector2.ZERO,false,true)
 expect(p.velocity.y>13.,"slam jump")
 p.position=Vector3(24.94,2.,-4.)
 p.yaw=0.
 p.velocity=Vector3(10.,.0,0.)
 for i in 9:g.advance(tick,Vector2.RIGHT,false,false)
 p.jump_buf=.122
 g.advance(tick,Vector2.RIGHT,false,true)
 expect(p.velocity.y>9 and p.velocity.x<0,"wall jump")
 g.start(false)
 expect(g.wave==1 and g.mob.size()==4,"wave size")
 p.view(.01)
 var target=g.mob[0]
 var aim=target.position+Vector3.UP-p.eye.global_position
 p.yaw=atan2(-aim.x,-aim.z)
 p.pitch=asin(aim.normalized().y)
 p.forward=p.aim_ray()
 g.fire(0)
 expect(target.hp<target.top,"revolver")
 p.position=target.position+Vector3.BACK
 p.pitch=0.
 p.yaw=0.
 g.punch()
 expect(target.dying,"punch")
 p.position=Vector3(-1.,0.,10.)
 p.eye_y=1.58
 g.toss(g.mob[1],Vector3(-1.,1.,8.),p.position+Vector3.UP)
 p.parry=.16
 g.move_missiles(tick)
 expect(g.deflects==1,"parry")
 p.hp=100
 p.immunity=0.
 g.hurt(10,Vector3.ZERO)
 expect(p.hp==90,"damage")
 g.hurt(10,Vector3.ZERO)
 expect(p.hp==90,"iframes")
 g.pause_game()
 expect(g.state=="pause","pause")
 g.resume()
 expect(g.state=="run","resume")
 g.start(false)
 for i in 1800:
  g.advance(tick,Vector2.ZERO,false,false)
  if g.state!="run":break
 print("hp=",p.hp," mob=",g.mob.size()," shots=",g.missiles.size())
 expect(p.hp<100,"ai attacks")
 p.immunity=0.
 g.hurt(222,Vector3.ZERO)
 expect(g.state=="out","lose")
 g.start(false)
 g.cfg.best=99999999
 for i in 6000:
  p.immunity=100
  if i%15==0:
   for e in g.mob:
    g.damage(e,1000,e.position,Vector3.UP,"")
  g.advance(tick,Vector2.ZERO,false,false)
  if g.state=="win":break
 expect(g.state=="win" and g.kills==33,"win and score")
 print("total ",checks," failed ",errors)
 game.queue_free()
 await frame(2)
 quit(errors)
