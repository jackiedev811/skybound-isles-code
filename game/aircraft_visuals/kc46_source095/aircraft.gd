extends "res://family_aircraft.gd"
## Source-only jet loader. Family lifecycle and external admission guards remain authoritative.
## No procedural legacy geometry is built, hidden or used as a fallback.
const SOURCE_MANIFEST086 = preload("res://aircraft_visuals/kc46_source095/manifest.gd")
const SOURCE_IDENTITY086 = preload("res://aircraft_visuals/kc46_source095/identity.gd")
const FROZEN_METADATA086 = preload("res://aircraft_visuals/kc46_source095/frozen_metadata086.gd")
const SOURCE_DIRECTORY086 := "res://assets/original/kc46_master095/"
const CABIN_LIGHT_LAYER086 := 1 << 19
var source086_manifest: Dictionary = {}
var source086_groups: Dictionary = {}
var source086_materials: Dictionary = {}
var source086_ready := false
var source086_error := "not_loaded"
var source086_pose_matrices: Dictionary = {}
var _source086_instances: Dictionary = {}
var _source086_rest: Dictionary = {}
var _source086_meshes: Array[Dictionary] = []
var _source086_directory := ""
var _source086_baseline: Dictionary = {}
var _source086_nodes_by_path: Dictionary = {}
var _source086_lit_groups: Dictionary = {}
var _source086_lights: Array[OmniLight3D] = []
var _reference_id := ""

func _source_reference086(_profile_in: Dictionary) -> String:
    return ""

func build(profile: Dictionary) -> void:
    source086_ready = false
    if is_instance_valid(_root): _root.visible = false
    _reference_id = _source_reference086(profile)
    _source086_directory = SOURCE_DIRECTORY086 + _reference_id + "/"
    source086_error = _prepare_source086()
    if not source086_error.is_empty():
        _free_prepared086()
        push_error("Jet086 source rejected: " + source086_error)
        return
    source086_groups.clear(); source086_materials.clear(); source086_pose_matrices.clear()
    _source086_rest.clear(); _source086_meshes.clear(); _source086_nodes_by_path.clear()
    _source086_lit_groups.clear(); _source086_lights.clear()
    _time = 0.0; _instrument_clock = 0.0
    for fixture: Dictionary in source086_manifest.get("cabin_lights", []):
        for group: String in fixture.affected_groups: _source086_lit_groups[group] = true
    super.build(profile)
    if source086_error.is_empty(): source086_error = _verify_imported_identity086()
    if source086_error.is_empty(): source086_error = _verify_live_displays086()
    if source086_error.is_empty(): source086_error = _verify_geometry_owners086()
    if source086_error.is_empty(): source086_error = _verify_cabin_lights086()
    source086_ready = source086_error.is_empty()
    if not source086_ready:
        _free_prepared086()
        _root.visible = false
        push_error("Jet086 source build rejected: " + source086_error)
    _stats.merge({"source_stage":94,"geometry_authority":"saved094 source; imported PackedScene and ArrayMesh", "source_mesh_count":_source086_meshes.size(),"source_group_count":source086_groups.size(),"source_sha256":source086_manifest.get("source_blend_sha256", ""),"runtime_only_geometry":source086_manifest.get("runtime_only_geometry", [])}, true)
    _record_source_poses086()

func _prepare_source086() -> String:
    _free_prepared086()
    source086_manifest.clear(); _source086_baseline.clear()
    if _reference_id not in SOURCE_MANIFEST086.REFERENCES: return "unknown_reference"
    var path := _source086_directory + "manifest.json"
    if not FileAccess.file_exists(path): return "missing_manifest"
    var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
    if not parsed is Dictionary: return "invalid_manifest"
    var manifest: Dictionary = parsed
    var error: String = SOURCE_MANIFEST086.verify_assets(manifest, _reference_id, _source086_directory, SOURCE_IDENTITY086.DATA.get(_reference_id, {}))
    if not error.is_empty(): return error
    var contract_data: Variant = JSON.parse_string(FileAccess.get_file_as_string(SOURCE_MANIFEST086.MECHANICS_PATH))
    if not contract_data is Dictionary: return "invalid_mechanics_contract"
    _source086_baseline = contract_data.references[_reference_id].baseline
    for group: String in manifest.exports:
        var item: Dictionary = manifest.exports[group]
        var scene := ResourceLoader.load(_source086_directory + str(item.file), "PackedScene") as PackedScene
        if scene == null: return "imported_scene_unavailable:" + group
        var instance := scene.instantiate() as Node3D
        if instance == null: return "invalid_imported_root:" + group
        _source086_instances[group] = instance
        error = _check_imported086(instance, item, group)
        if not error.is_empty(): return error
    source086_manifest = manifest
    return ""

