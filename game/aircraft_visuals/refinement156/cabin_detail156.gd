extends RefCounted
## Replace only the three-seat / six-owner material bucket with its newly source-authored
## bevel export. The original aircraft constructor and all its gates run first.
const PORTABLE = preload("res://aircraft_visuals/portable_resource_contract152.gd")
const PATH := "res://assets/original/refinement156/bell407_rear_seats156.glb"
const SHA := "cd501aaf0056e5494b5aff829f8759b1cc0e3393a560a53154db7f89af3dd1ce"
const IMPORT_IDENTITIES := {
  "res://assets/original/refinement156/bell407_rear_seats156.glb.import": "d264be1a38afd642e92756bd30992c60119e70e8fd735aab369c71b497011e79",
  "res://.godot/imported/bell407_rear_seats156.glb-013709623042ea1308edb0426e6b96e3.scn": "ae9ddd290b67cd04a9f9a59c02f551057d9bff3276b89dbb5a3845ab4fc01964",
  "res://.godot/imported/bell407_rear_seats156.glb-013709623042ea1308edb0426e6b96e3.md5": "56810a1b4fefb336d8a10299feb2e670b6e4ece36f3a9748b4ae07cdc53b8577"
}
const BASE_ROLE := "BELL407_Fitted_rear_seat096"
static func apply(actor:Node3D,profile:Dictionary)->Dictionary:
	if str(profile.get("reference_id",""))!="bell407gxi":return {"status":"not_applicable"}
	if not PORTABLE.verify_identity(PATH,SHA).is_empty():return {"status":"error","error":"seat_source_asset_sha256"}
	for path:String in IMPORT_IDENTITIES:
		if not PORTABLE.verify_identity(path,str(IMPORT_IDENTITIES[path])).is_empty():return {"status":"error","error":"seat_import_identity:"+path}
	var packed:=load(PATH) as PackedScene
	if packed==null:return {"status":"error","error":"seat_import_missing"}
	var instance:=packed.instantiate() as Node3D
	var imported:Array=instance.find_children("*","MeshInstance3D",true,false)
	if imported.size()!=1:instance.free();return {"status":"error","error":"seat_bucket_count"}
	var replacement:Mesh=imported[0].mesh
	if replacement.get_surface_count()!=1:instance.free();return {"status":"error","error":"seat_surface_count"}
	var target:MeshInstance3D=null
	for node:Node in actor.find_children("*","MeshInstance3D",true,false):
		if str(node.get_meta("source_export_group",""))!="interior":continue
		var mesh_node:=node as MeshInstance3D
		if mesh_node.mesh.get_surface_count()!=1:continue
		var material:Material=mesh_node.get_active_material(0)
		if material==null or material.resource_name!=BASE_ROLE:continue
		if target!=null:instance.free();return {"status":"error","error":"seat_base_bucket_ambiguous"}
		target=mesh_node
	if target==null:instance.free();return {"status":"error","error":"seat_base_bucket_missing"}
	if not replacement is ArrayMesh:instance.free();return {"status":"error","error":"seat_import_mesh_type"}
	var new_triangles:int=(replacement as ArrayMesh).surface_get_array_index_len(0)/3
	if new_triangles!=1128:instance.free();return {"status":"error","error":"seat_import_triangle_count"}
	var original_material:=target.get_active_material(0)
	var original_mesh:=target.mesh
	var old_bounds:=original_mesh.get_aabb();var new_bounds:=replacement.get_aabb()
	if old_bounds.position.distance_to(new_bounds.position)>.001 or old_bounds.size.distance_to(new_bounds.size)>.001:
		instance.free();return {"status":"error","error":"seat_envelope_changed","before":str(old_bounds),"after":str(new_bounds)}
	target.mesh=replacement
	target.set_surface_override_material(0,original_material)
	target.set_meta("base_imported_mesh156",original_mesh)
	target.set_meta("seat_source156",SHA)
	instance.free()
	var report:={"status":"applied","passenger_seats":3,"source_owners":6,"bevel_radius_m":0.024,"bevel_segments":3,"base_triangles":72,"new_triangles":new_triangles,"placement_and_envelope_unchanged":true,"source_sha256":SHA}
	actor.set_meta("cabin_detail156",report)
	return report
