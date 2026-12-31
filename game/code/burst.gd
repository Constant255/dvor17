extends Node3D
var pool=[]
var cursor=0
var materials={}
var bullet
var beam
var pieces
var drops
var wet_mesh
var live=[]
const CREAM=Color("fff0b7")
const GOLD=Color("ffa739")
const RED=Color("ed4425")
const AQUA=Color("5ffded")

func init():
 bullet=BoxMesh.new()
 beam=BoxMesh.new()
 pieces=BoxMesh.new()
 pieces.size=Vector3(1.,.61,.31)
 for i in 300:
  var s=MeshInstance3D.new()
  s.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  s.layers=8
  s.visible=false
  add_child(s)
  pool.append(s)
 drops=MultiMeshInstance3D.new()
 drops.layers=8
 wet_mesh=MultiMesh.new()
 wet_mesh.transform_format=MultiMesh.TRANSFORM_3D
 wet_mesh.mesh=BoxMesh.new()
 wet_mesh.mesh.size=Vector3(.005,.165,.005)
 wet_mesh.instance_count=960
 for i in 960:
  var vec=Vector3(randf_range(-27,27),randf_range(0,17),randf_range(-27,27))
  wet_mesh.set_instance_transform(i,Transform3D(Basis(Vector3.FORWARD,-.114),vec))
 drops.multimesh=wet_mesh
 drops.material_override=material(Color("abb1c96c"))
 add_child(drops)

func material(c):
 if materials.has(c):return materials[c]
 var m=StandardMaterial3D.new()
 m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 if c.a<.999:m.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
 m.albedo_color=c
 materials[c]=m
 return m

func take(m,pos,c,life,vel,sz,fall,spin):
 var s=pool[cursor]
 cursor=(cursor+1)%pool.size()
 s.mesh=m
 s.material_override=material(c)
 s.visible=true
 s.position=pos
 s.rotation=Vector3.ZERO
 s.scale=sz
 var id=Time.get_ticks_usec()
 s.set_meta("id",id)
 live.append([s,id,life,life,vel,sz,fall,spin])
 return s

func ray(a,b,c=CREAM,width=.018,dur=.088):
 var dir=b-a
 if dir.length()<.001:return
 var s=take(beam,(a+b)*.5,c,dur,Vector3.ZERO,Vector3(width,width,dir.length()),0,0)
 s.look_at(b,Vector3.RIGHT if abs(dir.normalized().dot(Vector3.UP))>.98 else Vector3.UP)

func circle(p,r,c,count=20):
 for j in count:
  var a=TAU*j/count
  var b=TAU*(j+1)/count
  ray(p+Vector3(cos(a),0,sin(a))*r,p+Vector3(cos(b),0,sin(b))*r,c,.04,.168)

func spray(where,amount=9,c=GOLD,burst=false):
 for i in amount:
  var d=Vector3(randf_range(-1.,1.),randf_range(-.46,1.),randf_range(-1.,1.)).normalized()
  var r=randf_range(.061,.18) if burst else randf_range(.023,.086)
  var tint=[CREAM,c,RED,GOLD,Color("d4d0ae"),Color("592f49"),Color("627f93")].pick_random() if burst else [CREAM,c,c].pick_random()
  var s=take(pieces,where,tint,randf_range(.344,.86) if burst else randf_range(.114,.27),d*randf_range(2.,8.),Vector3(r*1.83,r,r),17.,randf_range(-19.,19.))
  s.rotation=d*3.

func casing(pos,v):
 var e=take(preload("res://art/shell.res"),pos,Color("de9044"),1.1,v,Vector3.ONE,17.,16.)
 e.rotation.x=1.07
func clear():
 for s in pool:s.visible=false
 live.clear()

func tick(dt,clock):
 drops.position=Vector3(0,-fmod(clock*9.,10.),0)
 for j in range(live.size()-1,-1,-1):
  var d=live[j]
  var s=d[0]
  if s.get_meta("id")!=d[1]:
   live.remove_at(j)
   continue
  d[2]-=dt
  if d[2]<=0:
   s.visible=false
   live.remove_at(j)
   continue
  var k=clampf(d[2]/d[3],.001,1.)
  if d[6]==0: s.scale=d[5]*Vector3(k,k,1)
  else:
   d[4].y-=d[6]*dt
   s.position+=d[4]*dt
   if s.position.y<.03 and d[4].y<0:
    d[4].y*=-.31
    s.position.y=.031
   s.rotation+=Vector3(.72,1.,.5)*dt*d[7]
   s.scale=d[5]*min(1.,k*2.)