func _build_airframe_geometry() -> void:
    _eye = _transform086(_source086_baseline.anchors.cockpit_transform).origin
    var root_path := "OriginalTanker" if _reference_id == "kc46a" else "OriginalAirliner"
    _source086_nodes_by_path[root_path] = _root
    _source086_nodes_by_path[root_path + "/OccupiedInterior"] = _interior
    _source086_nodes_by_path[root_path + "/ExteriorGlazing"] = _glazing
    _source086_nodes_by_path[root_path + "/NearDetails"] = _details
    for component_id: String in _source086_baseline.component_ids:
        var record: Dictionary = _source086_baseline.components[component_id]
        var component := _component(component_id)
        _restore_node086(component, record)
        _source086_nodes_by_path[str(record.path)] = component
    var pending: Array = _source086_baseline.mechanism_bindings.keys()
    while not pending.is_empty():
        var count := pending.size()
        for group: String in pending.duplicate():
            var record: Dictionary = _source086_baseline.mechanism_bindings[group]
            var path := str(record.path)
            var owner: Node3D = _source086_nodes_by_path.get(path)
            if owner == null:
                var parent_path := path.get_base_dir()
                if not _source086_nodes_by_path.has(parent_path): continue
                owner = Node3D.new()
                owner.name = "SourceMechanism_" + group if str(record.name).begins_with("@") else str(record.name)
                _source086_nodes_by_path[parent_path].add_child(owner)
                _restore_node086(owner, record)
                _source086_nodes_by_path[path] = owner
            source086_groups[group] = owner
            pending.erase(group)
        if count == pending.size():
            source086_error = "unresolved_frozen_mechanism_parent:" + str(pending)
            return
    source086_error = _attach_source086()
    if not source086_error.is_empty(): return
    _gear.assign(_mechanism_nodes086("_gear"))
    _flaps.assign(_mechanism_nodes086("_flaps"))
    _propellers.assign(_mechanism_nodes086("_propellers"))
    _door = _mechanism_node086("_door")
    _ramp = _mechanism_node086("_ramp")
    _boom = _mechanism_node086("_boom")
    _stick = _mechanism_node086("_stick")
    _configure_mechanics086()
    _build_live_displays086()
    _build_cabin_lights086()

func _configure_mechanics086() -> void:
    pass

func _restore_node086(node: Node3D, record: Dictionary) -> void:
    node.transform = _transform086(record.local_transform)
    node.visible = bool(record.visible)
    for key: String in record.metadata:
        var value: Variant = FROZEN_METADATA086.restore(_reference_id, str(record.name), key, record.metadata[key])
        if key in ["gear_origin", "engine_center"]: value = _v3086(value)
        elif key == "hinge_basis": value = _basis086(value.columns)
        elif key == "closed_transform": value = _transform086(value)
        node.set_meta(key, value)

func _mechanism_nodes086(key: String) -> Array[Node3D]:
    var result: Array[Node3D] = []
    for group: String in _source086_baseline.mechanism_members.get(key, []):
        result.append(source086_groups[group])
    return result

func _mechanism_node086(key: String) -> Node3D:
    var group: Variant = _source086_baseline.mechanism_members.get(key)
    return source086_groups.get(str(group)) if group is String else null

