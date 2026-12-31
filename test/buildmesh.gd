extends SceneTree

func _initialize():
 var source = ProjectSettings.globalize_path("res://../mesh/")
 for file in DirAccess.get_files_at(source):
  if not file.ends_with(".bin"):
   continue
  var data = FileAccess.get_file_as_bytes(source + file).to_float32_array()
  var p = PackedVector3Array()
  var c = PackedColorArray()
  var n = PackedVector3Array()
  var uv = PackedVector2Array()
  var tag = PackedVector2Array()
  for i in range(0, data.size(), 12):
   p.append(Vector3(data[i], data[i+1], data[i+2]))
   c.append(Color(data[i+3], data[i+4], data[i+5]))
   n.append(Vector3(data[i+6], data[i+7], data[i+8]))
   uv.append(Vector2(data[i+10], data[i+11]))
   tag.append(Vector2(data[i+9], 0))
  var arrays = []
  arrays.resize(Mesh.ARRAY_MAX)
  arrays[Mesh.ARRAY_VERTEX]=p
  arrays[Mesh.ARRAY_NORMAL]=n
  arrays[Mesh.ARRAY_COLOR]=c
  arrays[Mesh.ARRAY_TEX_UV]=uv
  arrays[Mesh.ARRAY_TEX_UV2]=tag
  var geo = ArrayMesh.new()
  geo.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
  var code = ResourceSaver.save(geo, "res://art/"+file.get_basename()+".res", ResourceSaver.FLAG_COMPRESS)
  if code: push_error(code)
 quit()
