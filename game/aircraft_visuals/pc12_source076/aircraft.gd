extends "res://aircraft_visuals/single_engine_airframe.gd"
const Portable152 = preload("res://aircraft_visuals/portable_resource_contract152.gd")
## Saved-source PC12 stage168 in the stable076 interface namespace. Admission is owned by
## the unchanged Catalogue/source and visual guards. No physics or save writes.
## Prefixes preserve the immutable historical074 subclass public members.
const SOURCE_POSE076=preload("res://aircraft_visuals/pc12_source076/pose.gd")
const MANIFEST_PATH076:="res://assets/original/pc12_master076/manifest.json"
const SOURCE_DIRECTORY076:="res://assets/original/pc12_master076/"
const EXPECTED_GROUPS076:Array[String]=[
	"fuselage",
	"glazing",
	"interior",
	"passenger_door",
	"cargo_door",
	"nose",
	"cockpit",
	"yoke_left",
	"yoke_right",
	"throttle",
	"wing_left",
	"flap_left",
	"aileron_left",
	"flap_arm_left_0",
	"flap_arm_left_1",
	"flap_arm_left_2",
	"wing_right",
	"flap_right",
	"aileron_right",
	"flap_arm_right_0",
	"flap_arm_right_1",
	"flap_arm_right_2",
	"tail_horizontal",
	"tail_vertical",
	"rudder",
	"elevator_left",
	"elevator_right",
	"propeller",
	"spinner",
	"gear_main_left",
	"gear_main_left_suspension",
	"gear_main_left_wheel",
	"gear_main_left_door",
	"gear_main_right",
	"gear_main_right_suspension",
	"gear_main_right_wheel",
	"gear_main_right_door",
	"gear_nose",
	"gear_nose_steering",
	"gear_nose_suspension",
	"gear_nose_wheel",
	"gear_nose_door_left",
	"gear_nose_door_right",
	"airstair_tread_0",
	"airstair_tread_1",
	"airstair_tread_2",
	"airstair_tread_3",
	"gear_main_left_torque_upper",
	"gear_main_left_torque_lower",
	"gear_main_right_torque_upper",
	"gear_main_right_torque_lower"
]

var source076_manifest:Dictionary={}
var source076_groups:Dictionary={}
var source076_materials:Dictionary={}
var source076_pose_state:Dictionary={}
var source076_pose_matrices:Dictionary={}
var source076_ready:=false
var source076_error:="not_loaded"
var _p76_source_scenes:Dictionary={}
var _p76_source_rest_inverse:Dictionary={}
var _p76_propeller_degrees:=0.0
var _p76_wheel_spin_degrees:Dictionary={}
var _p76_display_dirty:=true
var source076_main_bridge_active:=false
var source076_main_bridge_status:="not_sampled"
var _p76_building:=false
const CABIN_LIGHT_PATH168 := "res://assets/original/pc12_master076/cabin_lighting168.json"
const CABIN_LIGHT_SHA168 := "2e86fea91c0e01491daf537d855197b7a3383534e1568a8a13c2ecbd907eb5c1"
var source168_cabin_lighting:Dictionary={}
var source168_cabin_lights:Array[OmniLight3D]=[]

# Fixed source identity and path; no generic bypass boolean or alternative path.
# Ordinary build() uses this same preflight, so callers cannot skip candidate checks.
func load_review_candidate(profile:Dictionary)->Dictionary:
	build(profile)
	return {"ok":source076_ready,"error":source076_error,"manifest":MANIFEST_PATH076,
		"source_sha256":source076_manifest.get("source_blend_sha256",""),
		"review_candidate_only":true,"normal_route_admitted":false}