func _attach_source086() -> String:
    for group: String in source086_manifest.exports:
        var item: Dictionary = source086_manifest.exports[group]
        var owner: Node3D = source086_groups.get(group)
        if owner == null:
            var parent: Node3D
            match str(item.runtime_parent):
                "root": parent = _root
                "interior": parent = _interior
                "glazing": parent = _glazing
                _: parent = _parts.get(str(item.runtime_parent))
            if parent == null: return "missing_component:" + group
            if _parts.get(group) == parent:
                owner = parent
            else:
                owner = Node3D.new()
                owner.name = str(item.get("runtime_node", "Source_" + group))
                parent.add_child(owner)
                owner.transform = _root_transform086(parent).affine_inverse() * Transform3D(Basis.IDENTITY, _v3086(item.pivot_game_xyz))
            source086_groups[group] = owner
        owner.set_meta("source_export_group", group)
        owner.set_meta("source_pivot_game_xyz", _v3086(item.pivot_game_xyz))
        owner.set_meta("damage_component", str(item.get("component_id",item.get("damage_owner",item.runtime_parent))))
        # Source vertices are FULL aircraft coordinates. Cancel the complete
        # resting parent chain, including the frozen swept-flap basis ONCE.
        var offset := Node3D.new()
        offset.name = "SavedSourceInverseRest"
        offset.transform = _root_transform086(owner).affine_inverse()
        owner.add_child(offset)
        var instance: Node3D = _source086_instances[group]
        offset.add_child(instance)
        _bind_imported086(instance, group)
        _source086_rest[group] = owner.transform
    _source086_instances.clear()
    return ""

func _build_live_displays086() -> void:
    _display_viewport = SubViewport.new()
    _display_viewport.name = "Jet086LiveAvionics"
    _display_viewport.size = Vector2i(1536, 512)
    _display_viewport.disable_3d = true
    _display_viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
    _interior.add_child(_display_viewport)
    _display_canvas = preload("res://aircraft_visuals/family_instrument_display.gd").new()
    _display_viewport.add_child(_display_canvas)
    for record: Dictionary in _source086_baseline.live_planes:
        var node := MeshInstance3D.new()
        node.name = str(record.name)
        var quad := QuadMesh.new()
        quad.size = Vector2(float(record.quad_size[0]), float(record.quad_size[1]))
        quad.orientation = int(record.orientation)
        node.mesh = quad
        node.transform = _transform086(record.local_transform)
        node.cast_shadow = int(record.cast_shadow)
        var material := StandardMaterial3D.new()
        material.albedo_texture = _display_viewport.get_texture()
        material.uv1_scale = _v3086(record.uv1_scale)
        material.uv1_offset = _v3086(record.uv1_offset)
        material.shading_mode = int(record.shading_mode)
        material.cull_mode = int(record.cull_mode)
        node.material_override = material
        _interior.add_child(node)

func _build_cabin_lights086() -> void:
    for fixture: Dictionary in source086_manifest.get("cabin_lights", []):
        var light := OmniLight3D.new()
        light.name = str(fixture.name)
        _interior.add_child(light)
        light.transform = _root_transform086(_interior).affine_inverse() * Transform3D(Basis.IDENTITY, _v3086(fixture.position_game_xyz))
        light.light_color = Color(float(fixture.color_linear[0]), float(fixture.color_linear[1]), float(fixture.color_linear[2]))
        light.light_energy = float(fixture.energy)
        light.omni_range = float(fixture.range_m)
        light.omni_attenuation = float(fixture.attenuation)
        light.shadow_enabled = false
        light.light_cull_mask = CABIN_LIGHT_LAYER086
        _source086_lights.append(light)

func _build_lights() -> void:
    pass # Navigation lenses are saved-source geometry under their original damage owners.

func _make_materials(_accent: Color) -> void:
    _materials.clear()

func animate(dt: float, spool: float, gear_down: bool, flaps: int, nacelle: float = 0.0) -> void:
    if not source086_ready: return
    super.animate(dt, spool, gear_down, flaps, nacelle)

func _record_source_poses086() -> void:
    for group: String in source086_groups: source086_pose_matrices[group] = source086_groups[group].transform

func source_diagnostics086() -> Dictionary:
    _record_source_poses086()
    return {"ok":source086_ready,"error":source086_error,"source_sha256":source086_manifest.get("source_blend_sha256", ""),"manifest":_source086_directory + "manifest.json","imported_identity_error":_verify_imported_identity086(),"group_count":source086_groups.size(),"mesh_count":_source086_meshes.size(),"gear_count":_gear.size(),"display_count":_source086_baseline.get("live_planes", []).size(),"cabin_light_count":_source086_lights.size(),"save_identity":_source086_baseline.get("save_identity", []),"external_admission":"required; this loader grants no admission"}

