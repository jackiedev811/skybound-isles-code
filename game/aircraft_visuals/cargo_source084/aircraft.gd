extends "res://family_aircraft.gd"
## Saved-source cargo implementation shared by three normal builders.
## External source and visual guards remain authoritative.
## Imported geometry remains immutable; source-owned groups carry rigid motion.
const CONTRACTS = preload("res://aircraft_visuals/cargo_source084/contracts.gd")
const SOURCE_MANIFEST084 = preload("res://aircraft_visuals/cargo_source084/manifest.gd")
const SOURCE_IDENTITY084 = preload("res://aircraft_visuals/cargo_source084/identity.gd")
const SOURCE_DIRECTORY084 = "res://assets/original/cargo_master084/"
var source084_manifest: Dictionary = {}
var source084_groups: Dictionary = {}
var source084_materials: Dictionary = {}
var source084_ready := false
var source084_error := "not_loaded"
var source084_pose_matrices: Dictionary = {}
var _source084_instances: Dictionary = {}
var _source084_rest: Dictionary = {}
var _source084_meshes: Array[Dictionary] = []
var _source084_directory := ""
var _cargo: Dictionary = {}
var _reference_id := ""
var _upper_door: Node3D
var _yokes: Array[Node3D] = []
var _prop_directions: Array[float] = []
static func geometry_contract(p: Dictionary) -> Dictionary:
    return CONTRACTS.c27_geometry_contract(p) if str(p.get("reference_id", "")) == "c27j" else CONTRACTS.cargo_geometry_contract(p)
func _source_reference084(p: Dictionary) -> String:
    return CONTRACTS.reference_id(p)
func build(profile: Dictionary) -> void:
    source084_ready = false
    if is_instance_valid(_root): _root.visible = false
    _reference_id = _source_reference084(profile)
    _cargo = CONTRACTS.c27_geometry_contract(profile) if _reference_id == "c27j" else CONTRACTS.cargo_geometry_contract(profile)
    _source084_directory = SOURCE_DIRECTORY084 + _reference_id + "/"
    source084_error = _prepare_source084()
    if not source084_error.is_empty():
        _free_prepared084()
        push_error("Cargo084 source rejected: " + source084_error)
        return
    source084_groups.clear(); source084_materials.clear(); source084_pose_matrices.clear(); _source084_rest.clear(); _source084_meshes.clear(); _yokes.clear(); _prop_directions.clear()
    _upper_door = null; _time = 0; _instrument_clock = 0
    super.build(profile)
    source084_error = _verify_imported_identity084() if source084_error.is_empty() else source084_error
    if source084_error.is_empty(): source084_error = _verify_live_displays084()
    source084_ready = source084_error.is_empty()
    if not source084_ready:
        _root.visible = false
        push_error("Cargo084 source build rejected: " + source084_error)
    _stats.merge({"reference_id":_reference_id,"source_stage":84,"review_candidate_only":str(get_script().resource_path).ends_with("/review_candidate.gd"),"geometry_authority":"saved084 source; imported PackedScene and ArrayMesh","source_mesh_count":_source084_meshes.size(),"source_group_count":source084_groups.size(),"runtime_only_geometry":source084_manifest.get("runtime_only_geometry",[]),"source_sha256":source084_manifest.get("source_blend_sha256","")},true)
    _record_source_poses084()
func _prepare_source084() -> String:
    var reference := _reference_id
    _free_prepared084()
    source084_manifest.clear()
    if reference not in SOURCE_MANIFEST084.REFERENCES: return "unknown_reference"
    var path := _source084_directory + "manifest.json"
    if not FileAccess.file_exists(path): return "missing_manifest"
    var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
    if not parsed is Dictionary: return "invalid_manifest"
    var manifest: Dictionary = parsed
    var error: String = SOURCE_MANIFEST084.verify_assets(manifest, reference, _source084_directory, SOURCE_IDENTITY084.DATA.get(reference, {}))
    if not error.is_empty(): return error
    for group: String in manifest.exports:
        var item: Dictionary = manifest.exports[group]
        if bool(item.get("assembly_only", false)): continue
        var scene := ResourceLoader.load(_source084_directory + str(item.file), "PackedScene") as PackedScene
        if scene == null: return "imported_scene_unavailable:" + group
        var instance := scene.instantiate() as Node3D
        if instance == null: return "invalid_imported_root:" + group
        _source084_instances[group] = instance
        error = _check_imported084(instance, item, group)
        if not error.is_empty(): return error
    source084_manifest = manifest
    return ""