func build(profile:Dictionary)->void:
	# The immutable074 QA class has its own strict074 preflight and overrides.
	# Only that exact historical class may retain its original shared build route.
	if _p76_is_historical074():
		super.build(profile)
		return
	source076_ready=false
	source076_main_bridge_active=false
	source076_main_bridge_status="build_initialization"
	_p76_building=true
	_telemetry.clear()
	source076_error=_p76_prepare_candidate()
	if not source076_error.is_empty():
		if is_instance_valid(_root):_root.visible=false
		push_error("PC12 source076 candidate rejected: "+source076_error)
		_p76_building=false
		return
	source076_groups.clear()
	source076_pose_state.clear()
	source076_pose_matrices.clear()
	_p76_source_rest_inverse.clear()
	_p76_propeller_degrees=0.0
	_p76_wheel_spin_degrees.clear()
	_time=0.0
	_instrument_clock=0.0
	_p76_display_dirty=true
	super.build(profile)
	var rest:Dictionary=SOURCE_POSE076.evaluate(source076_manifest,source076_manifest.source_pose_state)
	for group:String in rest:_p76_source_rest_inverse[group]=Transform3D(rest[group]).affine_inverse()
	source076_ready=true
	_stats.merge({"review_candidate_only":str(get_script().resource_path).ends_with("/review_candidate.gd"),
		"runtime_route_kind":"production_builder" if str(get_script().resource_path)=="res://aircraft_visuals/pc12_ngx_aircraft.gd" else "explicit_source_review",
		"source_stage":168,"source076_manifest":MANIFEST_PATH076,"source_sha256":source076_manifest.source_blend_sha256,
		"source_export_group_count":source076_groups.size(),"source_acceptance":source076_manifest.acceptance,
		"geometry_authority":"saved168 source; no runtime airframe mesh reconstruction",
		"runtime_only_geometry":["live_displays","mission_cargo_props"],
		"source168_cabin_light_contract_sha256":CABIN_LIGHT_SHA168,"source168_cabin_light_count":source168_cabin_lights.size(),
		"suspension_visual_travel":"source-authored lower assemblies driven by actual wheel compression"},true)
	animate(0.0,0.0,true,0)
	_p76_building=false

static func _p76_digest(path:String)->String:
	if not FileAccess.file_exists(path):return ""
	var context:=HashingContext.new()
	context.start(HashingContext.HASH_SHA256)
	context.update(FileAccess.get_file_as_bytes(path))
	return context.finish().hex_encode()

static func validate_manifest076(manifest:Dictionary)->String:
	if manifest.get("schema","")!="pc12_master_runtime.v1":return "wrong_schema"
	if int(manifest.get("stage",0))!=168:return "wrong_stage"
	if manifest.get("acceptance","")!="SAVED_SOURCE_REQUIRES_EXTERNAL_ADMISSION":return "invalid_source_authority_label"
	if not bool(manifest.get("source_unchanged_by_export",false)):return "unverified_saved_source_export"
	if str(manifest.get("source_blend_sha256","")).length()!=64:return "missing_saved_source_identity"
	for field:String in ["exports","materials","texture_dependencies","source_pose_state","gear"]:
		if not manifest.get(field) is Dictionary:return "missing_dictionary:"+field
	for field:String in ["flight_motions","flight_links","access_motions","cockpit_controls","live_displays"]:
		if not manifest.get(field) is Array:return "missing_array:"+field
	if manifest.exports.size()!=EXPECTED_GROUPS076.size():return "wrong_export_group_count"
	for group:String in EXPECTED_GROUPS076:
		if not manifest.exports.has(group):return "missing_group:"+group
		if not manifest.exports[group] is Dictionary:return "invalid_group_record:"+group
		var item:Dictionary=manifest.exports[group]
		if not item.get("materials") is Array or item.materials.is_empty():return "missing_group_materials:"+group
		if str(item.get("file",""))!="pc12_"+group+"076.glb":return "wrong_group_filename:"+group
		if str(item.get("sha256","")).length()!=64:return "missing_group_hash:"+group
		if str(item.get("component","")) not in ["fuselage","engine_0","wing_left","wing_right","tail_horizontal","tail_vertical","gear_left","gear_right","gear_nose"]:return "unknown_damage_owner:"+group
		for role:String in item.get("materials",[]):
			if not manifest.materials.has(role):return "unknown_material_role:"+role
	for role:String in manifest.materials:
		if not role.begins_with("PC12_") or not manifest.materials[role] is Dictionary:return "invalid_source_material_role"
		var recipe:Dictionary=manifest.materials[role]
		if not recipe.get("color_rgba") is Array or recipe.color_rgba.size()!=4:return "invalid_material_color:"+role
		for value in recipe.color_rgba:
			if not (value is float or value is int) or not is_finite(float(value)):return "nonfinite_material_color:"+role
		for field:String in ["roughness","metallic","normal_scale"]:
			if not recipe.has(field) or not is_finite(float(recipe[field])):return "incomplete_material_recipe:"+role
		for field:String in ["double_sided","transparent"]:
			if not recipe.get(field) is bool:return "incomplete_material_flag:"+role
		if recipe.get("color_space","")!="linear":return "wrong_material_color_space:"+role
		for field:String in ["albedo_texture","normal_texture","orm_texture"]:
			if recipe.has(field) and not manifest.texture_dependencies.has(str(recipe[field])):return "unhashed_texture:"+role
	if manifest.live_displays.size()!=4:return "wrong_live_display_count"
	var displays:Dictionary={}
	for display:Dictionary in manifest.live_displays:
		var id:=str(display.get("name",""))
		if id not in ["LiveSingleDisplay0","LiveSingleDisplay1","LiveSingleDisplay2","LiveSingleDisplay3"] or displays.has(id):return "wrong_live_display_identity"
		if not SOURCE_POSE076._vector_valid(display.get("position_game_xyz")):return "invalid_display_position"
		for field:String in ["size_m","uv_scale","uv_offset"]:
			if not display.get(field) is Array or display[field].size()!=2:return "invalid_display_plane"
		displays[id]=true
	if not manifest.gear.get("mechanisms") is Array or manifest.gear.mechanisms.size()!=3:return "wrong_gear_mechanism_count"
	if not manifest.gear.get("doors") is Array or manifest.gear.doors.size()!=4:return "wrong_gear_door_count"
	return SOURCE_POSE076.validate(manifest)

