extends "res://aircraft_visuals/single_engine_airframe.gd"
## Cessna172S Skyhawk: independent high-wing piston trainer geometry.
## OEM envelope exact to published rounding; local cross sections/axles/eye authored.
const SOURCE="https://cessna.txtav.com/-/media/cessna/files/product-cards/piston/skyhawk_product_card.ashx"
static func profile_overrides(_reference_id:String="c172s")->Dictionary:
	var c:={"reference_id":"c172s","length":8.28,"wingspan":11.0,"height":2.72,"horizontal_tail_span_m":3.4544,"fuselage_radius":0.57,"gear_height":1.23095,"gear_track":1.28,"gear_main_z":-1.529,"gear_nose_z":-3.18,"fixed_gear":true,"engine_count":1,"engine_positions":[Vector3(0,0.02,-3.43)],"propeller_blades":2,"propeller_diameter":1.9304,"propeller_radius":0.9652,"prop_rpm":2700.0,"shaft_power_w":134226.0,"fuel_capacity_kg":144.0,"wing_area":16.17,"wing_y":1.00,"wing_z":-1.62,"cockpit_eye":Vector3(-0.24,0.68,-1.88),"flap_angle_degrees":[0.0,10.0,20.0,30.0],"flap_markings_degrees":[0,10,20,30],"floatplane":false,"vtol":false,"cargo_access":{"kind":"cabin_door","side":"left","has_rear_ramp":false,"supports_airdrop":false},"personnel_access":{"kind":"cabin_door","side":"both"},"authored_shape_approximation":true,"nominal_cg_geometry":Vector3(0,-0.04,-1.8124),"nominal_cg_basis":"POH normal-category envelope; nominal44in aft firewall; firewall fitted1.21m aftnose from illustration, approximately±0.04m","owns_navigation_lights":true,"cabin_inner_width":1.0,"cabin_inner_height":1.2,"source_urls":[SOURCE],"geometry_station_basis":"OEM photographs with authored local stations; axle stations and pilot eye remain estimates; tailspan3.4544m and wheelbase1.651m from172S NAVIII POH"}
	c.collision_components=[{"id":"fuselage","group":"fuselage","shape":"capsule","a":Vector3(0,0.17,-2.30),"b":Vector3(0,0.24,0.0),"radius":0.48,"role":"body"},{"id":"fuselage","group":"fuselage","shape":"capsule","a":Vector3(0,0.24,0.0),"b":Vector3(0,0.28,3.85),"radius":0.20,"role":"body"},{"id":"engine_0","group":"engine","shape":"capsule","a":Vector3(0,0.02,-3.75),"b":Vector3(0,0.04,-2.48),"radius":0.36,"role":"body"},{"id":"tail_vertical","group":"control","shape":"capsule","a":Vector3(0,0.42,2.55),"b":Vector3(0,1.38905,3.75),"radius":0.10,"role":"body"},{"id":"tail_horizontal","group":"control","shape":"capsule","a":Vector3(-1.6272,0.35,3.10),"b":Vector3(1.6272,0.35,3.10),"radius":0.10,"role":"body"}]
	for side in [-1.0,1.0]:
		c.collision_components.append({"id":"wing_left" if side<0 else "wing_right","group":"wing","shape":"capsule","a":Vector3(side*0.45,1.0,-1.62),"b":Vector3(side*5.40,1.17,-1.60),"radius":0.10,"role":"body"})
		c.collision_components.append({"id":"gear_left" if side<0 else "gear_right","group":"gear","shape":"sphere","center":Vector3(side*c.gear_track,-c.gear_height+0.24,c.gear_main_z),"radius":0.24,"role":"wheel"})
	c.collision_components.append({"id":"gear_nose","group":"gear","shape":"sphere","center":Vector3(0,-c.gear_height+0.20,c.gear_nose_z),"radius":0.20,"role":"wheel"})
	c.nominal_cg=c.nominal_cg_geometry
	c.propeller_positions=[Vector3(0,0.02,-3.84)]
	c.wheel_support_points=[]
	for side in [-1.0,1.0]:c.wheel_support_points.append({"id":"gear_left" if side<0 else "gear_right","position":Vector3(side*c.gear_track,-c.gear_height,c.gear_main_z),"braked":true,"steering":false})
	c.wheel_support_points.append({"id":"gear_nose","position":Vector3(0,-c.gear_height,c.gear_nose_z),"braked":false,"steering":true,"max_steer_angle":0.50})
	return c
