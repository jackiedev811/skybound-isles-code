extends RefCounted
const Portable152 = preload("res://aircraft_visuals/portable_resource_contract152.gd")
## Stage086 family-local saved-source preflight. External admission remains authoritative.
## No mesh, normal, UV, tangent, material or rig is synthesized by this validator.
const REFERENCES := ["e175_original", "a320_200", "b747_8i", "kc46a"]
const FAMILIES := {"e175_original": "e175", "a320_200": "a320", "b747_8i": "b747", "kc46a": "kc46"}
const DIRECTORY := "res://assets/original/b747_master091/"
const SOURCE_FILENAMES := {"e175_original":"e175_original_master086.blend", "a320_200":"a320_master086.blend", "b747_8i":"b747_master090.blend", "kc46a":"kc46a_master086.blend"}
const MECHANICS_PATH := "res://aircraft_visuals/b747_source091/mechanics_contract086.json"
const MECHANICS_SHA256 := "7917c0814884f29ebae2802668ccdf90dcffaaa99958dc4eec2b9917162d189c"
const COORDINATES := "metres; full game xyz; Blender(x,-z,y), glTFYup restores gamexyz; moving parent offset=-pivot"
const RIG_FIELDS := ["primary_controls", "flaps", "gear", "doors", "propellers", "cockpit_controls", "live_displays", "cargo", "physical_contract", "suspension_rigs", "navigation_lights", "fans", "boom", "static_groups", "runtime_semantics", "access", "cockpit_camera_pitch", "runtime_only_geometry"]
const GROUP_RIG_FIELDS := ["runtime_parent", "runtime_node", "parent_group", "pivot_game_xyz", "attach_offset_game_xyz", "component_id", "source_hinge_basis_game_columns", "baseline_component_id", "baseline_gear_origin_game_xyz", "baseline_path", "baseline_rest_transform", "damage_owner", "assembly_only", "allow_empty"]
const GEOMETRY_FIELDS := ["file", "bytes", "sha256", "triangles", "export_meshes", "materials", "source_objects", "tangent_canonicalization"]
const METADATA_FIELDS := ["schema", "stage", "aircraft_id", "airframe_family", "coordinate_system", "acceptance", "source_unchanged_by_export", "source_blend_path", "source_blend_sha256", "exporter_path", "exporter_sha256", "exports", "materials", "texture_dependencies", "source_objects", "variant_notes", "cabin_lights"]
const LIGHT_FIELDS := ["name", "position_game_xyz", "color_linear", "energy", "range_m", "attenuation", "shadow_enabled", "affected_groups", "blender_power_watts"]

static func hash_valid(value: Variant) -> bool:
    if not value is String or value.length() != 64: return false
    for character in value:
        if character not in "0123456789abcdef": return false
    return true

static func number(value: Variant) -> bool:
    return (value is int or value is float) and is_finite(float(value))

static func numbers(value: Variant, count: int) -> bool:
    if not value is Array or value.size() != count: return false
    for entry in value:
        if not number(entry): return false
    return true

static func integer_number(value: Variant, minimum := 0) -> bool:
    return number(value) and float(value) == floorf(float(value)) and float(value) >= float(minimum)

static func finite_tree(value: Variant) -> bool:
    if value is float: return is_finite(value)
    if value is Array:
        for entry in value:
            if not finite_tree(entry): return false
    elif value is Dictionary:
        for key in value:
            if not key is String or not finite_tree(value[key]): return false
    return true

static func exact_equal(a: Variant, b: Variant) -> bool:
    if number(a) and number(b): return a == b
    if typeof(a) != typeof(b): return false
    if a is Dictionary:
        if a.size() != b.size(): return false
        for key in a:
            if not b.has(key) or not exact_equal(a[key], b[key]): return false
        return true
    if a is Array:
        if a.size() != b.size(): return false
        for index in a.size():
            if not exact_equal(a[index], b[index]): return false
        return true
    return a == b

static func relative_source_path(value: Variant, extension: String) -> bool:
    if not value is String or value.strip_edges().is_empty(): return false
    if value.begins_with("/") or ":" in value or "\\" in value: return false
    return value.ends_with(extension)

static func rooted_interior(group: String, exports: Dictionary) -> bool:
    var visited: Dictionary = {}
    while exports.has(group) and not visited.has(group):
        visited[group] = true
        if not exports[group] is Dictionary: return false
        var item: Dictionary = exports[group]
        if item.has("parent_group"):
            if not item.parent_group is String: return false
            group = item.parent_group
        else:
            return item.get("runtime_parent") == "interior"
    return false

