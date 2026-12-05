extends RefCounted
## Original, read-only visual adapter. No forces, fuel, profiles or mesh envelopes change.
## +Z is downstream. Dimensions fit the admitted authored nozzle bores, not OEM CAD.
const PLUME_SHADER=preload("fighter_exhaust.gdshader")
var _emitters:Array[Dictionary]=[]
var _quality:=1
var _clock:=0.0
var _aircraft:Node3D
var _reference:=""

static func nozzle_specs(reference:String)->Array[Dictionary]:
	match reference:
		"f16c":return [{"engine":0,"exit":Vector3(0,0,6.545),"bore":Vector2(.396,.396),"length":3.5}]
		"f35a":return [{"engine":0,"exit":Vector3(0,0,7.235),"bore":Vector2(.530,.530),"length":4.6}]
		"f22a":return [{"engine":0,"exit":Vector3(0,0,1.475),"bore":Vector2(.682,.188),"length":4.0,"parent":"PitchVectoringNozzle"},{"engine":1,"exit":Vector3(0,0,1.475),"bore":Vector2(.682,.188),"length":4.0,"parent":"PitchVectoringNozzle"}]
		"su27s":return [{"engine":0,"exit":Vector3(-1.55,-.48,9.005),"bore":Vector2(.486,.486),"length":4.2},{"engine":1,"exit":Vector3(1.55,-.48,9.005),"bore":Vector2(.486,.486),"length":4.2}]
		"rafale_c":return [{"engine":0,"exit":Vector3(-.63,-.12,6.885),"bore":Vector2(.432,.432),"length":3.2},{"engine":1,"exit":Vector3(.63,-.12,6.885),"bore":Vector2(.432,.432),"length":3.2}]
	return []

func configure(aircraft:Node3D,profile:Dictionary,quality:int=1)->void:
	clear()
	_aircraft=aircraft;_reference=str(profile.get("reference_id",""));_quality=clampi(quality,0,2);_clock=0.0
	if str(profile.get("family",""))!="fighter":return
	var parts:Variant=aircraft.get("_parts")
	if not parts is Dictionary:return
	for spec:Dictionary in nozzle_specs(_reference):
		var component:Node3D=parts.get("engine_%d"%int(spec.engine))
		if not is_instance_valid(component):continue
		var parent:Node3D=component.get_node_or_null(str(spec.parent)) if spec.has("parent") else component
		if not is_instance_valid(parent):continue # Never float a vectoring flame at a guessed hinge.
		var root:=Node3D.new();root.name="LiveFighterExhaust";root.position=spec.exit;parent.add_child(root)
		root.set_meta("visual_effect_only",true);root.set_meta("engine_index",int(spec.engine))
		var plume:=MeshInstance3D.new();plume.name="AfterburnerPlume";root.add_child(plume)
		var glow:=MeshInstance3D.new();glow.name="RecessedCombustorGlow";root.add_child(glow)
		for mesh:MeshInstance3D in [plume,glow]:
			mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			mesh.gi_mode=GeometryInstance3D.GI_MODE_DISABLED
			mesh.ignore_occlusion_culling=false
			var material:=ShaderMaterial.new();material.shader=PLUME_SHADER;mesh.material_override=material
			material.set_shader_parameter("engine_phase",float(spec.engine)*2.17)
			material.set_shader_parameter("is_glow",mesh==glow)
			material.set_shader_parameter("rectangular",_reference=="f22a")
		glow.mesh=_glow_mesh();glow.position.z=-.08;glow.scale=Vector3(spec.bore.x,spec.bore.y,1)
		var emitter:Dictionary={"engine":int(spec.engine),"root":root,"plume":plume,"glow":glow,"spec":spec,"power":0.0,"state":{}}
		_emitters.append(emitter)
	set_quality(_quality)

func clear()->void:
	for item:Dictionary in _emitters:
		if is_instance_valid(item.root):
			item.root.get_parent().remove_child(item.root);item.root.free()
	_emitters.clear();_aircraft=null

func set_quality(value:int)->void:
	var next:=clampi(value,0,2)
	var changed:=next!=_quality
	_quality=next
	for item:Dictionary in _emitters:
		if changed or item.plume.mesh==null:item.plume.mesh=_plume_mesh(2 if _quality==0 else 3)
		item.plume.material_override.set_shader_parameter("detail",0.0 if _quality==0 else 1.0)