static func geometry_contract(_profile:Dictionary)->Dictionary:return profile_overrides()
func aircraft_spec()->Dictionary:
	return {"contract":profile_overrides(),"cross_section_exponent":0.78,"stations":[Vector4(-3.80,0.37,0.32,0.02),Vector4(-3.70,0.47,0.34,0.02),Vector4(-2.97,0.50,0.36,0.04),Vector4(-2.67,0.52,0.41,0.08),Vector4(-1.99,0.55,0.67,0.30),Vector4(-0.87,0.57,0.64,0.29),Vector4(0.25,0.46,0.46,0.18),Vector4(1.5,0.28,0.26,0.22),Vector4(3.3,0.13,0.13,0.28),Vector4(4.14,0.015,0.035,0.29)],"engine_end":-2.93,"stripe_y":0.03,"header_z":-1.99,"windshield_start":-2.67,"windshield_sill_y":0.38,"center_post":false,"features":[{"kind":"windscreen","z0":-2.67,"z1":-1.97,"y0":0.38,"y1":0.86},{"kind":"door","z0":-1.95,"z1":-0.91,"y0":-0.29,"y1":0.84,"side":-1,"hinge":"front","glazed":true},{"kind":"door","z0":-1.95,"z1":-0.91,"y0":-0.29,"y1":0.84,"side":1,"hinge":"front","glazed":true},{"kind":"window","z0":-0.80,"z1":-0.16,"y0":0.30,"y1":0.68},{"kind":"windscreen","z0":-0.15,"z1":0.21,"y0":0.49,"y1":0.72}],"wing_chord":1.67,"wing_sweep":0.02,"wing_taper":0.65,"wing_rise":0.17,"fin":[Vector3(0,0.34,1.86),Vector3(0,0.64,2.83),Vector3(0,1.48905,3.35),Vector3(0,1.48905,3.70),Vector3(0,0.31,4.11)],"fin_thickness":0.055,"tail_z":3.12,"tail_y":0.36,"tail_chord":0.83,"tail_sweep":0.04,"prop_y":0.02,"prop_z":-3.84,"spinner_z":-3.985,"spinner_length":0.31,"spinner_diameter":0.32,"main_wheel_radius":0.24,"nose_wheel_radius":0.20,"panel_z":-2.51,"panel_y":0.29,"panel_width":0.98,"floor_y":-0.31,"floor_z0":-2.63,"floor_z1":0.52,"floor_width":0.95,"seat_rows":[-0.77],"seat_x":0.24,"seat_width":0.42,"cabin_entry_z":-1.13,"personnel_z":-1.43,"cargo_z":-1.43}