static func _basis086(columns: Array) -> Basis:
    return Basis(_v3086(columns[0]), _v3086(columns[1]), _v3086(columns[2]))

static func _transform086(record: Dictionary) -> Transform3D:
    return Transform3D(_basis086(record.basis.columns), _v3086(record.origin))


func _free_prepared086() -> void:
    for node: Node in _source086_instances.values():
        if is_instance_valid(node) and node.get_parent() == null: node.free()
    _source086_instances.clear()


static func _v3086(value: Array) -> Vector3:
    return Vector3(float(value[0]), float(value[1]), float(value[2]))


func _check_imported086(root_node: Node, item: Dictionary, group: String) -> String:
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


func _root_transform086(node: Node3D) -> Transform3D:
    var result := Transform3D.IDENTITY
    var cursor: Node = node
    while cursor != _root:
        if cursor is Node3D: result = cursor.transform * result
        cursor = cursor.get_parent()
        assert(cursor != null, "Source parent must descend from the aircraft root")
    return result


func _bind_imported086(root_node: Node, group: String) -> void:
    var stack: Array[Node] = [root_node]
    while not stack.is_empty():
        var node: Node = stack.pop_back()
        for child in node.get_children(): stack.append(child)
        if not node is MeshInstance3D: continue
        if _source086_lit_groups.has(group): node.layers |= CABIN_LIGHT_LAYER086
        var materials: Array[Material] = []
        for surface in node.mesh.get_surface_count():
            var original: Material = node.mesh.surface_get_material(surface)
            var role := original.resource_name
            materials.append(original)
            var recipe: Dictionary = source086_manifest.materials[role]
            if recipe.has("albedo_texture") or recipe.has("normal_texture") or recipe.has("orm_texture") or float(recipe.get("clearcoat", 0.0)) > 0.0 or float(recipe.get("emission_energy", 0.0)) > 0.0:
                if not source086_materials.has(role): source086_materials[role] = _bind_textures086(original, recipe)
                node.set_surface_override_material(surface, source086_materials[role])
            else: source086_materials[role] = original
            node.set_meta("source_export_group", group)
            node.set_meta("source_attributes_preserved", true)
        var overrides: Array[Material] = []
        for surface in node.mesh.get_surface_count(): overrides.append(node.get_surface_override_material(surface))
        _source086_meshes.append({"node": node, "mesh": node.mesh, "shadow": node.mesh.shadow_mesh, "materials": materials, "overrides": overrides, "group": group, "layers": node.layers})


func _bind_textures086(original: Material, recipe: Dictionary) -> Material:
    var material := original.duplicate() as StandardMaterial3D
    assert(material != null, "Source PBR material must be StandardMaterial3D")
    # Godot ordinary import drops KHR_materials_clearcoat on these glass
    # surfaces. Restore only the saved source recipe on a surface override;
    # keep the imported ArrayMesh, original materials, LODs and shadow intact.
    if float(recipe.get("emission_energy", 0.0)) > 0.0:
        var emission: Array = recipe.emission_rgba
        material.emission_enabled = true
        material.emission = Color(float(emission[0]), float(emission[1]), float(emission[2]), float(emission[3])).linear_to_srgb()
        material.emission_energy_multiplier = float(recipe.emission_energy)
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


func _verify_imported_identity086() -> String:
    for record: Dictionary in _source086_meshes:
        if not is_instance_valid(record.node): return "source_node_replaced:" + str(record.group)
        var node: MeshInstance3D = record.node
        if node.mesh != record.mesh or node.mesh.shadow_mesh != record.shadow: return "source_mesh_replaced:" + str(record.group)
        if node.layers != record.layers: return "source_layers_changed:" + str(record.group)
        if node.material_override != null: return "source_whole_material_override:" + str(record.group)
        for surface in node.mesh.get_surface_count():
            if node.get_surface_override_material(surface) != record.overrides[surface]: return "source_surface_override_replaced:" + str(record.group)
            if node.mesh.surface_get_material(surface) != record.materials[surface]: return "source_surface_material_replaced:" + str(record.group)
    return ""