static func verify_candidate_assets076(manifest:Dictionary)->String:
	var error:=validate_manifest076(manifest)
	if not error.is_empty():return error
	for path:String in manifest.texture_dependencies:
		if not path.begins_with("res://assets/") or ".." in path:return "invalid_texture_path"
		error=Portable152.verify_identity(path,str(manifest.texture_dependencies[path]))
		if not error.is_empty():return "texture_hash_mismatch:"+path+":"+error
	for group:String in EXPECTED_GROUPS076:
		var item:Dictionary=manifest.exports[group]
		error=Portable152.verify_identity(SOURCE_DIRECTORY076+str(item.file),str(item.sha256))
		if not error.is_empty():return "export_hash_mismatch:"+group+":"+error
	return ""

func _p76_prepare_candidate()->String:
	if not FileAccess.file_exists(MANIFEST_PATH076):return "missing_manifest"
	var parsed:Variant=JSON.parse_string(FileAccess.get_file_as_string(MANIFEST_PATH076))
	if not parsed is Dictionary:return "invalid_manifest_json"
	var manifest:Dictionary=parsed
	var error:=verify_candidate_assets076(manifest)
	if not error.is_empty():return error
	var scenes:Dictionary={}
	for group:String in EXPECTED_GROUPS076:
		var item:Dictionary=manifest.exports[group]
		var path:=SOURCE_DIRECTORY076+str(item.file)
		error=Portable152.verify_identity(path,str(item.sha256))
		if not error.is_empty():return "export_hash_mismatch:"+group+":"+error
		# ResourceLoader uses Godot's imported PackedScene: do not generate_scene()
		# via GLTFDocument, which would bypass imported LOD/shadow resources.
		var scene:=load(path) as PackedScene
		if scene==null:return "imported_scene_unavailable:"+group
		scenes[group]=scene
	var lighting_error:=_p76_load_cabin_lighting168(manifest)
	if not lighting_error.is_empty():return lighting_error
	source076_manifest=manifest
	_p76_source_scenes=scenes
	return ""

static func _p76_source_color(values:Array)->Color:
	return Color(float(values[0]),float(values[1]),float(values[2]),float(values[3]) if values.size()>3 else 1.0).linear_to_srgb()

