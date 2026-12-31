extends Node3D

var data
var world_mat:ShaderMaterial
var street_mat:ShaderMaterial
var mirror:SubViewport
var mirror_eye:Camera3D
var obstacles=[]
var wet=true
var world_geo
var lights=[]
const GRAIN=preload("res://art/grit.png")
const ATLAS=preload("res://art/atlas.png")

static func vec(arr):
 return Vector3(arr[0],arr[1],arr[2])

static func model(parent,asset,mat,layer=1):
 var node=MeshInstance3D.new()
 node.mesh=load("res://art/"+asset+".res")
 node.material_override=mat
 node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 node.layers=layer
 parent.add_child(node)
 return node

static func lamp(parent,where,sz,c,energy=1.0):
 var o=MeshInstance3D.new()
 o.mesh=QuadMesh.new()
 o.mesh.size=Vector2.ONE*sz*2.0
 var m=ShaderMaterial.new()
 m.shader=preload("res://art/flare.gdshader")
 m.set_shader_parameter("tint",Vector3(c.r,c.g,c.b)*energy)
 o.material_override=m
 o.position=where
 parent.add_child(o)
 return o

func init():

 var environment=Environment.new()
 environment.background_mode=Environment.BG_SKY
 var m=ShaderMaterial.new()
 m.shader=preload("res://art/cloud.gdshader")
 m.set_shader_parameter("grit",GRAIN)
 var sky=Sky.new()
 sky.sky_material=m
 sky.radiance_size=Sky.RADIANCE_SIZE_32
 environment.sky=sky
 var we=WorldEnvironment.new()
 we.environment=environment
 add_child(we)
 world_mat=ShaderMaterial.new()
 world_mat.shader=preload("res://art/world.gdshader")
 world_mat.set_shader_parameter("grit",GRAIN)
 world_mat.set_shader_parameter("atlas",ATLAS)

 mirror=SubViewport.new()
 mirror.size=Vector2i(560,315)
 mirror.render_target_update_mode=SubViewport.UPDATE_ALWAYS
 add_child(mirror)
 mirror_eye=Camera3D.new()
 mirror_eye.cull_mask=1
 mirror.add_child(mirror_eye)
 street_mat=world_mat.duplicate()
 street_mat.set_shader_parameter("ground",preload("res://art/asphalt.png"))
 street_mat.set_shader_parameter("mirrored",mirror.get_texture())
 load_map("yard")

var key=""
var level
func load_map(id):
 if key==id:return
 if level:
  remove_child(level)
  level.queue_free()
 key=id
 obstacles.clear()
 lights.clear()
 level=Node3D.new()
 add_child(level)
 var path="site" if key=="yard" else key
 data=JSON.parse_string(FileAccess.get_file_as_string("res://art/"+path+".json"))
 world_geo=model(level,"town" if key=="yard" else key,world_mat)
 if key=="yard":model(level,"floor",street_mat,2)
 for v in data.glows:
  lights.append(lamp(level,vec(v[0]),v[1],Color.hex((int(v[2])<<8)|255),v[3]))
 var body=StaticBody3D.new()
 level.add_child(body)
 solid(body,Vector3(0,-.25,0),Vector3(55,.5,55))
 for q in data.colliders:
  solid(body,Vector3(q.x,(q.y+q.h)*.5,q.z),Vector3(2*q.a,q.h-q.y,2*q.b))
  if q.h>.42 and q.y<1.9:
   obstacles.append(q)
func solid(body,p,sz):
 var node=CollisionShape3D.new()
 node.shape=BoxShape3D.new()
 node.shape.size=sz
 body.add_child(node)
 node.position=p

func refresh(view,flash):
 if wet:
  var t=view.global_transform
  t.origin.y*=-1.
  var b=t.basis
  b.x.y*=-1.
  b.z.y*=-1.
  b.y=b.z.cross(b.x)
  t.basis=b
  mirror_eye.global_transform=t
  mirror_eye.near=view.near
  mirror_eye.fov=view.fov
 world_mat.set_shader_parameter("shot",flash)
 street_mat.set_shader_parameter("shot",flash)

func reflections(on):
 on=on and key=="yard"
 wet=on
 street_mat.set_shader_parameter("wet",on)
 mirror.render_target_update_mode=SubViewport.UPDATE_ALWAYS if on else SubViewport.UPDATE_DISABLED