static func engine_state(backend:RefCounted,index:int)->Dictionary:
	var dark:Dictionary={"running":false,"spool":0.0,"output":0.0,"afterburner":0.0,"health":0.0}
	if backend==null:return dark
	var profile:Dictionary=backend.get("profile")
	if str(profile.get("family",""))!="fighter" or not profile.has("afterburner_thrust_n"):return dark
	var spools:Array=backend.get("engine_spools");var enabled:Array=backend.get("engine_enabled");var health:Array=backend.get("engine_health")
	if index<0 or index>=spools.size() or index>=enabled.size() or index>=health.size():return dark
	var spool:=clampf(float(spools[index]),0,1)
	var component_health:Dictionary=backend.get("component_health")
	var effective_health:=clampf(float(health[index]),0,1)*clampf(float(component_health.get("engine",0)),0,1)
	var running:=bool(backend.get("engines_running")) and bool(enabled[index]) and float(backend.get("fuel"))>0 and float(health[index])>.01 and effective_health>.00001 and not bool(backend.get("crashed"))
	# Same normalized useful-output expression as jet_backend._update_engines.
	# afterburner is the authoritative backend command, not a UI throttle guess.
	var useful:=maxf(0.0,(spool-.13)/.87)
	var output:=useful*useful*effective_health if running else 0.0
	var commanded:=clampf(float(backend.get("afterburner")),0,1)
	return {"running":running,"spool":spool,"output":output,"afterburner":commanded*output,"health":effective_health}

func update(dt:float,backend:RefCounted)->void:
	_clock+=clampf(dt,0,.25)
	var exterior:=is_instance_valid(_aircraft) and str(_aircraft.get("_mode"))=="exterior"
	for item:Dictionary in _emitters:
		var state:=engine_state(backend,int(item.engine));item.state=state
		var target:float=state.afterburner
		# Short visual ignition/cutoff fade; combustion loss extinguishes immediately.
		item.power=lerpf(float(item.power),target,1.0-exp(-maxf(0,dt)/(.10 if target>float(item.power) else .045))) if state.running else 0.0
		var power:float=item.power
		item.root.visible=exterior and state.running
		item.plume.visible=power>.002
		item.glow.visible=state.output>.0001
		item.plume.scale=Vector3(item.spec.bore.x,item.spec.bore.y,float(item.spec.length)*(.24+.76*sqrt(power)))
		item.plume.material_override.set_shader_parameter("power",power)
		item.plume.material_override.set_shader_parameter("effect_time",_clock)
		# Dry power only illuminates the recessed nozzle interior, never a long flame.
		item.glow.material_override.set_shader_parameter("power",(.012+.058*state.output)+power*.90 if state.running else 0.0)
		item.glow.material_override.set_shader_parameter("effect_time",_clock)

func inspect()->Dictionary:
	var states:Array=[]
	for item:Dictionary in _emitters:
		states.append({"engine":item.engine,"state":item.state.duplicate(true),"power":item.power,"visible":item.root.is_visible_in_tree(),"plume_visible":item.plume.visible and item.root.is_visible_in_tree(),"anchor_local":item.root.position,"anchor_world":item.root.global_position,"direction_world":item.root.global_basis.z.normalized(),"bore":item.spec.bore,"plume_length_m":item.plume.scale.z,"parent":str(item.root.get_parent().get_path())})
	return {"reference_id":_reference,"quality":_quality,"engine_count":_emitters.size(),"emitters":states,"max_draw_calls":_emitters.size()*2,"max_triangles":_emitters.size()*(6 if _quality>0 else 4)+_emitters.size()*2,"particles":0,"lights":0,"textures":0,"depth_or_screen_reads":0}

static func _plume_mesh(planes:int)->ArrayMesh:
	var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in planes:
		var angle:=PI*float(i)/float(planes)
		var axis:=Vector3(cos(angle),sin(angle),0)
		_quad(st,[-axis,axis,axis+Vector3.BACK,-axis+Vector3.BACK],[Vector2(0,0),Vector2(0,1),Vector2(1,1),Vector2(1,0)])
	st.index();return st.commit()
static func _glow_mesh()->ArrayMesh:
	var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_quad(st,[Vector3(-1,-1,0),Vector3(1,-1,0),Vector3(1,1,0),Vector3(-1,1,0)],[Vector2(0,0),Vector2(1,0),Vector2(1,1),Vector2(0,1)])
	st.index();return st.commit()
static func _quad(st:SurfaceTool,v:Array,uv:Array)->void:
	for i in [0,2,1,0,3,2]:st.set_uv(uv[i]);st.add_vertex(v[i])
