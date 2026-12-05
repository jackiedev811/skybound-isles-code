extends RefCounted
## Independent156 finish pass, after the immutable base constructor succeeds.
## Geometry and original materials stay intact; each named outer surface gets
## its own material. Military paint, glazing, liners and moving gear stay unchanged.
## PC12 fixed painted bay surrounds share the selected fuselage bucket.
const SHADER = preload("res://aircraft_visuals/refinement156/civil_livery156.gdshader")
const PC12_GROUPS := ["fuselage", "nose", "passenger_door", "cargo_door", "tail_vertical", "rudder"]
const BELL_GROUPS := ["shell", "door"]

static func apply(actor:Node3D,profile:Dictionary)->Dictionary:
	var id:=str(profile.get("reference_id",""))
	if id not in ["pc12_ngx","bell407gxi"]:return {"status":"not_applicable","surfaces":[]}
	var expected:Array=PC12_GROUPS if id=="pc12_ngx" else BELL_GROUPS
	var role:="PC12_Paint" if id=="pc12_ngx" else "BELL407_Bell_light_shell096"
	var targets:Array[Dictionary]=[]
	var found:Dictionary={}
	for node:Node in actor.find_children("*","MeshInstance3D",true,false):
		var mesh_node:=node as MeshInstance3D
		var group:=str(node.get_meta("source_export_group",""))
		if not group in expected:continue
		if mesh_node.mesh==null:return {"status":"error","error":"missing_mesh:"+str(node.name)}
		for surface:int in mesh_node.mesh.get_surface_count():
			var original:Material=mesh_node.get_active_material(surface)
			if original==null or original.resource_name!=role:continue
			targets.append({"node":mesh_node,"surface":surface,"old_material":original})
			found[group]=true
	# Explicit material-group count prevents silently partial liveries after model changes.
	for owner:String in expected:
		if not found.has(owner):return {"status":"error","error":"livery_group_missing:"+owner}
	var result:Array=[]
	for target:Dictionary in targets:
		var mesh_node:MeshInstance3D=target.node
		var bind:=actor.global_transform.affine_inverse()*mesh_node.global_transform
		var paint:=ShaderMaterial.new()
		paint.resource_name="Skybound_Civil156_"+id
		paint.shader=SHADER
		paint.set_shader_parameter("bind_to_airframe",bind)
		paint.set_shader_parameter("scheme",0.0 if id=="pc12_ngx" else 1.0)
		if id=="bell407gxi":
			paint.set_shader_parameter("navy",Color("1f3a4e"))
			paint.set_shader_parameter("accent",Color("70bfc9"))
			paint.set_shader_parameter("pinstripe",Color("c8d6d9"))
		paint.set_meta("source_material_role",role)
		paint.set_meta("finish_stage",156)
		paint.set_meta("base_material",target.old_material)
		mesh_node.set_surface_override_material(int(target.surface),paint)
		result.append({"owner":str(mesh_node.name),"surface":int(target.surface),"base_role":role})
	var report:={"status":"applied","scheme":"Skybound Executive" if id=="pc12_ngx" else "Skybound Island Services","reference":id,"surfaces":result,"geometry_modified":false}
	actor.set_meta("civil_finish156",report)
	return report