func _build_airframe_geometry() -> void:
    _eye = _cargo.cockpit_eye
    for id in ["fuselage","wing_left","wing_right","tail_vertical","tail_horizontal"]: _component(id)
    for i in (2 if _reference_id == "c27j" else 4): _component("engine_%d" % i)
    for id in ["gear_left","gear_right","gear_nose"]:
        var gear := _component(id); gear.set_meta("gear_origin",Vector3.ZERO); _gear.append(gear)
    source084_error = _attach_source084()
    if not source084_error.is_empty(): push_error(source084_error); return
    for item: Dictionary in source084_manifest.flaps: _flaps.append(source084_groups[str(item.group)])
    for item: Dictionary in source084_manifest.propellers:
        _propellers.append(source084_groups[str(item.group)])
        _prop_directions.append(float(item.rotation_direction))
    _ramp = source084_groups.get("ramp")
    _upper_door = source084_groups.get("upper_door")
    for item: Dictionary in source084_manifest.cockpit_controls:
        if str(item.kind) in ["yoke","sidestick"]: _yokes.append(source084_groups[str(item.group)])
    if not _yokes.is_empty(): _stick = _yokes[0]
    _build_live_displays084()
    if _reference_id in ["c130j","hc130j","c130j_30"]:
        set_meta("c130_visual_suspension", {"scope":"lower wheel/axle/oleo plus connected visual links","telemetry_ids":["gear_left","gear_right","gear_nose"],"per_axle_telemetry":false,"validated_ordinary_pose_range_m":0.30,"backend_hard_travel_limit":false,"forces_contacts_profile_unchanged":true})
func _build_lights() -> void:
    pass
func _build_live_displays084() -> void:
    _display_viewport = SubViewport.new(); _display_viewport.name = "Cargo084LiveAvionics"
    _display_viewport.size = Vector2i(1536,512); _display_viewport.disable_3d = true
    _display_viewport.render_target_update_mode = SubViewport.UPDATE_ONCE; _interior.add_child(_display_viewport)
    _display_canvas = preload("res://aircraft_visuals/family_instrument_display.gd").new(); _display_viewport.add_child(_display_canvas)
    for item: Dictionary in source084_manifest.live_displays:
        var node := MeshInstance3D.new(); node.name = str(item.name)
        var quad := QuadMesh.new(); quad.size = Vector2(float(item.size_m[0]),float(item.size_m[1])); node.mesh = quad
        node.position = _v3084(item.position_game_xyz); node.rotation = _v3084(item.get("rotation_game_xyz",[0,0,0]))
        var material := StandardMaterial3D.new(); material.albedo_texture = _display_viewport.get_texture()
        material.uv1_scale = _v3084(item.get("uv_scale",[1.0/3,1,1])); material.uv1_offset = _v3084(item.get("uv_offset",[0,0,0]))
        material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; node.material_override = material
        node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; _interior.add_child(node)
func animate(dt:float,engine_spool:float,gear_down:bool,flaps:int,nacelle:float=0.0) -> void:
    if not source084_ready: return
    var angles: Array[float] = []
    for prop in _propellers: angles.append(prop.rotation.z)
    super.animate(dt,engine_spool,gear_down,flaps,nacelle)
    for i in source084_manifest.propellers.size():
        var item: Dictionary = source084_manifest.propellers[i]
        _propellers[i].rotation.z = fmod(angles[i]+dt*engine_spool*float(item.get("rotation_direction",1))*68.0,TAU)
    var fraction := float(_telemetry.get("ramp_fraction",_door_fraction))
    for item: Dictionary in source084_manifest.doors:
        var node: Node3D = source084_groups[str(item.group)]
        var endpoints: Array = item.angles_rad if item.has("angles_rad") else [item.closed_angle_rad,item.open_angle_rad]
        node.rotation = _axis084(item)*lerpf(float(endpoints[0]),float(endpoints[1]),fraction)
        node.position = _v3084(item.pivot_game_xyz)+_v3084(item.get("translation_game_xyz",[0,0,0]))*fraction
    for item: Dictionary in source084_manifest.flaps:
        source084_groups[str(item.group)].basis = _source084_rest[str(item.group)].basis * Basis(_axis084(item),float(_telemetry.get("flap_extension",float(flaps)))*float(item.get("gain_radians",.145)))
    var controls: Vector3 = _telemetry.get("control_surfaces",Vector3.ZERO)
    for item: Dictionary in source084_manifest.cockpit_controls:
        var node: Node3D = source084_groups[str(item.group)]
        if str(item.kind) in ["yoke","sidestick"]: node.rotation=Vector3(controls.y*float(item.get("pitch_gain",.17)),0,controls.x*float(item.get("roll_gain",-.25)))
        elif str(item.kind)=="power_lever": node.rotation.x=lerpf(float(item.angles_rad[0]),float(item.angles_rad[1]),engine_spool)
    _animate_primary_controls084()
    _animate_suspension084()
    _record_source_poses084()