func _make_materials(_accent:Color)->void:
	_materials.clear()
	_civil_finish.clear()
	# Reuse materials across rebuild until old queued visual nodes are released.
	for role:String in source076_manifest.materials:
		var recipe:Dictionary=source076_manifest.materials[role]
		var material:StandardMaterial3D=source076_materials.get(role,StandardMaterial3D.new())
		material.resource_name=role
		material.albedo_texture=null
		material.normal_texture=null
		material.roughness_texture=null
		material.metallic_texture=null
		material.ao_texture=null
		material.normal_enabled=false
		material.ao_enabled=false
		material.albedo_color=_p76_source_color(recipe.color_rgba)
		material.roughness=float(recipe.roughness)
		material.metallic=float(recipe.metallic)
		material.normal_scale=float(recipe.normal_scale)
		material.cull_mode=BaseMaterial3D.CULL_DISABLED if bool(recipe.double_sided) else BaseMaterial3D.CULL_BACK
		material.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA if bool(recipe.transparent) else BaseMaterial3D.TRANSPARENCY_DISABLED
		material.clearcoat_enabled=float(recipe.get("clearcoat",0))>0
		material.clearcoat=float(recipe.get("clearcoat",0))
		material.clearcoat_roughness=float(recipe.get("clearcoat_roughness",0.03))
		var emission:=_p76_source_color(recipe.get("emission_rgba",[0,0,0,1]))
		material.emission_enabled=float(recipe.get("emission_energy",0))>0 and maxf(emission.r,maxf(emission.g,emission.b))>0
		material.emission=emission
		material.emission_energy_multiplier=float(recipe.get("emission_energy",0))
		if recipe.has("albedo_texture"):material.albedo_texture=load(str(recipe.albedo_texture))
		if recipe.has("normal_texture"):
			material.normal_texture=load(str(recipe.normal_texture))
			material.normal_enabled=true
		if recipe.has("orm_texture"):
			var orm:Texture2D=load(str(recipe.orm_texture))
			material.roughness_texture=orm
			material.roughness_texture_channel=BaseMaterial3D.TEXTURE_CHANNEL_GREEN
			material.metallic_texture=orm
			material.metallic_texture_channel=BaseMaterial3D.TEXTURE_CHANNEL_BLUE
			material.ao_texture=orm
			material.ao_texture_channel=BaseMaterial3D.TEXTURE_CHANNEL_RED
		material.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		material.texture_repeat=bool(recipe.get("texture_repeat",true))
		material.uv1_triplanar=false
		material.uv1_world_triplanar=false
		material.set_meta("source_material_role",role)
		material.set_meta("source_material_recipe",recipe)
		source076_materials[role]=material

func _build_airframe_geometry()->void:
	_eye=spec.contract.cockpit_eye
	for component:String in ["fuselage","engine_0","wing_left","wing_right","tail_horizontal","tail_vertical","gear_left","gear_right","gear_nose"]:_component(component)
	_glazing.reparent(_parts.fuselage)
	_interior.reparent(_parts.fuselage)
	for group:String in EXPECTED_GROUPS076:
		var item:Dictionary=source076_manifest.exports[group]
		var parent:Node3D=_parts[str(item.component)]
		if group=="glazing":parent=_glazing
		elif group in ["interior","cockpit","yoke_left","yoke_right","throttle"]:parent=_interior
		var owner:=Node3D.new()
		owner.name="Source_"+group
		owner.set_meta("source_export_group",group)
		owner.set_meta("source_motion_owner",item.get("parent"))
		owner.set_meta("damage_component",str(item.component))
		parent.add_child(owner)
		source076_groups[group]=owner
		var imported:Node3D=_p76_source_scenes[group].instantiate()
		owner.add_child(imported)
		_p76_bind_imported(imported,group)
	for group:String in ["flap_left","flap_right"]:_flaps.append(source076_groups[group])
	for group:String in ["gear_main_left","gear_main_right","gear_nose"]:_gear.append(source076_groups[group])
	_propellers.append(source076_groups.propeller)
	for group:String in ["yoke_left","yoke_right"]:yokes.append(source076_groups[group])
	handles.append(source076_groups.throttle)
	for group:String in ["passenger_door","cargo_door"]:doors.append(source076_groups[group])
	_p76_build_source_displays()
	_p76_build_mission_payload()

