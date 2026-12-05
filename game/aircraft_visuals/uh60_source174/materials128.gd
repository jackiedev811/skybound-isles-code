extends RefCounted
const Portable152 = preload("res://aircraft_visuals/portable_resource_contract152.gd")
## Exact typed recipe readback. Native float32 exceptions are the proven126 list.
const SKIP_PROPERTIES := ["script", "resource_path", "resource_name", "resource_local_to_scene", "next_pass"]
const FLOAT32_PROPERTIES := ["anisotropy", "ao_light_affect", "clearcoat", "clearcoat_roughness", "distance_fade_max_distance", "distance_fade_min_distance", "emission_energy_multiplier", "fov_override", "grow_amount", "heightmap_scale", "metallic", "metallic_specular", "msdf_outline_size", "msdf_pixel_range", "normal_scale", "point_size", "proximity_fade_distance", "refraction_scale", "rim", "rim_tint", "roughness", "stencil_outline_thickness", "subsurf_scatter_strength", "subsurf_scatter_transmittance_boost", "subsurf_scatter_transmittance_depth", "uv1_triplanar_sharpness", "uv2_triplanar_sharpness", "z_clip_scale"]
const NULL_TEXT := "<Object#null>"
var error128 := ""
var textures: Dictionary = {}
var texture_rows: Dictionary = {}
var readbacks128: Dictionary = {}

func configure128(rows: Array) -> String:
	error128 = ""; textures.clear(); texture_rows.clear(); readbacks128.clear()
	for row: Dictionary in rows:
		var path := str(row.path)
		var identity_error152 := Portable152.verify_identity(path, str(row.source_sha256))
		if not identity_error152.is_empty(): return "texture_source_hash:" + path + ":" + identity_error152
		var texture := load(path) as Texture2D
		if texture == null or not texture is CompressedTexture2D: return "texture_import_type:" + path
		if texture.get_width() != int(row.size[0]) or texture.get_height() != int(row.size[1]): return "texture_size:" + path
		textures[int(row.id)] = texture; texture_rows[int(row.id)] = row
	return ""

func restore128(value: Variant, kind: int, label: String) -> Variant:
	match kind:
		TYPE_COLOR:
			if value is Array and value.size() == 4: return Color(value[0], value[1], value[2], value[3])
		TYPE_VECTOR2:
			if value is Array and value.size() == 2: return Vector2(value[0], value[1])
		TYPE_VECTOR3:
			if value is Array and value.size() == 3: return Vector3(value[0], value[1], value[2])
		TYPE_VECTOR4:
			if value is Array and value.size() == 4: return Vector4(value[0], value[1], value[2], value[3])
		TYPE_OBJECT:
			if value == NULL_TEXT: return null
		TYPE_INT: return int(value)
		TYPE_FLOAT: return float(value)
		TYPE_BOOL:
			if value is bool: return value
		TYPE_STRING, TYPE_STRING_NAME, TYPE_DICTIONARY, TYPE_ARRAY: return value
	error128 = "recipe_type:" + label
	return null

func serial128(value: Variant) -> Variant:
	if value == null: return NULL_TEXT
	if value is Color: return [value.r, value.g, value.b, value.a]
	if value is Vector2: return [value.x, value.y]
	if value is Vector3: return [value.x, value.y, value.z]
	if value is Vector4: return [value.x, value.y, value.z, value.w]
	return value

func same128(a: Variant, b: Variant) -> bool:
	if a is Dictionary and b is Dictionary:
		if a.size() != b.size(): return false
		for key: Variant in a:
			if not b.has(key) or not same128(a[key], b[key]): return false
		return true
	if a is Array and b is Array:
		if a.size() != b.size(): return false
		for i: int in a.size():
			if not same128(a[i], b[i]): return false
		return true
	return a == b

func build_live128(record: Dictionary, live_texture: Texture2D) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.resource_name = str(record.name)
	if int(record.next_pass_material_id) != -1:
		error128 = "live_next_pass"; return null
	var types: Dictionary = {}
	for prop: Dictionary in material.get_property_list(): types[str(prop.name)] = int(prop.type)
	for key: String in record.properties:
		if key.begins_with("metadata/"):
			material.set_meta(key.trim_prefix("metadata/"), record.properties[key].duplicate(true))
		elif not types.has(key):
			error128 = "live_unknown_property:" + key; return null
		else:
			material.set(key, restore128(record.properties[key], int(types[key]), key))
	for key: String in record.textures:
		if int(record.textures[key]) != 0 or key != "albedo_texture":
			error128 = "live_texture_recipe:" + key; return null
		material.set(key, live_texture)
	material.next_pass = null
	if not error128.is_empty(): return null
	return material

func inspect128(material: Material, recipe: Dictionary, label: String, live_texture: Texture2D = null, detail_override: Variant = null) -> String:
	if not material is StandardMaterial3D: return "material_type:" + label
	if material.get_script() != null or material.next_pass != null or int(recipe.next_pass_material_id) != -1: return "material_script_or_next_pass:" + label
	if material.resource_name != str(recipe.name): return "material_name:" + label
	var observed: Dictionary = {}; var values: Dictionary = {}; var f64_differences: Dictionary = {}; var property_count := 0
	for prop: Dictionary in material.get_property_list():
		var key := str(prop.name); var kind := int(prop.type)
		if (int(prop.usage) & PROPERTY_USAGE_STORAGE) == 0 or key in SKIP_PROPERTIES: continue
		observed[key] = true; property_count += 1
		var actual: Variant = material.get(key)
		if recipe.textures.has(key):
			var id := int(recipe.textures[key]); var expected_texture: Texture2D = live_texture if id == 0 else textures.get(id) as Texture2D
			if expected_texture == null or not actual is Texture2D: return "material_texture_missing:" + label + "/" + key
			if id == 0:
				if actual != expected_texture or not actual is ViewportTexture: return "live_texture_identity:" + label
			else:
				if actual.resource_path != expected_texture.resource_path or actual.get_width() != expected_texture.get_width() or actual.get_height() != expected_texture.get_height(): return "material_texture_identity:" + label + "/" + key
			values[key] = {"texture_id": id, "resource_path": actual.resource_path}
			continue
		if not recipe.properties.has(key): return "material_extra_property:" + label + "/" + key
		var original: Variant = recipe.properties[key]
		var expected: Variant = restore128(original, kind, label + "/" + key)
		if not error128.is_empty(): return error128
		if kind == TYPE_FLOAT:
			if key not in FLOAT32_PROPERTIES: return "unproven_scalar_width:" + label + "/" + key
			expected = PackedFloat32Array([float(original)])[0]
		if key == "detail_enabled" and detail_override != null: expected = bool(detail_override)
		var actual_json: Variant = serial128(actual); var expected_json: Variant = serial128(expected)
		if not same128(actual_json, expected_json) or JSON.stringify(actual_json, "", true, true) != JSON.stringify(expected_json, "", true, true): return "material_property:" + label + "/" + key
		if not same128(actual_json, original): f64_differences[key] = {"original_parsed_f64": original, "actual_native": actual_json}
		values[key] = actual_json
	for key: String in recipe.properties:
		if not observed.has(key): return "material_missing_property:" + label + "/" + key
	for key: String in recipe.textures:
		if not observed.has(key): return "material_missing_texture:" + label + "/" + key
	readbacks128[label] = {"property_count": property_count, "state_sha256": JSON.stringify(values, "", true, true).sha256_text(), "parsed_f64_differences": f64_differences, "detail_distance_override": detail_override}
	return ""

func clear128() -> void:
	textures.clear(); texture_rows.clear(); readbacks128.clear(); error128 = ""