func _animate_suspension084() -> void:
    var compressions: Dictionary = _telemetry.get("wheel_compressions_by_id",{})
    for rig: Dictionary in source084_manifest.get("suspension_rigs",[]):
        var raw := float(compressions.get(str(rig.id),0)); var travel := maxf(raw,0) if is_finite(raw) else 0.0
        if _gear_fraction < .95: travel = 0
        var lower: Node3D = source084_groups[str(rig.lower_group)]
        lower.position = _source084_rest[str(rig.lower_group)].origin + Vector3.UP*travel
        for rod: Dictionary in rig.rods: _pose_suspension_rod084(rod,_v3084(rod.a_game_xyz),_v3084(rod.b_game_xyz)+Vector3.UP*travel,travel==0)
        for link: Dictionary in rig.links:
            var a := _v3084(link.a_game_xyz); var b := _v3084(link.b_game_xyz); var c := _v3084(link.c_game_xyz)+Vector3.UP*travel
            var elbow := _suspension_elbow084(a,c,b,float(link.l1_m),float(link.l2_m))
            _pose_suspension_rod084(link.first,a,elbow,travel==0)
            _pose_suspension_rod084(link.second,elbow,c,travel==0)
func _pose_suspension_rod084(rod:Dictionary,a:Vector3,b:Vector3,at_rest:bool) -> void:
    var group := str(rod.group); var node: Node3D = source084_groups[group]
    if at_rest: node.transform = _source084_rest[group]; return
    var old_axis := _v3084(rod.rest_axis_game_xyz).normalized(); var delta := b-a
    var ratio := maxf(delta.length(),.00001)/float(rod.length_m)
    var gain := ratio-1.0
    var stretch := Basis(Vector3.RIGHT+old_axis*old_axis.x*gain,Vector3.UP+old_axis*old_axis.y*gain,Vector3.BACK+old_axis*old_axis.z*gain)
    var rotate := Basis(Quaternion(old_axis,delta.normalized())) if delta.length()>=.00001 else Basis.IDENTITY
    node.transform = Transform3D(rotate*stretch,(a+b)*.5)
func _suspension_elbow084(a:Vector3,c:Vector3,hint:Vector3,l1:float,l2:float) -> Vector3:
    var delta:=c-a;var distance:=clampf(delta.length(),absf(l1-l2)+.00001,l1+l2-.00001);var axis:=delta.normalized()
    var along:=(l1*l1-l2*l2+distance*distance)/(2*distance);var height:=sqrt(maxf(0,l1*l1-along*along))
    var direction:=hint-a-axis*(hint-a).dot(axis)
    if direction.length_squared()<1e-10: direction=Vector3.FORWARD-axis*Vector3.FORWARD.dot(axis)
    return a+axis*along+direction.normalized()*height
func cockpit_transform() -> Transform3D:
    return Transform3D(Basis.from_euler(Vector3(-.12 if _reference_id=="c27j" else -.14,0,0)),_eye)
func cabin_bounds() -> AABB: return _cargo.get("cabin_eye_bounds",AABB())
func cabin_entry() -> Vector3: return cabin_bounds().get_center()
func door_exit() -> Vector3: return Vector3(0,-float(_cargo.gear_height)+1.65,float(_cargo.cargo_end_z)+float(_cargo.ramp_length)+.7)
func cargo_loading_point() -> Vector3: return Vector3(0,-float(_cargo.gear_height),float(_cargo.cargo_end_z)+float(_cargo.ramp_length)+4)