func _p76_bind_imported(root_node:Node,group:String)->void:
	var stack:Array[Node]=[root_node]
	while not stack.is_empty():
		var node:Node=stack.pop_back()
		for child in node.get_children():stack.append(child)
		if not node is MeshInstance3D:continue
		assert(node.mesh!=null,"Missing PC12 source mesh")
		# Per-surface overrides keep imported ArrayMesh identity, source arrays,
		# generated import LODs and shadow mesh intact through shared build().
		assert(node.material_override==null,"Unexpected imported whole-mesh material override")
		for surface in node.mesh.get_surface_count():
			var original:Material=node.mesh.surface_get_material(surface)
			assert(original!=null and source076_materials.has(original.resource_name),"Unknown PC12 source material")
			node.set_surface_override_material(surface,source076_materials[original.resource_name])
		if group=="interior":node.layers |= int(source168_cabin_lighting.light_cull_mask)
		node.set_meta("source_export_group",group)
		node.set_meta("source_attributes_preserved",true)
		node.set_meta("imported_mesh_instance_id",node.mesh.get_instance_id())

func _p76_build_source_displays()->void:
	_display_viewport=SubViewport.new()
	_display_viewport.name="SingleEngineLiveAvionics"
	_display_viewport.size=Vector2i(1536,512)
	_display_viewport.disable_3d=true
	_display_viewport.render_target_update_mode=SubViewport.UPDATE_ONCE
	_interior.add_child(_display_viewport)
	_display_canvas=preload("res://aircraft_visuals/single_engine_instruments.gd").new()
	_display_viewport.add_child(_display_canvas)
	for display:Dictionary in source076_manifest.live_displays:
		var screen:=MeshInstance3D.new()
		screen.name=str(display.name)
		var quad:=QuadMesh.new()
		quad.size=Vector2(float(display.size_m[0]),float(display.size_m[1]))
		screen.mesh=quad
		screen.position=SOURCE_POSE076.v3(display.position_game_xyz)
		var material:=StandardMaterial3D.new()
		material.albedo_texture=_display_viewport.get_texture()
		material.uv1_scale=Vector3(float(display.uv_scale[0]),float(display.uv_scale[1]),1)
		material.uv1_offset=Vector3(float(display.uv_offset[0]),float(display.uv_offset[1]),0)
		material.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		screen.material_override=material
		screen.set_meta("runtime_only_geometry","live_display")
		_interior.add_child(screen)
		screen_count+=1

func _p76_build_mission_payload()->void:
	# Same two legacy mission props and load thresholds; not source airframe.
	var material:=StandardMaterial3D.new()
	material.albedo_color=Color("a49165")
	material.roughness=0.94
	for index in 2:
		var payload:=Node3D.new()
		payload.name="RuntimeMissionCargo%d"%index
		payload.position=Vector3(0,float(spec.floor_y)+0.22,2.55+index*0.43)
		payload.set_meta("runtime_only_geometry","mission_cargo")
		_interior.add_child(payload)
		_payload.append(payload)
		var visual:=MeshInstance3D.new()
		var box:=BoxMesh.new()
		box.size=Vector3(0.65,0.43,0.39)
		visual.mesh=box
		visual.material_override=material
		visual.set_meta("runtime_only_geometry","mission_cargo")
		payload.add_child(visual)

func update_instruments(data:Dictionary)->void:
	super.update_instruments(data)
	_p76_display_dirty=true

# Read-only bridge for the QA candidate host: current Main telemetry omits trim
# and signed rolling speed. No simulator, source or save state is modified here.
func update_from_vehicle076(model:Object,instrument_data:Dictionary={})->void:
	var data:Dictionary=model.telemetry()
	data.merge(instrument_data,true)
	var local_velocity:Vector3=Basis(model.orientation).inverse()*Vector3(model.velocity)
	data.merge({"trim":float(model.trim),"wheel_roll_speed_mps":-local_velocity.z,
		"engine_on":bool(model.engines_running),"engine_spool":float(model.engine_spool),
		"speed_knots":float(model.indicated_airspeed)*1.94384,"altitude_feet":float(model.position.y)*3.28084,
		"pitch":float(model.pitch),"bank":float(model.bank),"fuel":float(model.fuel),
		"heading":fposmod(-rad_to_deg(float(model.heading)),360.0)},true)
	update_instruments(data)