# Stage167: saved editable master is the geometry/UV/material authority.
# Runtime binds shared source-declared textures and existing live instrument planes;
# it does not reproject imported UVs or rebuild imported meshes.
const MASTER_MANIFEST_PATH:="res://assets/original/c172s_master066/manifest.json"
const MASTER_SCENES:Dictionary={
	"fuselage":preload("res://assets/original/c172s_master066/c172s_fuselage066.glb"),
	"glazing":preload("res://assets/original/c172s_master066/c172s_glazing066.glb"),
	"interior":preload("res://assets/original/c172s_master066/c172s_interior066.glb"),
	"left_door":preload("res://assets/original/c172s_master066/c172s_left_door066.glb"),
	"right_door":preload("res://assets/original/c172s_master066/c172s_right_door066.glb"),
	"cockpit":preload("res://assets/original/c172s_master066/c172s_cockpit066.glb"),
	"cowling":preload("res://assets/original/c172s_master066/c172s_cowling066.glb"),
	"port_strut":preload("res://assets/original/c172s_master066/c172s_port_strut066.glb"),
	"starboard_strut":preload("res://assets/original/c172s_master066/c172s_starboard_strut066.glb"),
	"cockpit_hardware":preload("res://assets/original/c172s_master066/c172s_cockpit_hardware066.glb"),
	"cabin_furniture":preload("res://assets/original/c172s_master066/c172s_cabin_furniture066.glb"),
	"yoke_left":preload("res://assets/original/c172s_master066/c172s_yoke_left066.glb"),
	"yoke_right":preload("res://assets/original/c172s_master066/c172s_yoke_right066.glb"),
	"wing_left":preload("res://assets/original/c172s_master066/c172s_wing_left066.glb"),
	"wing_right":preload("res://assets/original/c172s_master066/c172s_wing_right066.glb"),
	"flap_left":preload("res://assets/original/c172s_master066/c172s_flap_left066.glb"),
	"flap_right":preload("res://assets/original/c172s_master066/c172s_flap_right066.glb"),
	"tail_horizontal":preload("res://assets/original/c172s_master066/c172s_tail_horizontal066.glb"),
	"tail_vertical":preload("res://assets/original/c172s_master066/c172s_tail_vertical066.glb"),
	"gear_left":preload("res://assets/original/c172s_master066/c172s_gear_left066.glb"),
	"gear_right":preload("res://assets/original/c172s_master066/c172s_gear_right066.glb"),
	"gear_nose_static":preload("res://assets/original/c172s_master066/c172s_gear_nose_static066.glb"),
	"gear_nose_steer":preload("res://assets/original/c172s_master066/c172s_gear_nose_steer066.glb"),
	"propeller":preload("res://assets/original/c172s_master066/c172s_propeller066.glb"),
	"spinner":preload("res://assets/original/c172s_master066/c172s_spinner066.glb"),
	"engine_details":preload("res://assets/original/c172s_master066/c172s_engine_details066.glb"),
	"aileron_left":preload("res://assets/original/c172s_master066/c172s_aileron_left066.glb"),
	"aileron_right":preload("res://assets/original/c172s_master066/c172s_aileron_right066.glb"),
	"elevator_left":preload("res://assets/original/c172s_master066/c172s_elevator_left066.glb"),
	"elevator_right":preload("res://assets/original/c172s_master066/c172s_elevator_right066.glb"),
	"rudder":preload("res://assets/original/c172s_master066/c172s_rudder066.glb"),
}
var _master_manifest:Dictionary={}
var _source_materials:Dictionary={}
var _primary_controls:Dictionary={}
var _standby_viewport167:SubViewport
var _standby_canvas167:Node2D
var _standby_clock167:float=0.0
var _gear_morphs167:Array[Dictionary]=[]
var gear_visual_range_exceeded167:bool=false
func build(profile:Dictionary)->void:
	_primary_controls.clear();_gear_morphs167.clear();gear_visual_range_exceeded167=false
	_standby_viewport167=null;_standby_canvas167=null;_standby_clock167=0.0
	super.build(profile)
