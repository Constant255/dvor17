extends SceneTree
var g
var count=0
var errors=0
func check(ok,title):
 count+=1
 if not ok:errors+=1
 print("OK " if ok else "FAIL ",title)
func _initialize():call_deferred("run")
func run():
 g=load("res://Dvor.tscn").instantiate()
 root.add_child(g)
 g.set_physics_process(false)
 var p=g.pawn
 await physics_frame
 for where in ["school","yard","lab"]:
  g.start(true,where)
  await physics_frame
  await physics_frame
  var free=true
  var reach=true
  g.route.update(p.position)
  for data in g.yard.data.spawns:
   var at=g.Block.vec(data)
   if g.route.dist[g.route.index(at)]>=9999:reach=false
   for q in g.yard.obstacles:
    if absf(q.x-at.x)<q.a+.48 and absf(q.z-at.z)<q.b+.48:free=false
  check(free,where+" free spawns")
  check(reach,where+" connected navigation")
  check(g.fx.drops.visible==(where=="yard"),where+" rain")
  check(not g.raycast(p.position+Vector3.UP,p.position-Vector3.UP).is_empty(),where+" ground")
  if where=="school":
   for side in [-1,1]:
    for z in [-15.,0.,15.]:
     check(g.clear_line(Vector3(side*8.,1.54,z),Vector3(side*17.,1.54,z)),"gym path "+str([side,z]))
   g.start(false,"school")
   g.cfg.best=99999999
   for i in 6000:
    p.immunity=100
    if i%15==0:
     for a in g.mob:g.damage(a,1000,a.position,Vector3.UP,"")
    g.advance(1./120.,Vector2.ZERO,false,false)
    if g.state=="win":break
   check(g.state=="win" and g.kills==33,"school victory")
 check(g.exhibits.size()==5 and g.props.size()==8,"gallery")
 p.position=Vector3(0,0,-3)
 p.yaw=0.
 p.pitch=atan2(1.86-p.eye_y,17.92)
 g.fire(2)
 check(g.targets_hit==1,"live targets")
 for w in 3:
  p.select_gun(w)
  p.aiming=true
  for t in 80:p.view(1./120.)
  check(p.ads>.99 and p.eye.fov<g.cfg.fov*.9,"ADS "+str(w))
  p.aiming=false
  for t in 60:p.view(1./120.)
  check(p.ads<.01,"return "+str(w))
 g.start(true,"yard")
 check(g.props.is_empty() and g.exhibits.is_empty(),"clear props")
 g.spawn(3)
 var a=g.mob[0]
 a.position=Vector3(-1.74,0.,10.)
 p.yaw=0.
 p.pitch=0.
 p.eye_y=1.58
 g.fire(2)
 check(a.dying,"rifle")
 check(g.sound.speech.size()==5,"dialogue")
 g.menu()
 g.queue_free()
 await process_frame
 await process_frame
 print("total ",count," failed ",errors)
 quit(errors)