func animate(dt:float,engine_spool:float,gear_down:bool,flaps:int,_nacelle:float=0.0)->void:
	if not source076_ready:return
	if not _p76_building:_p76_sync_main_vehicle()
	# Intentionally DO NOT call super.animate(): both shared base implementations
	# apply procedural retraction translation/rotation to _gear and must not run.
	var elapsed:=maxf(dt,0.0)
	_time+=elapsed
	_door_fraction=move_toward(_door_fraction,1.0 if _door_requested else 0.0,elapsed*0.45)
	_gear_fraction=clampf(float(_telemetry.get("gear_extension",move_toward(_gear_fraction,1.0 if gear_down else 0.0,elapsed*0.42))),0,1)
	var controls:Vector3=_telemetry.get("control_surfaces",Vector3.ZERO)
	controls=controls.clamp(-Vector3.ONE,Vector3.ONE)
	var rpm_fraction:=float(_telemetry.get("prop_rpm_fraction",engine_spool)) if bool(_telemetry.get("engine_on",true)) else 0.0
	var rpm:=float(_telemetry.get("prop_rpm_actual",rpm_fraction*float(spec.contract.prop_rpm)))
	_p76_propeller_degrees=fposmod(_p76_propeller_degrees+elapsed*rpm*6.0,360.0)
	var roll_speed:=float(_telemetry.get("wheel_roll_speed_mps",0))
	var loads:Dictionary=_telemetry.get("wheel_loads_by_id",{})
	for mechanism:Dictionary in source076_manifest.gear.mechanisms:
		var group:String=mechanism.wheel_group
		var component:String=source076_manifest.exports[group].component
		var spin:=float(_p76_wheel_spin_degrees.get(group,0))
		if _gear_fraction>=0.95 and float(loads.get(component,0))>0:
			# +X wheel axes require negative rotation for forward(-Z) rolling:
			# the bottom tread then moves +Z relative to the axle.
			spin=fposmod(spin-rad_to_deg(roll_speed/float(mechanism.wheel_radius_m))*elapsed,360.0)
		_p76_wheel_spin_degrees[group]=spin
	# Backend reports Godot+Y yaw; the source parameter is right-positive
	# and its authored solver negates that parameter about+Y. Convert once.
	var steering:Dictionary=_telemetry.get("wheel_steering_by_id",{})
	source076_pose_state={"gear_extension":_gear_fraction,"flap_extension":clampf(float(_telemetry.get("flap_extension",flaps)),0,3),
		"roll":controls.x,"pitch":controls.y,"yaw":controls.z,"trim":clampf(float(_telemetry.get("trim",0)),-1,1),
		"access_open":_door_fraction,"propeller_degrees":_p76_propeller_degrees,
		"steering_radians":-float(steering.get("gear_nose",0)),
		"wheel_compressions_by_id":Dictionary(_telemetry.get("wheel_compressions_by_id",{})).duplicate(),"wheel_spin_degrees_by_group":_p76_wheel_spin_degrees.duplicate(),
		"engine_spool":clampf(float(_telemetry.get("engine_spool",engine_spool)),0,1)}
	source076_pose_matrices=SOURCE_POSE076.evaluate(source076_manifest,source076_pose_state)
	for group:String in source076_groups:
		source076_groups[group].transform=Transform3D(source076_pose_matrices[group])*Transform3D(_p76_source_rest_inverse[group])
	_instrument_clock+=elapsed
	if _p76_display_dirty or _instrument_clock>=0.12:
		_instrument_clock=0.0
		_p76_display_dirty=false
		var data:=_telemetry.duplicate()
		data.merge({"piston_engine":false,"gear_extension":_gear_fraction,"flap_extension":source076_pose_state.flap_extension,
			"family":_family,"aircraft_name":str(_profile.get("name","PC-12 NGX")),
			"passenger_capacity":int(_profile.get("passengers",_profile.get("passenger_capacity",6)))},true)
		_display_canvas.update_data(data)
		_display_viewport.render_target_update_mode=SubViewport.UPDATE_ONCE