static func validate_lights(manifest: Dictionary) -> String:
    var lights: Variant = manifest.get("cabin_lights", [])
    if not lights is Array or lights.size() > 6: return "invalid_cabin_light_budget"
    var seen: Dictionary = {}
    for light_value in lights:
        if not light_value is Dictionary: return "invalid_cabin_light"
        var light: Dictionary = light_value
        if light.size() != LIGHT_FIELDS.size(): return "invalid_cabin_light_fields"
        for field in LIGHT_FIELDS:
            if not light.has(field): return "missing_cabin_light_field:" + field
        if not light.name is String or light.name.strip_edges().is_empty() or seen.has(light.name): return "invalid_cabin_light_name"
        var name: String = light.name
        if "/" in name or ":" in name or "\\" in name: return "invalid_cabin_light_name"
        seen[name] = true
        if not numbers(light.position_game_xyz, 3) or not numbers(light.color_linear, 3): return "invalid_cabin_light_vector:" + name
        for field in ["energy", "range_m", "attenuation", "blender_power_watts"]:
            if not number(light[field]): return "invalid_cabin_light_factor:" + name
        if float(light.energy) <= 0.0 or float(light.energy) > 3.0 or float(light.range_m) <= 0.0 or float(light.range_m) > 15.0: return "invalid_cabin_light_budget:" + name
        if not light.shadow_enabled is bool or light.shadow_enabled: return "unexpected_cabin_light_shadow:" + name
        if absf(float(light.blender_power_watts) / 100.0 - float(light.energy)) > 0.000001: return "cabin_light_power_mismatch:" + name
        if not light.affected_groups is Array or light.affected_groups.is_empty(): return "missing_cabin_light_groups:" + name
        var groups: Dictionary = {}
        for group in light.affected_groups:
            if not group is String or groups.has(group) or not rooted_interior(group, manifest.exports): return "invalid_cabin_light_group:" + name
            groups[group] = true
    return ""