func _free_prepared084() -> void:
    for node: Node in _source084_instances.values():
        if is_instance_valid(node) and node.get_parent() == null: node.free()
    _source084_instances.clear()


static func _numbers084(value: Variant, count: int) -> bool:
    if not value is Array or value.size() != count: return false
    for number in value:
        if not (number is float or number is int) or not is_finite(float(number)): return false
    return true


static func _v3084(value: Array) -> Vector3:
    return Vector3(float(value[0]), float(value[1]), float(value[2]))


static func _axis084(item: Dictionary) -> Vector3:
    if item.has("axis_game_xyz"): return _v3084(item.axis_game_xyz).normalized()
    match str(item.get("axis", "x")):
        "y": return Vector3.UP
        "z": return Vector3.BACK
    return Vector3.RIGHT


func _check_imported084(root_node: Node, item: Dictionary, group: String) -> String:
    var stack: Array[Node] = [root_node]
    var mesh_count := 0
    var triangles := 0
    var roles: Dictionary = {}
    while not stack.is_empty():
        var node: Node = stack.pop_back()
        for child in node.get_children(): stack.append(child)
        if not node is MeshInstance3D: continue
        if not node.mesh is ArrayMesh: return "non_imported_array_mesh:" + group
        if node.material_override != null: return "whole_material_override:" + group
        mesh_count += 1
        for surface in node.mesh.get_surface_count():
            var material: Material = node.mesh.surface_get_material(surface)
            if material == null or material.resource_name not in item.materials: return "unknown_material:" + group
            if node.get_surface_override_material(surface) != null: return "surface_override:" + group
            roles[material.resource_name] = true
            if node.mesh.surface_get_primitive_type(surface) != Mesh.PRIMITIVE_TRIANGLES: return "non_triangle_surface:" + group
            var arrays: Array = node.mesh.surface_get_arrays(surface)
            var count: int = arrays[Mesh.ARRAY_VERTEX].size()
            if count == 0 or arrays[Mesh.ARRAY_NORMAL] == null or arrays[Mesh.ARRAY_NORMAL].size() != count: return "missing_normals:" + group
            if arrays[Mesh.ARRAY_TEX_UV] == null or arrays[Mesh.ARRAY_TEX_UV].size() != count: return "missing_uvs:" + group
            if arrays[Mesh.ARRAY_TANGENT] == null or arrays[Mesh.ARRAY_TANGENT].size() != count * 4: return "missing_tangents:" + group
            var indices: int = arrays[Mesh.ARRAY_INDEX].size() if arrays[Mesh.ARRAY_INDEX] != null else count
            if indices % 3 != 0: return "invalid_triangles:" + group
            triangles += indices / 3
    if mesh_count != int(item.export_meshes) or triangles != int(item.triangles): return "imported_topology_mismatch:" + group
    if roles.size() != item.materials.size(): return "imported_material_set_mismatch:" + group
    return ""


func _verify_live_displays084() -> String:
    for item: Dictionary in source084_manifest.live_displays:
        var node := _interior.get_node_or_null(NodePath(str(item.name))) as MeshInstance3D
        if node == null: return "missing_live_display:" + str(item.name)
        if not node.position.is_equal_approx(_v3084(item.position_game_xyz)): return "changed_live_display_position:" + str(item.name)
        if not node.mesh is QuadMesh or not node.mesh.size.is_equal_approx(Vector2(float(item.size_m[0]), float(item.size_m[1]))): return "changed_live_display_size:" + str(item.name)
    return ""


func _root_transform084(node: Node3D) -> Transform3D:
    var result := Transform3D.IDENTITY
    var cursor: Node = node
    while cursor != _root:
        if cursor is Node3D: result = cursor.transform * result
        cursor = cursor.get_parent()
        assert(cursor != null, "Source parent must descend from the aircraft root")
    return result