func update_damage(health:Dictionary)->void:
	super.update_damage(health)
	# PC12 main tyres remain visibly exposed when stowed. Damage still controls
	# their owners; extension alone must not hide source gear or attached wheels.
	for id:String in ["gear_left","gear_right","gear_nose"]:
		if _parts.has(id):_parts[id].visible=float(health.get(id,health.get("gear",1)))>0.02

func update_component_damage(states:Dictionary)->void:
	super.update_component_damage(states)
	for id:String in ["gear_left","gear_right","gear_nose"]:
		if states.has(id) and _parts.has(id):
			var state:Dictionary=states[id]
			_parts[id].visible=not bool(state.get("detached",false)) and float(state.get("health",1))>0.0

func get_geometry_stats()->Dictionary:
	var stats:=super.get_geometry_stats()
	if _p76_is_historical074():return stats
	stats["source076_main_bridge_active"]=source076_main_bridge_active
	stats["source076_main_bridge_status"]=source076_main_bridge_status
	stats["source076_ready"]=source076_ready
	stats["source076_error"]=source076_error
	stats["source076_pose_state"]=source076_pose_state.duplicate(true)
	stats["trim_telemetry_available"]=_telemetry.has("trim")
	stats["wheel_roll_telemetry_available"]=_telemetry.has("wheel_roll_speed_mps")
	return stats

func _p76_is_historical074()->bool:
	return str(get_script().resource_path)=="res://aircraft_visuals/pc12_source074/review_candidate.gd"

# Main calls animate before its slower instrument update. Read the current
# owned vehicle here, without modifying shared Main, backend, contacts or save.
# No reference is retained: rebuilds and detached/traffic actors cannot read a
# stale or different aircraft's simulation. Explicit QA telemetry remains usable.
func _p76_sync_main_vehicle()->void:
	source076_main_bridge_active=false
	source076_main_bridge_status="not_main_host"
	var host:Node=get_parent()
	if host==null or host.get_script()==null or str(host.get_script().resource_path)!="res://main.gd":return
	if host.get("aircraft")!=self:
		source076_main_bridge_status="not_main_aircraft"
		return
	# Menu preview is cosmetic and may still own the previous flight facade.
	# Use Main's preview arguments with clean telemetry, then rebind only once
	# start_flight has configured the current vehicle and marked flight active.
	if not bool(host.get("flying")):
		source076_main_bridge_status="main_menu_preview"
		_telemetry.clear()
		return
	var vehicle:Object=host.get("model")
	if vehicle==null or vehicle.get_script()==null or str(vehicle.get_script().resource_path)!="res://vehicle_facade.gd":
		source076_main_bridge_status="not_vehicle_facade"
		return
	var profile:Variant=vehicle.get("profile")
	if not profile is Dictionary or str(profile.get("id",""))!="pc12_ngx" or str(profile.get("reference_id",""))!="pc12_ngx":
		source076_main_bridge_status="vehicle_identity_mismatch"
		return
	if str(_profile.get("id",""))!="pc12_ngx":
		source076_main_bridge_status="visual_identity_mismatch"
		return
	var data:Dictionary=vehicle.telemetry()
	var local_velocity:Vector3=Basis(vehicle.orientation).inverse()*Vector3(vehicle.velocity)
	data.merge({"trim":float(vehicle.trim),"wheel_roll_speed_mps":-local_velocity.z,
		"engine_on":bool(vehicle.engines_running),"engine_spool":float(vehicle.engine_spool)},true)
	_telemetry.merge(data,true)
	source076_main_bridge_active=true
	source076_main_bridge_status="current_main_vehicle"