static func validate(manifest: Dictionary, reference: String, identity: Dictionary) -> String:
    if reference not in REFERENCES: return "unknown_reference"
    if not finite_tree(manifest): return "nonfinite_manifest"
    for field in manifest:
        if field not in RIG_FIELDS and field not in METADATA_FIELDS: return "unclassified_manifest_field:" + str(field)
    if manifest.get("schema") != "jet_master_runtime.v1": return "wrong_schema"
    if not integer_number(manifest.get("stage")) or manifest.get("stage") != 86: return "wrong_stage"
    if manifest.get("aircraft_id") != reference: return "wrong_reference"
    if manifest.get("airframe_family") != FAMILIES[reference]: return "wrong_airframe_family"
    if manifest.get("coordinate_system") != COORDINATES: return "wrong_coordinates"
    if manifest.get("acceptance") != "SAVED_SOURCE_REQUIRES_EXTERNAL_ADMISSION": return "wrong_acceptance"
    if not manifest.get("source_unchanged_by_export") is bool or manifest.source_unchanged_by_export != true: return "unverified_saved_source"
    for field in ["manifest_sha256", "source_blend_sha256", "exporter_sha256", "mechanics_contract_sha256"]:
        if not hash_valid(identity.get(field)): return "unfrozen_identity:" + field
    for field in ["source_blend_sha256", "exporter_sha256", "source_blend_path", "exporter_path"]:
        if not exact_equal(manifest.get(field), identity.get(field)): return "source_identity_mismatch:" + field
    if not relative_source_path(manifest.get("source_blend_path"), ".blend") or not relative_source_path(manifest.get("exporter_path"), ".py"): return "invalid_source_path"
    if str(manifest.source_blend_path).get_file() != SOURCE_FILENAMES[reference]: return "wrong_revision_source_path"
    for field in ["exports", "materials", "texture_dependencies", "physical_contract", "source_objects", "runtime_semantics", "access"]:
        if not manifest.get(field) is Dictionary: return "missing_dictionary:" + field
    for field in RIG_FIELDS:
        if field not in ["physical_contract", "runtime_semantics", "access", "boom", "cockpit_camera_pitch"] and not manifest.get(field) is Array: return "missing_array:" + field
    if reference == "kc46a":
        if not manifest.get("boom") is Dictionary: return "invalid_boom_dictionary"
    elif not manifest.get("boom") is Array or not manifest.boom.is_empty(): return "invalid_empty_boom_array"
    if not number(manifest.get("cockpit_camera_pitch")): return "invalid_cockpit_camera_pitch"
    if not FileAccess.file_exists(MECHANICS_PATH): return "missing_mechanics_contract"
    if identity.mechanics_contract_sha256 != MECHANICS_SHA256 or FileAccess.get_sha256(MECHANICS_PATH) != MECHANICS_SHA256: return "mechanics_identity_mismatch"
    var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(MECHANICS_PATH))
    if not parsed is Dictionary or not parsed.get("references") is Dictionary or not finite_tree(parsed): return "invalid_mechanics_contract"
    if parsed.get("schema") != "jet_source086.frozen_mechanics.v1": return "wrong_mechanics_schema"
    if parsed.references.size() != REFERENCES.size(): return "wrong_mechanics_references"
    for other_reference in REFERENCES:
        if not parsed.references.get(other_reference) is Dictionary: return "missing_reference_contract"
    var expected: Dictionary = parsed.references[reference]
    for field in RIG_FIELDS:
        if not manifest.has(field) or not expected.has(field) or not exact_equal(manifest[field], expected[field]): return "mechanical_contract_changed:" + field
    if not expected.get("exports") is Dictionary or expected.exports.is_empty(): return "missing_export_contract"
    if manifest.exports.size() != expected.exports.size(): return "wrong_export_count"
    if not identity.get("export_groups") is Array or identity.export_groups.size() != expected.exports.size(): return "wrong_frozen_groups"
    for group in expected.exports:
        if group not in identity.export_groups: return "wrong_frozen_groups"
    var seen_owners: Dictionary = {}
    var used_roles: Dictionary = {}
    for group: String in expected.exports:
        if group.is_empty() or "/" in group or "\\" in group or ".." in group: return "invalid_export_group"
        if not manifest.exports.get(group) is Dictionary: return "missing_export:" + group
        var item: Dictionary = manifest.exports[group]
        for field in item:
            if field not in GROUP_RIG_FIELDS and field not in GEOMETRY_FIELDS: return "unclassified_export_field:" + group + ":" + str(field)
        var rig: Dictionary = {}
        for field in GROUP_RIG_FIELDS:
            if item.has(field): rig[field] = item[field]
        if not exact_equal(rig, expected.exports[group]): return "export_rig_changed:" + group
        if not numbers(item.get("pivot_game_xyz"), 3) or not numbers(item.get("attach_offset_game_xyz"), 3): return "invalid_pivot:" + group
        for axis in 3:
            if absf(float(item.pivot_game_xyz[axis]) + float(item.attach_offset_game_xyz[axis])) > 0.000001: return "inverse_pivot_mismatch:" + group
        for flag in ["assembly_only", "allow_empty"]:
            if item.has(flag) and (not item[flag] is bool or item[flag]): return "unexpected_empty_jet_export:" + group
        if item.get("file") != reference + "_" + group + "086.glb": return "wrong_export_path:" + group
        if not hash_valid(item.get("sha256")) or not integer_number(item.get("bytes"), 1): return "invalid_export_identity:" + group
        if not integer_number(item.get("triangles"), 1) or not integer_number(item.get("export_meshes"), 1): return "empty_export:" + group
        if not item.get("materials") is Array or item.materials.is_empty(): return "missing_materials:" + group
        var group_roles: Dictionary = {}
        for role in item.materials:
            if not role is String or group_roles.has(role) or not manifest.materials.has(role): return "missing_or_duplicate_material_recipe:" + group
            group_roles[role] = true
            used_roles[role] = true
        if not item.get("source_objects") is Array or item.source_objects.is_empty(): return "missing_source_owners:" + group
        var owner_triangles := 0
        var owner_roles: Dictionary = {}
        for owner_value in item.source_objects:
            if not owner_value is String or owner_value.is_empty() or seen_owners.has(owner_value): return "duplicate_or_invalid_source_owner:" + group
            var owner_name: String = owner_value
            if not manifest.source_objects.get(owner_name) is Dictionary: return "missing_source_owner:" + owner_name
            var owner: Dictionary = manifest.source_objects[owner_name]
            if owner.get("runtime_export") != group: return "wrong_source_owner_group:" + owner_name
            if not integer_number(owner.get("triangles"), 1) or not integer_number(owner.get("source_vertices"), 1): return "invalid_source_owner_count:" + owner_name
            if not owner.get("materials") is Array or owner.materials.is_empty(): return "missing_source_owner_materials:" + owner_name
            for owner_role in owner.materials:
                if not owner_role is String or owner_role not in item.materials: return "wrong_source_owner_material:" + owner_name
                owner_roles[owner_role] = true
            if not owner.get("object_matrix") is Array or owner.object_matrix.size() != 4: return "invalid_source_owner_matrix:" + owner_name
            for row in owner.object_matrix:
                if not numbers(row, 4): return "invalid_source_owner_matrix:" + owner_name
            owner_triangles += int(owner.triangles)
            seen_owners[owner_name] = true
        if owner_triangles != int(item.triangles): return "source_triangle_ledger_mismatch:" + group
        if owner_roles.size() != item.materials.size(): return "source_material_ledger_mismatch:" + group
        var counters: Variant = item.get("tangent_canonicalization")
        if not counters is Dictionary or counters.size() != 3: return "invalid_tbn_provenance:" + group
        for field in ["gram_schmidt_adjusted_vertices", "fallback_vertices", "evaluated_source_normals_restored"]:
            if not integer_number(counters.get(field)): return "invalid_tbn_provenance:" + group
    if seen_owners.size() != manifest.source_objects.size(): return "unexported_source_owner"
    if used_roles.size() != manifest.materials.size(): return "unexported_material_recipe"
    for role: String in manifest.materials:
        if not manifest.materials[role] is Dictionary: return "invalid_material_recipe:" + role
        var recipe: Dictionary = manifest.materials[role]
        if not numbers(recipe.get("color_rgba"), 4): return "invalid_material_color:" + role
        for channel in recipe.color_rgba:
            if float(channel) < 0.0 or float(channel) > 1.0: return "material_color_out_of_range:" + role
        if recipe.get("color_space") != "linear": return "wrong_material_color_space:" + role
        for field in ["roughness", "metallic", "normal_scale"]:
            if not number(recipe.get(field)) or float(recipe[field]) < 0.0: return "invalid_material_factor:" + role
        if float(recipe.roughness) > 1.0 or float(recipe.metallic) > 1.0: return "material_factor_out_of_range:" + role
        for field in ["double_sided", "transparent", "texture_repeat"]:
            if not recipe.get(field) is bool: return "invalid_material_flag:" + role
        if recipe.has("runtime_shader"): return "unexpected_runtime_shader:" + role
        for field in ["albedo_texture", "normal_texture", "orm_texture"]:
            if recipe.has(field) and (not recipe[field] is String or not manifest.texture_dependencies.has(recipe[field])): return "unhashed_texture:" + role
    return validate_lights(manifest)