func _v3(values:Array)->Vector3:return Vector3(float(values[0]),float(values[1]),float(values[2]))
func _linear_color(values:Array)->Color:return Color(float(values[0]),float(values[1]),float(values[2]),float(values[3]) if values.size()>3 else 1.0).linear_to_srgb()
func _make_materials(_accent:Color)->void:
	# Every mesh now has a source-owned recipe. Do not allocate unused legacy
	# procedural materials during rebuilds; retain aliases for inspection helpers.
	_materials.clear();_civil_finish.clear()
	_master_manifest=JSON.parse_string(FileAccess.get_file_as_string(MASTER_MANIFEST_PATH))
	assert(_master_manifest.get("schema","")=="c172_master_runtime.v1","C172 source manifest invalid")
	# Keep source materials alive across a same-instance rebuild until old
	# queued visual nodes are released; avoid stale renderer material RIDs.
	for role:String in _master_manifest.materials:
		var r:Dictionary=_master_manifest.materials[role];var m:StandardMaterial3D
		if _source_materials.has(role):m=_source_materials[role]
		else:m=StandardMaterial3D.new()
		m.resource_name=role;m.albedo_texture=null;m.normal_texture=null;m.normal_enabled=false;m.roughness_texture=null;m.metallic_texture=null;m.ao_texture=null
		assert(r.get("color_space","")=="linear")
		m.albedo_color=_linear_color(r.color_rgba);m.roughness=float(r.roughness);m.metallic=float(r.metallic);m.normal_scale=float(r.normal_scale)
		m.cull_mode=BaseMaterial3D.CULL_DISABLED if bool(r.double_sided) else BaseMaterial3D.CULL_BACK
		m.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA if bool(r.transparent) else BaseMaterial3D.TRANSPARENCY_DISABLED
		m.clearcoat_enabled=float(r.get("clearcoat",0))>0;m.clearcoat=float(r.get("clearcoat",0));m.clearcoat_roughness=float(r.get("clearcoat_roughness",.03))
		var emission:=_linear_color(r.get("emission_rgba",[0,0,0,1]));m.emission_enabled=float(r.get("emission_energy",0))>0 and maxf(emission.r,maxf(emission.g,emission.b))>0;m.emission=emission;m.emission_energy_multiplier=float(r.get("emission_energy",0))
		if r.has("albedo_texture"):m.albedo_texture=load(str(r.albedo_texture))
		if r.has("normal_texture"):
			m.normal_texture=load(str(r.normal_texture));m.normal_enabled=true;m.normal_scale=float(r.normal_scale)
		if r.has("orm_texture"):
			var orm:Texture2D=load(str(r.orm_texture));m.roughness_texture=orm;m.roughness_texture_channel=BaseMaterial3D.TEXTURE_CHANNEL_GREEN;m.metallic_texture=orm;m.metallic_texture_channel=BaseMaterial3D.TEXTURE_CHANNEL_BLUE;m.ao_texture=orm;m.ao_texture_channel=BaseMaterial3D.TEXTURE_CHANNEL_RED;m.ao_enabled=false
		m.shading_mode=BaseMaterial3D.SHADING_MODE_PER_PIXEL;m.uv1_scale=Vector3.ONE;m.uv1_offset=Vector3.ZERO
		m.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC;m.texture_repeat=bool(r.get("texture_repeat",true));m.uv1_triplanar=false;m.uv1_world_triplanar=false
		m.set_meta("source_material_role",role);m.set_meta("source_material_recipe",r);_source_materials[role]=m
	for pair in [["paint","C172_FuselagePaint"],["glass","C172_Glass"],["floor","C172_Floor"],["panel","C172_Panel"],["dark","C172_LowerTrim"],["rubber","C172_Tire"],["seat","C172_Liner"],["metal","C172_Hub"]]:_materials[pair[0]]=_source_materials[pair[1]]
func _attach_blender(group:String,parent:Node3D,offset:=Vector3.ZERO)->Node3D:
	var instance:=MASTER_SCENES[group].instantiate() as Node3D;instance.name="Source_"+group;instance.position=offset;parent.add_child(instance);instance.set_meta("source_export_group",group)
	var nodes:Array[Node]=[instance]
	while not nodes.is_empty():
		var node:Node=nodes.pop_back()
		for child in node.get_children():nodes.append(child)
		if not node is MeshInstance3D:continue
		# Source exports already batch each group by material. Bind per surface so
		# the shared procedural mesh/tangent rebuild leaves this imported ArrayMesh
		# intact, including its generated LOD indices and shadow mesh. Source TBN
		# is independently validated before admission; it is not reprojected here.
		for surface in node.mesh.get_surface_count():
			var source:Material=node.mesh.surface_get_material(surface);assert(source!=null)
			var role:=source.resource_name;assert(_source_materials.has(role),"Unknown source material role "+role)
			node.set_surface_override_material(surface,_source_materials[role])
		node.set_meta("source_export_group",group);node.set_meta("source_attributes_preserved",true)
		var rig:Dictionary=_master_manifest.gear_compression167
		if Dictionary(rig.groups).has(group):
			var shape_index:int=node.find_blend_shape_by_name(str(rig.shape_key))
			assert(shape_index>=0,"Missing source compression shape "+group)
			_gear_morphs167.append({"node":node,"shape_index":shape_index,"gear_id":str(rig.groups[group]),"group":group})
			node.set_meta("source_compression_shape167",str(rig.shape_key))
	return instance
func _build_shell()->void:
	var body:=_component("fuselage");_component("engine_0");_glazing.reparent(body);_interior.reparent(body)
	_attach_blender("fuselage",body);_attach_blender("glazing",_glazing);_attach_blender("interior",_interior)
