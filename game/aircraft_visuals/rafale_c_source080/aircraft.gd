extends "res://aircraft_visuals/fighter_source080/aircraft.gd"
const CONTRACT080=preload("res://aircraft_visuals/rafale_c_source080/contract.gd")
const IDENTITY080=preload("res://aircraft_visuals/rafale_c_source080/identity.gd")
var _canards:Array[Node3D]=[]
var _elevons:Array[Node3D]=[]
var _rudder:Node3D
var _screen_nodes:Array[MeshInstance3D]=[]
static func geometry_contract(profile:Dictionary)->Dictionary:return CONTRACT080.geometry_contract(profile)
static func collision_shapes()->Array[Dictionary]:return CONTRACT080.collision_shapes()
func source_configuration080()->Dictionary:
 return {"aircraft_id":"rafale_c","directory":"res://assets/original/rafale_c_master080/","identity":IDENTITY080.DATA,"contract":CONTRACT080.geometry_contract({}),"components":["fuselage","engine_0","engine_1","wing_left","wing_right","canard_left","canard_right","tail_vertical","gear_left","gear_right","gear_nose"]}
func _after_build_source080()->void:
 _canards.clear();_elevons.clear()
 for side:String in ["left","right"]:
  var node:Node3D=source080_groups["canard_"+side];node.name="PitchRollHinge";node.set_meta("roll_sign",1.0 if side=="left"else -1.0);_canards.append(node)
  for i in 2:_elevons.append(source080_groups["elevon_"+side+"_"+str(i)])
 _rudder=source080_groups.rudder
func _build_displays080()->void:
 _screen_nodes.clear();_display_viewport=SubViewport.new();_display_viewport.name="RafaleLiveAvionics";_display_viewport.size=Vector2i(1536,512);_display_viewport.disable_3d=true;_display_viewport.render_target_update_mode=SubViewport.UPDATE_ONCE;_interior.add_child(_display_viewport)
 _display_canvas=preload("res://aircraft_visuals/family_instrument_display.gd").new();_display_viewport.add_child(_display_canvas)
 for record:Dictionary in source080_manifest.live_displays:
  var screen:=MeshInstance3D.new();screen.name=record.name;var quad:=QuadMesh.new();quad.size=Vector2(record.size_m[0],record.size_m[1]);screen.mesh=quad;screen.position=MANIFEST080.v3(record.position_game_xyz)
  var material:=StandardMaterial3D.new();material.albedo_texture=_display_viewport.get_texture();material.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED;material.uv1_scale=MANIFEST080.v3(record.uv_scale);material.uv1_offset=MANIFEST080.v3(record.uv_offset);screen.material_override=material;screen.set_meta("runtime_only_geometry","live_display");_interior.add_child(screen);_screen_nodes.append(screen)
func _animate_source080(_dt:float,spool:float,_gear_down:bool,flaps:int,_nacelle:float)->void:
 var c:Vector3=_telemetry.get("control_surfaces",Vector3.ZERO);var extension:float=float(_telemetry.get("flap_extension",float(flaps)))
 # Family's physical component roots retain their original translation. The
 # saved mesh child folds into the bay instead of passing through the roof.
 # At full extension this transform is exactly identity, preserving contacts.
 var retracted:float=1.0-clampf(_gear_fraction,0.0,1.0)
 for gear:Dictionary in source080_manifest.gear:
  var fold:Dictionary=gear.visual_retraction
  var owner:Node3D=source080_groups[str(gear.id)]
  owner.position=-Vector3.UP*float(fold.cancel_parent_translation_m)*retracted
  owner.basis=Basis(MANIFEST080.v3(fold.axis_game_xyz),float(fold.angle_retracted_rad)*retracted)
 for record:Dictionary in source080_manifest.primary_controls:
  var node:Node3D=source080_groups[str(record.group)];var kind:String=record.kind
  if kind in ["canard","elevon"]:node.basis=Basis(MANIFEST080.v3(record.axis_game_xyz),c.y*float(record.get("pitch_gain",0))+c.x*float(record.get("roll_gain",0))+extension*float(record.get("flap_gain",0)))
  elif kind=="rudder":node.rotation.y=c.z*float(record.yaw_gain)
 if is_instance_valid(_stick):_stick.rotation=Vector3(c.y*.22,0,-c.x*.25)
 if is_instance_valid(_collective):_collective.rotation.x=-float(_telemetry.get("collective",0))*.50;_collective.position.z=-4.43+float(_telemetry.get("throttle",spool))*.24
func cockpit_transform()->Transform3D:return Transform3D(Basis.from_euler(Vector3(-.20,0,0)),_eye)
func cabin_bounds()->AABB:return AABB(_eye-Vector3(.08,.04,.08),Vector3(.16,.08,.16))
func cabin_entry()->Vector3:return _eye
func door_exit()->Vector3:return Vector3(-1.65,0,-3.92)
func update_damage(health:Dictionary)->void:
 super.update_damage(health)
 for key:String in ["canard_left","canard_right"]:
  if _parts.has(key):_parts[key].visible=float(health.get(key,health.get("control",1.0)))>.02