func _attach_source084() -> String:
    var pending: Array = source084_manifest.exports.keys()
    while not pending.is_empty():
        var before := pending.size()
        for group: String in pending.duplicate():
            var item: Dictionary = source084_manifest.exports[group]
            var parent: Node3D
            var parent_group := str(item.get("parent_group", ""))
            if not parent_group.is_empty():
                if not source084_groups.has(parent_group): continue
                parent = source084_groups[parent_group]
            else:
                match str(item.runtime_parent):
                    "root": parent = _root
                    "interior", "OccupiedInterior": parent = _interior
                    "glazing", "ExteriorGlazing": parent = _glazing
                    _: parent = _parts.get(str(item.runtime_parent))
            if parent == null: return "missing_component:" + group
            if bool(item.get("assembly_only", false)):
                source084_groups[group] = parent
                _source084_rest[group] = parent.transform
                pending.erase(group)
                continue
            # Original access doors are owned directly by the aircraft root.
            # Their semantic damage component remains the source fuselage record.
            if group in ["cabin_door", "aft_service_door"]: parent = _root
            var owner := Node3D.new()
            owner.name = str(item.get("runtime_node", "Source_" + group))
            # Full-game source vertices cancel the COMPLETE stationary parent chain,
            # retraction applies only on the unchanged Family gear parents.
            var saved_pose := Transform3D(Basis.from_euler(_v3084(item.get("source_rest_rotation_game_xyz",[0,0,0]))), _v3084(item.pivot_game_xyz))
            owner.transform = _root_transform084(parent).affine_inverse() * saved_pose
            owner.set_meta("source_export_group", group)
            owner.set_meta("source_pivot_game_xyz", _v3084(item.pivot_game_xyz))
            owner.set_meta("damage_component", str(item.runtime_parent))
            if not str(item.get("float_component", "")).is_empty(): owner.set_meta("float_component", str(item.float_component))
            parent.add_child(owner)
            var offset := Node3D.new()
            offset.name = "SavedSourceInversePivot"
            offset.transform = saved_pose.affine_inverse()
            owner.add_child(offset)
            var instance: Node3D = _source084_instances[group]
            offset.add_child(instance)
            _bind_imported084(instance, group)
            source084_groups[group] = owner
            _source084_rest[group] = owner.transform
            pending.erase(group)
        if pending.size() == before: return "cyclic_or_missing_parent_group:" + str(pending)
    _source084_instances.clear()
    for item: Dictionary in source084_manifest.cargo: _payload.append(source084_groups[str(item.group)])
    return ""


func _bind_imported084(root_node: Node, group: String) -> void:
    var stack: Array[Node] = [root_node]
    while not stack.is_empty():
        var node: Node = stack.pop_back()
        for child in node.get_children(): stack.append(child)
        if not node is MeshInstance3D: continue
        var materials: Array[Material] = []
        for surface in node.mesh.get_surface_count():
            var original: Material = node.mesh.surface_get_material(surface)
            var role := original.resource_name
            materials.append(original)
            var recipe: Dictionary = source084_manifest.materials[role]
            if recipe.has("albedo_texture") or recipe.has("normal_texture") or recipe.has("orm_texture") or float(recipe.get("clearcoat", 0.0)) > 0.0:
                if not source084_materials.has(role): source084_materials[role] = _bind_textures084(original, recipe)
                node.set_surface_override_material(surface, source084_materials[role])
            else: source084_materials[role] = original
            node.set_meta("source_export_group", group)
            node.set_meta("source_attributes_preserved", true)
        var overrides: Array[Material] = []
        for surface in node.mesh.get_surface_count(): overrides.append(node.get_surface_override_material(surface))
        _source084_meshes.append({"node": node, "mesh": node.mesh, "shadow": node.mesh.shadow_mesh, "materials": materials, "overrides": overrides, "group": group})


func _bind_textures084(original: Material, recipe: Dictionary) -> Material:
    var material := original.duplicate() as StandardMaterial3D
    assert(material != null, "Source PBR material must be StandardMaterial3D")
    # Godot ordinary import drops KHR_materials_clearcoat on these glass
    # surfaces. Restore only the saved source recipe on a surface override;
    # keep the imported ArrayMesh, original materials, LODs and shadow intact.
    material.clearcoat_enabled = float(recipe.get("clearcoat", 0.0)) > 0.0
    material.clearcoat = float(recipe.get("clearcoat", 0.0))
    material.clearcoat_roughness = float(recipe.get("clearcoat_roughness", 0.0))
    if recipe.has("albedo_texture"): material.albedo_texture = load(str(recipe.albedo_texture))
    if recipe.has("normal_texture"):
        material.normal_texture = load(str(recipe.normal_texture))
        material.normal_enabled = true
        material.normal_scale = float(recipe.normal_scale)
    if recipe.has("orm_texture"):
        var orm := load(str(recipe.orm_texture)) as Texture2D
        material.roughness_texture = orm
        material.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
        material.metallic_texture = orm
        material.metallic_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_BLUE
        material.ao_texture = orm
        material.ao_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
        material.ao_enabled = true
    material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
    material.texture_repeat = bool(recipe.texture_repeat)
    material.uv1_triplanar = false
    return material