func _p76_load_cabin_lighting168(manifest:Dictionary)->String:
	var error:=Portable152.verify_identity(CABIN_LIGHT_PATH168,CABIN_LIGHT_SHA168)
	if not error.is_empty():return "cabin_light_identity:"+error
	var parsed:Variant=JSON.parse_string(FileAccess.get_file_as_string(CABIN_LIGHT_PATH168))
	if not parsed is Dictionary:return "cabin_light_json"
	var descriptor:Dictionary=parsed
	if descriptor.get("schema")!="pc12.source_bound_cabin_lighting168.v1" or int(descriptor.get("stage",0))!=168:return "cabin_light_schema"
	if descriptor.get("source_master",{}).get("sha256")!=manifest.source_blend_sha256:return "cabin_light_master"
	if descriptor.get("runtime_geometry",{}).get("manifest_sha256")!=_p76_digest(MANIFEST_PATH076):return "cabin_light_manifest"
	if descriptor.runtime_geometry.get("interior_glb_sha256")!=manifest.exports.interior.sha256:return "cabin_light_interior"
	if descriptor.get("receive_groups")!=["interior"] or int(descriptor.get("receiver_layer_bit",-1))!=19 or int(descriptor.get("light_cull_mask",0))!=524288:return "cabin_light_receivers"
	if not descriptor.get("lights") is Array or descriptor.lights.size()!=6:return "cabin_light_count"
	var names:Dictionary={}
	for item:Variant in descriptor.lights:
		if not item is Dictionary or item.get("type")!="OmniLight3D":return "cabin_light_type"
		if not SOURCE_POSE076._vector_valid(item.get("position_game_xyz")) or not SOURCE_POSE076._vector_valid(item.get("color_srgb")):return "cabin_light_vector"
		var position:Vector3=SOURCE_POSE076.v3(item.position_game_xyz)
		if absf(position.x)>.22 or position.y<.74 or position.y>.76 or position.z < -1.56 or position.z>1.46:return "cabin_light_bounds"
		for key:String in ["range_m","energy","attenuation","specular","volumetric_fog_energy","indirect_energy"]:
			if not (item.get(key) is float or item.get(key) is int) or not is_finite(float(item[key])):return "cabin_light_numeric"
		if float(item.range_m)<=0.0 or float(item.range_m)>1.35 or float(item.energy)<0.0 or float(item.energy)>.30 or float(item.attenuation)<=0.0 or float(item.attenuation)>1.2:return "cabin_light_strength"
		if item.get("shadow_enabled")!=false or float(item.specular)!=0.0 or float(item.volumetric_fog_energy)!=0.0 or float(item.indirect_energy)!=0.0:return "cabin_light_indirect_presentation"
		for c:float in item.color_srgb:
			if c<0.0 or c>1.0:return "cabin_light_color"
		var id:=str(item.get("id",""))
		if not id.begins_with("NGX168_IndirectCove_") or names.has(id):return "cabin_light_name"
		names[id]=true
	source168_cabin_lighting=descriptor
	return ""

func _build_lights()->void:
	source168_cabin_lights.clear()
	if _p76_is_historical074():return
	# Editable sidecar is bound to the saved source and actual housing surfaces.
	# Six diffuse samples approximate concealed indirect LED strips; no emitter geometry.
	for item:Dictionary in source168_cabin_lighting.lights:
		var light:=OmniLight3D.new()
		light.name=str(item.id)
		light.position=SOURCE_POSE076.v3(item.position_game_xyz)
		light.light_color=Color(float(item.color_srgb[0]),float(item.color_srgb[1]),float(item.color_srgb[2]))
		light.light_energy=float(item.energy)
		light.omni_range=float(item.range_m)
		light.omni_attenuation=float(item.attenuation)
		light.light_specular=float(item.specular)
		light.light_indirect_energy=float(item.indirect_energy)
		light.light_volumetric_fog_energy=float(item.volumetric_fog_energy)
		light.shadow_enabled=bool(item.shadow_enabled)
		light.light_cull_mask=int(source168_cabin_lighting.light_cull_mask)
		light.set_meta("source_lighting_contract168",CABIN_LIGHT_SHA168)
		source076_groups.interior.add_child(light)
		source168_cabin_lights.append(light)