func _verify_live_displays086() -> String:
    if not is_instance_valid(_display_viewport) or _display_viewport.size != Vector2i(1536, 512): return "changed_live_viewport"
    for record: Dictionary in _source086_baseline.live_planes:
        var name_string := str(record.name)
        var node := _interior.get_node_or_null(NodePath(name_string)) as MeshInstance3D
        if node == null: return "missing_live_display:" + name_string
        if not node.transform.is_equal_approx(_transform086(record.local_transform)): return "changed_live_display_transform:" + name_string
        if not node.mesh is QuadMesh: return "changed_live_display_mesh:" + name_string
        var quad: QuadMesh = node.mesh
        if quad.size != Vector2(float(record.quad_size[0]),float(record.quad_size[1])) or quad.orientation != int(record.orientation): return "changed_live_display_size_orientation:" + name_string
        if node.cast_shadow != int(record.cast_shadow): return "changed_live_display_shadow:" + name_string
        var material := node.material_override as StandardMaterial3D
        if material == null or material.albedo_texture != _display_viewport.get_texture(): return "missing_live_display_texture:" + name_string
        if material.uv1_scale != _v3086(record.uv1_scale) or material.uv1_offset != _v3086(record.uv1_offset): return "changed_live_display_uv_transform:" + name_string
        if material.shading_mode != int(record.shading_mode) or material.cull_mode != int(record.cull_mode): return "changed_live_display_material:" + name_string
        var arrays: Array = quad.surface_get_arrays(0)
        if arrays[Mesh.ARRAY_VERTEX].size() != record.vertices_local.size() or arrays[Mesh.ARRAY_TEX_UV].size() != record.uvs.size() or arrays[Mesh.ARRAY_INDEX].size() != record.indices.size(): return "changed_live_display_arrays:" + name_string
        for index in record.vertices_local.size():
            if arrays[Mesh.ARRAY_VERTEX][index] != _v3086(record.vertices_local[index]): return "changed_live_display_vertex:" + name_string
        for index in record.uvs.size():
            if arrays[Mesh.ARRAY_TEX_UV][index] != Vector2(float(record.uvs[index][0]),float(record.uvs[index][1])): return "changed_live_display_uv:" + name_string
        for index in record.indices.size():
            if arrays[Mesh.ARRAY_INDEX][index] != int(record.indices[index]): return "changed_live_display_index:" + name_string
    return ""

func _verify_geometry_owners086() -> String:
    var allowed: Dictionary = {}
    for record: Dictionary in _source086_meshes: allowed[record.node.get_instance_id()] = true
    for record: Dictionary in _source086_baseline.live_planes:
        var node: Node = _interior.get_node(NodePath(str(record.name)))
        allowed[node.get_instance_id()] = true
    var stack: Array[Node] = [_root]
    while not stack.is_empty():
        var node: Node = stack.pop_back()
        for child in node.get_children(): stack.append(child)
        if node is MeshInstance3D and not allowed.has(node.get_instance_id()): return "unexpected_runtime_geometry:" + str(node.name)
    return ""

func _verify_cabin_lights086() -> String:
    var fixtures: Array = source086_manifest.get("cabin_lights", [])
    if _source086_lights.size() != fixtures.size(): return "changed_cabin_light_count"
    for index in fixtures.size():
        var fixture: Dictionary = fixtures[index]
        var light: OmniLight3D = _source086_lights[index]
        if not is_instance_valid(light) or light.get_parent() != _interior: return "changed_cabin_light_owner"
        if str(light.name) != str(fixture.name): return "changed_cabin_light_name"
        if not _root_transform086(light).origin.is_equal_approx(_v3086(fixture.position_game_xyz)): return "changed_cabin_light_position"
        if light.shadow_enabled or light.light_cull_mask != CABIN_LIGHT_LAYER086: return "changed_cabin_light_isolation"
        if not is_equal_approx(light.light_energy,float(fixture.energy)) or not is_equal_approx(light.omni_range,float(fixture.range_m)) or not is_equal_approx(light.omni_attenuation,float(fixture.attenuation)): return "changed_cabin_light_factors"
        var color := Color(float(fixture.color_linear[0]),float(fixture.color_linear[1]),float(fixture.color_linear[2]))
        if not light.light_color.is_equal_approx(color): return "changed_cabin_light_color"
    return ""
