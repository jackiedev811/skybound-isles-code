extends Node3D
# Original Blender-authored Pelican tree family. Reuses existing scenery
# placement; collision data is not modified. See source/license manifest.
const ROOT="res://environment_v07/vegetation/"
var records:Array=[]
var originals:Array[Node3D]=[]
var meshes:Dictionary={}
var active_batches:Array[MultiMeshInstance3D]=[]
var candidate_enabled:bool=false
var camera:Camera3D
var last_eye:=Vector3.INF
var budget:Dictionary={}
func texture(path:String)->Texture2D:
 return load(ROOT+path.trim_suffix(".png")+".res") as Texture2D
func configure(world:Node3D)->void:
 var leaf_texture:=texture("leaf_spray.png")
 for variant in 2:
  for lod in 2:
   var source:Node3D=load(ROOT+"coastal_tree_v%d_lod%d.scn"%[variant,lod]).instantiate()
   var parts=source.find_children("*","MeshInstance3D",true,false)
   var m:Mesh=parts[0].mesh.duplicate(true)
   for s in m.get_surface_count():
    var material:StandardMaterial3D=m.surface_get_material(s)
    if material.resource_name.begins_with("LeafSprays"):
     material.albedo_texture=leaf_texture;material.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
   meshes[Vector2i(variant,lod)]=m
   source.free()
  var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
  var card:=QuadMesh.new();card.size=Vector2(15.5,15.5)
  for angle in [0.0,PI*.5]:st.append_from(card,0,Transform3D(Basis(Vector3.UP,angle),Vector3(0,5.6,0)))
  var base_mesh:Mesh=st.commit()
  var arrays:Array=base_mesh.surface_get_arrays(0);var normals:PackedVector3Array=arrays[Mesh.ARRAY_NORMAL];normals.fill(Vector3.UP);arrays[Mesh.ARRAY_NORMAL]=normals
  var far_mesh:=ArrayMesh.new();far_mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
  var mat:=ShaderMaterial.new();mat.shader=preload("res://environment_v07/vegetation/far_tree.gdshader");mat.set_shader_parameter("albedo_atlas",texture("tree_impostor_v%d.png"%variant));mat.set_shader_parameter("crown_gain",.70)
  far_mesh.surface_set_material(0,mat);meshes[Vector2i(variant,2)]=far_mesh
 for child in world.get_children():
  if child is MultiMeshInstance3D and str(child.name).begins_with("Tree trunks"):originals.append(child)
  if child is MultiMeshInstance3D and str(child.name).begins_with("Island broadleaf canopies"):
   originals.append(child)
   for i in child.multimesh.instance_count:
    var old:Transform3D=child.global_transform*child.multimesh.get_instance_transform(i)
    var scale:float=old.basis.get_scale().y/12.0
    var ground:Vector3=old.origin-Vector3(0,9.0*scale,0)
    var t:=Transform3D(old.basis.orthonormalized().scaled(Vector3.ONE*scale*1.12),ground)
    records.append({"transform":t,"variant":records.size()%2,"tint":Color(.94,.98,.91).lerp(Color(1.02,1.0,.92),float(records.size()%11)/10.)})
 budget={"original_tree_count":records.size(),"textures_rgba8_mip_bytes":4194300,"near_triangles_per_tree":2380,"mid_triangles_per_tree":852,"far_triangles_per_tree":4,"layout_preserved":true}
func enable(value:bool)->void:
 candidate_enabled=value
 for original in originals:original.visible=not value
 for node in active_batches:node.visible=value
func update_lod(eye:Vector3)->void:
 for node in active_batches:remove_child(node);node.queue_free()
 active_batches.clear()
 var groups:Dictionary={};var counts:=[0,0,0]
 for r in records:
  var distance:float=eye.distance_to(r.transform.origin)
  if distance>3600:continue
  var lod:int=0 if distance<145 else 1 if distance<500 else 2
  counts[lod]+=1
  var cell:=Vector2i(floori(r.transform.origin.x/1200),floori(r.transform.origin.z/1200)) if lod==2 else Vector2i.ZERO
  var key:String="%d_%d_%d_%d"%[r.variant,lod,cell.x,cell.y]
  if not groups.has(key):groups[key]={"records":[],"variant":r.variant,"lod":lod,"anchor":Vector3(cell.x*1200+600,0,cell.y*1200+600) if lod==2 else eye}
  groups[key].records.append(r)
 for g in groups.values():
  var mm:=MultiMesh.new();mm.transform_format=MultiMesh.TRANSFORM_3D;mm.use_colors=true;mm.mesh=meshes[Vector2i(g.variant,g.lod)];mm.instance_count=g.records.size()
  for i in g.records.size():
   var r=g.records[i];var t:Transform3D=r.transform;t.origin-=g.anchor;mm.set_instance_transform(i,t);mm.set_instance_color(i,r.tint)
  var n:=MultiMeshInstance3D.new();n.multimesh=mm;n.position=g.anchor;n.visible=candidate_enabled;n.name="Candidate trees LOD%d variant%d"%[g.lod,g.variant]
  if g.lod==2:n.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  add_child(n);active_batches.append(n)
 budget["lod_counts"]=counts;budget["batches"]=groups.size();budget["submitted_tree_triangles"]=counts[0]*2380+counts[1]*852+counts[2]*4
 last_eye=eye
func _process(_delta:float)->void:
 if is_instance_valid(camera) and camera.global_position.distance_squared_to(last_eye)>1600:update_lod(camera.global_position)