func _build_powerplant()->void:
	var engine:Node3D=_parts.engine_0;_attach_blender("cowling",engine)
	var prop:=Node3D.new();prop.name="SingleEnginePropeller";prop.position=Vector3(0,spec.prop_y,spec.prop_z);engine.add_child(prop);_propellers.append(prop);_attach_blender("propeller",prop,-prop.position);_attach_blender("spinner",engine)
func _build_wings_tail()->void:
	for side in [-1.0,1.0]:
		var suffix:String="left" if side<0 else "right";var wing:=_component("wing_"+suffix);_attach_blender("wing_"+suffix,wing);_attach_blender("port_strut" if side<0 else "starboard_strut",wing)
		var a:=Vector3(side*1.21516,1.0272,-.8152);var b:=Vector3(side*3.4596,1.102,-.8271822);var flap:=Node3D.new();flap.name="SourceClosedTrailingFlap";flap.position=(a+b)*.5;wing.add_child(flap);_flaps.append(flap);flap.set_meta("hinge_axis",(b-a).normalized()*side);flap.set_meta("source_hinge_endpoints",[a,b]);_attach_blender("flap_"+suffix,flap,-flap.position)
	for key in ["tail_horizontal","tail_vertical"]:_attach_blender(key,_component(key))
	for r:Dictionary in _master_manifest.primary_controls:
		var key:String=r.export;var parent:Node3D=_parts["wing_left" if key.ends_with("left") else "wing_right"] if key.begins_with("aileron") else _parts.tail_horizontal if key.begins_with("elevator") else _parts.tail_vertical
		var node:=Node3D.new();node.name="SourcePrimary_"+key;node.position=_v3(r.pivot_game_xyz);parent.add_child(node);node.set_meta("source_control",r);node.set_meta("hinge_axis",_v3(r.hinge_axis_game_xyz));_primary_controls[key]=node;_attach_blender(key,node,-node.position)
func _build_landing_gear()->void:
	for i in 3:
		var key:String="gear_left" if i==0 else "gear_right" if i==1 else "gear_nose";var part:=_component(key);var node:=Node3D.new();node.name="SourceUndercarriage";part.add_child(node);_gear.append(node)
		if i<2:node.position=Vector3(-.36 if i==0 else .36,-.32,-1.679);_attach_blender(key,node,-node.position)
		else:node.position=Vector3(0,-1.03095,-3.18);_attach_blender("gear_nose_static",part);_attach_blender("gear_nose_steer",node,-node.position)
		node.set_meta("gear_origin",node.position)
func _build_opening_doors()->void:
	for f:Dictionary in spec.features:
		if f.kind!="door":continue
		var side:float=f.side;var hinge:=Vector3(_side_x(f.y1,f.z0)*side,f.y1,f.z0);var door:=Node3D.new();door.name="SourceCabinDoorPort" if side<0 else "SourceCabinDoorStarboard";door.position=hinge;door.set_meta("hinge_kind",f.hinge);door.set_meta("side",side);_parts.fuselage.add_child(door);doors.append(door);_attach_blender("left_door" if side<0 else "right_door",door,-hinge)
func _civil_add_details()->void:_attach_blender("engine_details",_parts.engine_0)
func _build_specific_cockpit()->void:
	_attach_blender("cockpit",_interior);_attach_blender("cockpit_hardware",_interior)
	var y:float=spec.panel_y
	_display_viewport=SubViewport.new();_display_viewport.name="SingleEngineLiveAvionics";_display_viewport.size=Vector2i(1536,512);_display_viewport.disable_3d=true;_display_viewport.render_target_update_mode=SubViewport.UPDATE_ONCE;_interior.add_child(_display_viewport)
	_display_canvas=preload("res://aircraft_visuals/single_engine_instruments.gd").new();_display_viewport.add_child(_display_canvas)
	for index in 2:
		var layout:Dictionary=_master_manifest.live_displays167[index]
		var screen:=MeshInstance3D.new();screen.name=str(layout.name);screen_count+=1;var quad:=QuadMesh.new();quad.size=Vector2(float(layout.active_size_m[0]),float(layout.active_size_m[1]));screen.mesh=quad;screen.position=_v3(layout.center_game_xyz)
		var mat:=StandardMaterial3D.new();mat.albedo_texture=_display_viewport.get_texture();mat.uv1_scale=Vector3(1.0/3,1,1);mat.uv1_offset=Vector3(float(index)/3,0,0);mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED;screen.material_override=mat;screen.set_meta("runtime_only_geometry","live_display");_interior.add_child(screen)
	_bind_standby167()
	for side in [-1.0,1.0]:
		var yoke:=Node3D.new();yoke.name="SourceYokePort" if side<0 else "SourceYokeStarboard";yoke.position=Vector3(side*.25,y-.13,_eye.z-.28);_interior.add_child(yoke);yokes.append(yoke);_attach_blender("yoke_left" if side<0 else "yoke_right",yoke,-yoke.position)
