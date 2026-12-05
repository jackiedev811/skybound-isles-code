extends RefCounted
## Blender-authored close-range hangar detail, 5 material surfaces, one shared
## MultiMesh per imported mesh. No changes to physics collision envelopes.
const Module=preload("res://environment_v06/airport_hangar_detail.glb")
const Surface=preload("res://environment_v06/airport_surface.gdshader")
static func pavement(concrete:bool) -> ShaderMaterial:
 var m:=ShaderMaterial.new();m.shader=Surface
 m.set_shader_parameter("albedo_map",load("res://assets/cc0/polyhaven/asphalt_02_diff_1k.jpg"))
 m.set_shader_parameter("normal_map",load("res://assets/cc0/polyhaven/asphalt_02_nor_gl_1k.jpg"))
 m.set_shader_parameter("roughness_map",load("res://assets/cc0/polyhaven/asphalt_02_rough_1k.jpg"))
 m.set_shader_parameter("concrete",concrete)
 return m
static func build(world:Node3D,airports:Array) -> void:
 var source:Node3D=Module.instantiate()
 var meshes:Array[MeshInstance3D]=[]
 _gather(source,meshes)
 for a:Dictionary in airports:
  for original:MeshInstance3D in meshes:
   var mm:=MultiMesh.new();mm.transform_format=MultiMesh.TRANSFORM_3D;mm.mesh=original.mesh
   mm.instance_count=3
   var anchor:Vector3=a.position
   for j in 3:
    var t:=Transform3D(Basis(Vector3.UP,float(a.heading)),world._airport_point(a,Vector3(172,0,-95-j*59))-anchor)
    mm.set_instance_transform(j,t*original.transform)
   var batch:=MultiMeshInstance3D.new();batch.name="Blender hangar detail "+str(a.code);batch.multimesh=mm
   batch.position=anchor;batch.visibility_range_end=1800.0;batch.visibility_range_end_margin=200.0
   world.add_child(batch)
 source.free()
static func _gather(node:Node,meshes:Array[MeshInstance3D])->void:
 if node is MeshInstance3D:meshes.append(node)
 for child in node.get_children():_gather(child,meshes)