func _verify_imported_identity084() -> String:
    for record: Dictionary in _source084_meshes:
        if not is_instance_valid(record.node): return "source_node_replaced:" + str(record.group)
        var node: MeshInstance3D = record.node
        if node.mesh != record.mesh or node.mesh.shadow_mesh != record.shadow: return "source_mesh_replaced:" + str(record.group)
        if node.material_override != null: return "source_whole_material_override:" + str(record.group)
        for surface in node.mesh.get_surface_count():
            if node.get_surface_override_material(surface) != record.overrides[surface]: return "source_surface_override_replaced:" + str(record.group)
            if node.mesh.surface_get_material(surface) != record.materials[surface]: return "source_surface_material_replaced:" + str(record.group)
    return ""


func _animate_primary_controls084() -> void:
    # New separated primary-control source leaves only. Original Family and
    # cargo laws above own propellers, flaps, doors, yokes and power handles.
    var controls: Vector3 = _telemetry.get("control_surfaces", Vector3.ZERO)
    if not controls.is_finite(): controls = Vector3.ZERO
    for item: Dictionary in source084_manifest.primary_controls:
        var group := str(item.group)
        var angle := controls.x * float(item.get("roll_gain",0.0)) + controls.y * float(item.get("pitch_gain",0.0)) + controls.z * float(item.get("yaw_gain",0.0))
        var rest: Transform3D = _source084_rest[group]
        source084_groups[group].basis = rest.basis * Basis(_axis084(item), angle)


func _record_source_poses084() -> void:
    for group: String in source084_groups: source084_pose_matrices[group] = source084_groups[group].transform


func source_diagnostics084() -> Dictionary:
    return {"ok":source084_ready, "error":source084_error,
        "source_sha256":source084_manifest.get("source_blend_sha256", ""),
        "manifest":_source084_directory + "manifest.json",
        "review_candidate_only":str(get_script().resource_path).ends_with("/review_candidate.gd"),
        "imported_identity_error":_verify_imported_identity084(),
        "group_count":source084_groups.size(), "mesh_count":_source084_meshes.size(),
        "suspension_rig_count":source084_manifest.get("suspension_rigs",[]).size(),"gear_components":_gear.size(), "display_count":source084_manifest.get("live_displays", []).size(),
        "viewport_size":_display_viewport.size if is_instance_valid(_display_viewport) else Vector2i.ZERO}

func _make_materials(_accent: Color) -> void:
    _materials.clear() # Saved source materials stay on imported surfaces.
func load_review_candidate(profile: Dictionary) -> Dictionary:
    build(profile)
    return source_diagnostics084()
func get_geometry_stats() -> Dictionary:
    var stats := super.get_geometry_stats()
    if _cargo.is_empty(): return stats
    var c27 := _reference_id == "c27j"
    var a400 := _reference_id == "a400m"
    stats.merge({"reference_id":_reference_id,"authored_dimensions":Vector3(_cargo.wingspan,_cargo.height,_cargo.length),"real_reference_geometry":true,"propeller_count":2 if c27 else 4,"propeller_blades":_cargo.prop_blades,"gear_wheel_count":14 if a400 else 6,"has_operational_ramp":true,"hud_combiner_count":0 if c27 else 2,"display_layout":"five_front_tall_cmdus" if c27 else "six_front_two_pedestal" if a400 else "four_main_two_upper_avionics","head_down_display_count":5 if c27 else 8 if a400 else 4,"cockpit_control":"sidestick" if a400 else "dual_yoke","geometry_datum":_cargo.geometry_datum},true)
    if c27: stats.merge({"hud_fit":"not_assumed_without_specific_primary_photo","baseline_without_winglets":true},true)
    return stats