func _bind_standby167()->void:
	# Source face, source UVs and unique material role remain authoritative.
	# This explicit display override carries existing game telemetry only.
	var binding:Dictionary=_master_manifest.runtime_binding167.standby_display
	var role:String=str(binding.material_role)
	assert(role=="C172167_GI275Unlit" and _source_materials.has(role))
	_standby_viewport167=SubViewport.new();_standby_viewport167.name="C172StandbyTelemetry167";_standby_viewport167.size=Vector2i(512,512);_standby_viewport167.disable_3d=true;_standby_viewport167.render_target_update_mode=SubViewport.UPDATE_ONCE;_interior.add_child(_standby_viewport167)
	_standby_canvas167=preload("res://aircraft_visuals/c172_standby167.gd").new();_standby_viewport167.add_child(_standby_canvas167)
	var mat:StandardMaterial3D=_source_materials[role]
	mat.albedo_color=Color.WHITE;mat.albedo_texture=_standby_viewport167.get_texture();mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED;mat.texture_repeat=false
	mat.set_meta("explicit_live_display_override167",binding);mat.set_meta("telemetry_source","existing game telemetry; no independent sensor or vendor software")
	screen_count+=1
func _build_specific_cabin()->void:_attach_blender("cabin_furniture",_interior)
func animate(dt:float,engine_spool:float,gear_down:bool,flaps:int,nacelle:float=0.0)->void:
	super.animate(dt,engine_spool,gear_down,flaps,nacelle)
	var source_rig:Dictionary=_master_manifest.gear_compression167
	var max_travel:float=float(source_rig.max_visual_compression_m)
	var compressions:Dictionary=_telemetry.get("wheel_compressions_by_id",{})
	gear_visual_range_exceeded167=false
	for row:Dictionary in _gear_morphs167:
		var raw:float=maxf(0.0,float(compressions.get(row.gear_id,0.0)))
		gear_visual_range_exceeded167=gear_visual_range_exceeded167 or raw>max_travel+0.000001
		var weight:float=clampf(raw/max_travel,0.0,1.0)
		var node:MeshInstance3D=row.node
		node.set_blend_shape_value(int(row.shape_index),weight)
		node.set_meta("actual_compression_m167",minf(raw,max_travel))
		node.set_meta("unclamped_input_compression_m167",raw)
	_standby_clock167+=dt
	if _standby_clock167>=0.12 and is_instance_valid(_standby_canvas167):
		_standby_clock167=0.0
		_standby_canvas167.update_data(_telemetry)
		_standby_viewport167.render_target_update_mode=SubViewport.UPDATE_ONCE
	var controls:Vector3=_telemetry.get("control_surfaces",Vector3.ZERO);controls=controls.clamp(Vector3(-1,-1,-1),Vector3.ONE)
	for key:String in _primary_controls:
		var node:Node3D=_primary_controls[key];var r:Dictionary=node.get_meta("source_control");var angle:=0.0
		if key=="aileron_left":angle=controls.x*(float(r.angles_degrees.down) if controls.x>=0 else float(r.angles_degrees.up))
		elif key=="aileron_right":angle=-controls.x*(float(r.angles_degrees.up) if controls.x>=0 else float(r.angles_degrees.down))
		elif key.begins_with("elevator"):angle=-controls.y*(float(r.angles_degrees.up) if controls.y>=0 else float(r.angles_degrees.down))
		else:angle=controls.z*(float(r.angles_degrees.right) if controls.z>=0 else float(r.angles_degrees.left))
		node.basis=Basis(_v3(r.hinge_axis_game_xyz),deg_to_rad(angle));node.set_meta("actual_control_angle_degrees",angle)
