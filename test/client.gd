extends SceneTree
var g
func _initialize():call_deferred("run")
func run():
 g=load("res://Dvor.tscn").instantiate()
 root.add_child(g)
 var n=g.net
 var p=g.pawn
 var hit=false
 var resp=false
 var people=0
 var sync=false
 var jumped=false
 var moved=false
 var wave=0
 var round_num=0
 for i in 1350:
  await physics_frame
  if not n.client:
   if i>380:break
   continue
  people=maxi(people,n.board.size())
  wave=maxi(wave,g.wave)
  round_num=maxi(round_num,n.phase)
  for row in n.board:
   if row[0]==g.multiplayer.get_unique_id() and row[7]>50 and row[2].distance_to(p.position)<1.35:sync=true
   if row[12]>1:resp=true
   if row[5]>0:hit=true
   if row[2].y>.56:moved=true
  if people<2:continue
  if i>100 and not jumped:
   jumped=true
   p.jump_buf=.137
  var dm=n.mode=="dm"
  if dm:g.set_physics_process(false)
  var desired=Vector2.ZERO
  var best=100.
  var aim=Vector3.ZERO
  for v in n.echoes.values():
   var a=v.object
   if dm:a.position=v.pos
   if a.kind==4 and not dm:continue
   var goal=a.position+Vector3.UP*(1.2 if a.kind==4 else a.height*.62)
   var origin=p.position+Vector3.UP*p.eye_y
   if dm and not g.clear_line(origin,goal):
    g.route.update(a.position)
    var travel=g.steer(p.position,(a.position-p.position).normalized())
    p.yaw=atan2(-travel.x,-travel.z)
    desired=Vector2.DOWN
   if origin.distance_to(goal)<best and g.clear_line(origin,goal):
    best=origin.distance_to(goal)
    aim=(goal-origin).normalized()
  p.fire_held=aim!=Vector3.ZERO and (not dm or n.slot==1)
  p.weapon=2
  if p.fire_held:
   p.yaw=atan2(-aim.x,-aim.z)
   p.pitch=asin(aim.y)
  if dm:n.predict(1./120.,desired,false,false)
 var ok=people>=2 and hit and sync and moved and (resp or n.mode=="coop" or round_num>=2)
 print("SUMMARY peers=",people," hit=",hit," movement=",moved," ack=",sync," respawn=",resp," mode=",n.mode," wave=",wave," round=",round_num," ok=",ok)
 g.menu()
 g.queue_free()
 await process_frame
 await process_frame
 quit(0 if ok else 1)