static func verify_assets(manifest: Dictionary, reference: String, directory: String, identity: Dictionary) -> String:
    if directory != DIRECTORY + reference + "/": return "wrong_source_directory"
    var error := validate(manifest, reference, identity)
    if not error.is_empty(): return error
    var manifest_path := directory + "manifest.json"
    if not FileAccess.file_exists(manifest_path) or FileAccess.get_sha256(manifest_path) != str(identity.manifest_sha256): return "manifest_identity_mismatch"
    if not exact_equal(JSON.parse_string(FileAccess.get_file_as_string(manifest_path)), manifest): return "manifest_file_content_mismatch"
    for group: String in manifest.exports:
        var item: Dictionary = manifest.exports[group]
        var asset := directory + str(item.file)
        error = Portable152.verify_identity(asset, str(item.sha256))
        if not error.is_empty(): return "export_identity:" + group + ":" + error
        if Portable152.is_payload_mode():
            # This remains the original GLB size predicate, checked against certified source facts.
            var facts152 := Portable152.source_descriptor_text(asset, str(item.sha256))
            if not str(facts152.get("error", "missing_source_facts")).is_empty(): return "unreadable_export:" + group + ":" + str(facts152.get("error", "missing_source_facts"))
            if int(facts152.get("source_bytes", -1)) != int(item.bytes): return "export_size_mismatch:" + group
        else:
            var handle := FileAccess.open(asset, FileAccess.READ)
            if handle == null: return "unreadable_export:" + group
            var byte_count := handle.get_length()
            handle.close()
            if byte_count != int(item.bytes): return "export_size_mismatch:" + group
    for texture: String in manifest.texture_dependencies:
        if not texture.begins_with("res://assets/") or ".." in texture.split("/") or "\\" in texture or not hash_valid(manifest.texture_dependencies[texture]): return "invalid_texture_path"
        error = Portable152.verify_identity(texture, str(manifest.texture_dependencies[texture]))
        if not error.is_empty(): return "texture_identity:" + texture + ":" + error
    return ""
