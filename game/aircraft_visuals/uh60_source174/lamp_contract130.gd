extends RefCounted
## Validates the authored JSON and the independently loaded scene. No base mesh imports.
const ROOT_NAME130 := "UH60CabinLampSource130"
const FIXTURE_NAME130 := "UH60CabinFixture130"
const LIGHT_NAME130 := "UH60CabinLamp130"
const SOURCE_MATERIAL_FIELDS130 := ["resource_name", "albedo_color", "metallic", "roughness", "emission_enabled", "emission", "emission_energy_multiplier", "normal_enabled", "heightmap_enabled", "anisotropy_enabled", "transparency", "cull_mode"]
const LIGHT_FIELDS130 := ["light_energy", "spot_range", "spot_angle", "spot_attenuation", "spot_angle_attenuation", "shadow_enabled"]
const SKIP_MATERIAL130 := ["script", "resource_path", "resource_local_to_scene"]
var evidence130: Dictionary = {}

static func read130(path: String) -> Dictionary:
	var value: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	return value if value is Dictionary else {}

static func vec130(value: Array) -> Vector3:
	return Vector3(float(value[0]), float(value[1]), float(value[2]))

static func same130(a: Variant, b: Variant, tolerance: float = 0.000003) -> bool:
	if a is float or a is int:
		return (b is float or b is int) and is_finite(float(a)) and is_finite(float(b)) and absf(float(a) - float(b)) <= tolerance
	if a is Vector3 and b is Vector3: return a.distance_to(b) <= tolerance
	if a is Vector2 and b is Vector2: return a.distance_to(b) <= tolerance
	if a is Color and b is Color: return absf(a.r-b.r) <= tolerance and absf(a.g-b.g) <= tolerance and absf(a.b-b.b) <= tolerance and absf(a.a-b.a) <= tolerance
	return a == b

static func finite_array130(value: Variant, size: int) -> bool:
	if not value is Array or value.size() != size: return false
	for number: Variant in value:
		if not (number is float or number is int) or not is_finite(float(number)): return false
	return true

static func light_transform130(descriptor: Dictionary) -> Transform3D:
	var light: Dictionary = descriptor.godot
	return Transform3D(Basis(vec130(light.basis_columns[0]), vec130(light.basis_columns[1]), vec130(light.basis_columns[2])), vec130(light.position))

func validate_sources130(geometry: Dictionary, descriptor: Dictionary, master_path: String, master_sha256: String) -> String:
	if geometry.get("schema", "") != "uh60.cabin_fixture_geometry130.v1": return "geometry_schema"
	if descriptor.get("schema", "") != "uh60.cabin_lamp130.v1": return "descriptor_schema"
	for source: Dictionary in [geometry, descriptor]:
		if not source.get("source_master") is Dictionary: return "source_master_record"
		if source.source_master.get("path", "") != master_path or source.source_master.get("sha256", "") != master_sha256: return "source_master_identity"
	# The pinned151 manifest supplies opaque source identity; the authoring file is not a runtime dependency.
	if master_sha256.length() != 64 or master_path.is_empty(): return "source_master_identity"
	if geometry.get("mesh_name", "") != FIXTURE_NAME130 or geometry.get("object_name", "") != FIXTURE_NAME130 or geometry.get("coordinate_frame", "") != "aircraft_local_godot": return "geometry_identity"
	if not geometry.get("transform") is Dictionary: return "geometry_transform_type"
	var source_transform: Dictionary = geometry.transform
	if not finite_array130(source_transform.get("origin"), 3) or not source_transform.get("basis_columns") is Array or source_transform.basis_columns.size() != 3: return "geometry_transform_shape"
	for column: Variant in source_transform.basis_columns:
		if not finite_array130(column, 3): return "geometry_transform_shape"
	# Compare the raw finite numeric scalars before any float32 Vector conversion.
	# JSON numbers are doubles, so no nested int/float Array equality is used.
	for component: int in 3:
		if float(source_transform.origin[component]) != 0.0: return "geometry_nonidentity_transform"
		for column: int in 3:
			var expected := 1.0 if component == column else 0.0
			if float(source_transform.basis_columns[column][component]) != expected: return "geometry_nonidentity_transform"
	if int(geometry.get("cast_shadow", -1)) != 1 or int(geometry.get("layers", -1)) != 1: return "geometry_visibility_contract"
	if not geometry.get("counts") is Dictionary: return "geometry_counts_type"
	for count_key: String in ["meshes", "surfaces", "triangles", "vertices"]:
		if int(geometry.counts.get(count_key, -1)) != int({"meshes":1,"surfaces":2,"triangles":20,"vertices":60}[count_key]): return "geometry_count:" + count_key
	if not geometry.get("surfaces") is Array or geometry.surfaces.size() != 2: return "source_surface_count"
	var surface_number := 0
	for item: Variant in geometry.surfaces:
		if not item is Dictionary: return "source_surface_type"
		var surface: Dictionary = item
		var expected_vertices := 54 if surface_number == 0 else 6
		if int(surface.get("surface", -1)) != surface_number or int(surface.get("vertices", -1)) != expected_vertices or int(surface.get("triangles", -1)) * 3 != expected_vertices: return "source_surface_counts"
		for field: String in ["positions", "normals", "uv", "tangents", "indices"]:
			if not surface.get(field) is Array or surface[field].size() != expected_vertices: return "source_attribute_count:" + field
		for vertex: int in expected_vertices:
			if not finite_array130(surface.positions[vertex], 3) or not finite_array130(surface.normals[vertex], 3) or not finite_array130(surface.uv[vertex], 2) or not finite_array130(surface.tangents[vertex], 4): return "source_attribute_nonfinite_or_shape"
			var normal := vec130(surface.normals[vertex]); var tangent := vec130(surface.tangents[vertex].slice(0, 3))
			if absf(normal.length()-1.0) > .00001 or absf(tangent.length()-1.0) > .00001 or absf(normal.dot(tangent)) > .00001 or absf(absf(float(surface.tangents[vertex][3]))-1.0) > .000001: return "source_tangent_frame"
			var index: Variant = surface.indices[vertex]
			if not (index is int or index is float) or float(index) != float(int(index)) or int(index) < 0 or int(index) >= expected_vertices: return "source_index"
		for triangle: int in int(surface.triangles):
			var ia := int(surface.indices[triangle*3]); var ib := int(surface.indices[triangle*3+1]); var ic := int(surface.indices[triangle*3+2])
			var a := vec130(surface.positions[ia]); var b := vec130(surface.positions[ib]); var c := vec130(surface.positions[ic])
			var cross := (b-a).cross(c-a)
			if cross.length() <= 0.00000001 or cross.normalized().dot(vec130(surface.normals[ia])) > -.999: return "source_clockwise_or_degenerate_triangle"
			var ua := Vector2(float(surface.uv[ia][0]),float(surface.uv[ia][1])); var ub := Vector2(float(surface.uv[ib][0]),float(surface.uv[ib][1])); var uc := Vector2(float(surface.uv[ic][0]),float(surface.uv[ic][1]))
			if absf((ub-ua).cross(uc-ua)) <= 0.000000001: return "source_degenerate_uv"
		if not surface.get("material") is Dictionary or surface.get("material_name", "") != surface.material.get("resource_name", ""): return "source_material_identity"
		var recipe: Dictionary = surface.material
		for field: String in SOURCE_MATERIAL_FIELDS130:
			if not recipe.has(field): return "source_material_field:" + field
		for field: String in recipe:
			if field not in SOURCE_MATERIAL_FIELDS130: return "source_material_unknown_field:" + field
		for scalar: String in ["metallic", "roughness", "emission_energy_multiplier"]:
			if not (recipe[scalar] is float or recipe[scalar] is int) or not is_finite(float(recipe[scalar])): return "source_material_scalar:" + scalar
		if not finite_array130(recipe.albedo_color, 4) or not finite_array130(recipe.emission, 4): return "source_material_color"
		if recipe.normal_enabled != false or recipe.heightmap_enabled != false or recipe.anisotropy_enabled != false or int(recipe.transparency) != 0 or int(recipe.cull_mode) != 0: return "source_material_recipe_scope"
		surface_number += 1
	if descriptor.get("object_name", "") != LIGHT_NAME130 or not descriptor.get("godot") is Dictionary: return "light_identity"
	var light: Dictionary = descriptor.godot
	if light.get("class", "") != "SpotLight3D" or not finite_array130(light.get("position"), 3) or not finite_array130(light.get("color"), 3): return "light_source_shape"
	if not light.get("basis_columns") is Array or light.basis_columns.size() != 3: return "light_source_basis"
	for column: Variant in light.basis_columns:
		if not finite_array130(column, 3): return "light_source_basis"
	var approved: Dictionary = {"light_energy":.35,"spot_range":2.6,"spot_angle":75.0,"spot_attenuation":1.0,"spot_angle_attenuation":1.0,"shadow_enabled":true}
	for field: String in LIGHT_FIELDS130:
		if not light.has(field) or not same130(light[field], approved[field]): return "light_source_approved_value:" + field
	if not same130(vec130(light.position), Vector3(0,.82,1)) or not same130(vec130(light.color), Vector3.ONE): return "light_source_position_or_color"
	if not light_transform130(descriptor).basis.is_equal_approx(Basis(Vector3.RIGHT, Vector3(0,0,-1), Vector3.UP)): return "light_source_orientation"
	return ""

func material130(recipe: Dictionary) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	for property: String in recipe:
		var value: Variant = recipe[property]
		if property in ["albedo_color", "emission"]: value = Color(float(value[0]),float(value[1]),float(value[2]),float(value[3]))
		material.set(property, value)
	return material

func make_scene130(geometry: Dictionary, descriptor: Dictionary, geometry_sha: String, descriptor_sha: String, master_sha: String) -> Node3D:
	var root := Node3D.new(); root.name = ROOT_NAME130
	root.set_meta("source_geometry_sha256", geometry_sha); root.set_meta("source_descriptor_sha256", descriptor_sha); root.set_meta("source_master_sha256", master_sha)
	var node := MeshInstance3D.new(); node.name = FIXTURE_NAME130
	var mesh := ArrayMesh.new(); mesh.resource_name = str(geometry.mesh_name)
	for surface: Dictionary in geometry.surfaces:
		var arrays: Array = []; arrays.resize(Mesh.ARRAY_MAX)
		var vertices := PackedVector3Array(); var normals := PackedVector3Array(); var uv := PackedVector2Array(); var tangents := PackedFloat32Array()
		for index: int in surface.positions.size():
			vertices.append(vec130(surface.positions[index])); normals.append(vec130(surface.normals[index])); uv.append(Vector2(float(surface.uv[index][0]),float(surface.uv[index][1])))
			for component: Variant in surface.tangents[index]: tangents.append(float(component))
		arrays[Mesh.ARRAY_VERTEX] = vertices; arrays[Mesh.ARRAY_NORMAL] = normals; arrays[Mesh.ARRAY_TEX_UV] = uv; arrays[Mesh.ARRAY_TANGENT] = tangents; arrays[Mesh.ARRAY_INDEX] = PackedInt32Array(surface.indices)
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		mesh.surface_set_material(int(surface.surface), material130(surface.material))
	node.mesh = mesh; node.cast_shadow = int(geometry.cast_shadow); node.layers = int(geometry.layers)
	root.add_child(node); node.owner = root
	var light := SpotLight3D.new(); light.name = LIGHT_NAME130; light.transform = light_transform130(descriptor)
	light.light_color = Color(float(descriptor.godot.color[0]), float(descriptor.godot.color[1]), float(descriptor.godot.color[2]), 1.0)
	for field: String in LIGHT_FIELDS130: light.set(field, descriptor.godot[field])
	root.add_child(light); light.owner = root
	return root

func inspect130(root: Node3D, geometry: Dictionary, descriptor: Dictionary, geometry_sha: String, descriptor_sha: String, master_sha: String) -> String:
	evidence130 = {}
	if root.get_class() != "Node3D" or root.get_script() != null or str(root.name) != ROOT_NAME130 or root.transform != Transform3D.IDENTITY or not root.visible or root.get_child_count() != 2: return "scene_root"
	if root.get_meta("source_geometry_sha256", "") != geometry_sha or root.get_meta("source_descriptor_sha256", "") != descriptor_sha or root.get_meta("source_master_sha256", "") != master_sha: return "scene_source_pins"
	var fixture := root.get_node_or_null(NodePath(FIXTURE_NAME130)) as MeshInstance3D
	var light := root.get_node_or_null(NodePath(LIGHT_NAME130)) as SpotLight3D
	if fixture == null or light == null or fixture.get_child_count() != 0 or light.get_child_count() != 0 or fixture.get_script() != null or light.get_script() != null: return "scene_children"
	if fixture.transform != Transform3D.IDENTITY or not fixture.visible or fixture.cast_shadow != int(geometry.cast_shadow) or fixture.layers != int(geometry.layers) or fixture.material_override != null or fixture.material_overlay != null: return "fixture_node"
	if not fixture.mesh is ArrayMesh or fixture.mesh.get_surface_count() != 2: return "fixture_array_mesh"
	var mesh := fixture.mesh as ArrayMesh; var surfaces: Array = []
	for surface: Dictionary in geometry.surfaces:
		var si := int(surface.surface)
		if mesh.surface_get_primitive_type(si) != Mesh.PRIMITIVE_TRIANGLES or fixture.get_surface_override_material(si) != null: return "fixture_surface_type"
		var arrays: Array = mesh.surface_get_arrays(si); var vertices: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]; var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]; var uv: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]; var tangents: PackedFloat32Array = arrays[Mesh.ARRAY_TANGENT]; var indices: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
		for unused: int in [Mesh.ARRAY_COLOR, Mesh.ARRAY_TEX_UV2, Mesh.ARRAY_CUSTOM0, Mesh.ARRAY_CUSTOM1, Mesh.ARRAY_CUSTOM2, Mesh.ARRAY_CUSTOM3, Mesh.ARRAY_BONES, Mesh.ARRAY_WEIGHTS]:
			if arrays[unused] != null and arrays[unused].size() > 0: return "fixture_unapproved_attribute"
		var count := int(surface.vertices)
		if vertices.size() != count or normals.size() != count or uv.size() != count or tangents.size() != count*4 or indices.size() != count: return "fixture_attribute_cardinality"
		var max_normal_error := 0.0; var max_tangent_error := 0.0
		for vi: int in count:
			if not same130(vertices[vi], vec130(surface.positions[vi])) or not same130(uv[vi], Vector2(float(surface.uv[vi][0]),float(surface.uv[vi][1]))) or indices[vi] != int(surface.indices[vi]): return "fixture_position_uv_index:" + str(si) + "/" + str(vi)
			var source_normal := vec130(surface.normals[vi]); var source_tangent := vec130(surface.tangents[vi].slice(0,3)); var tangent := Vector3(tangents[vi*4],tangents[vi*4+1],tangents[vi*4+2])
			if not normals[vi].is_finite() or not tangent.is_finite(): return "fixture_nonfinite_direction"
			max_normal_error = maxf(max_normal_error, normals[vi].distance_to(source_normal)); max_tangent_error = maxf(max_tangent_error, tangent.distance_to(source_tangent))
			# Godot stores direction attributes as packed octahedral normals/tangents.
			if normals[vi].distance_to(source_normal) > .00015 or tangent.distance_to(source_tangent) > .00015 or absf(normals[vi].dot(tangent)) > .0003 or not same130(tangents[vi*4+3], float(surface.tangents[vi][3])): return "fixture_normal_tangent:" + str(si) + "/" + str(vi)
		var actual := mesh.surface_get_material(si) as StandardMaterial3D
		if actual == null: return "fixture_material_type"
		var expected := material130(surface.material); var properties: Dictionary = {}
		for property: Dictionary in expected.get_property_list():
			var key := str(property.name)
			if (int(property.usage) & PROPERTY_USAGE_STORAGE) == 0 or key in SKIP_MATERIAL130: continue
			if not same130(actual.get(key), expected.get(key)): return "fixture_material_property:" + str(si) + "/" + key
			properties[key] = serial130(actual.get(key))
		surfaces.append({"surface":si,"vertices":count,"triangles":indices.size()/3,"all_positions_normals_uv_tangents_indices_checked":true,"max_normal_error":max_normal_error,"max_tangent_error":max_tangent_error,"material_properties":properties})
	if not light.transform.is_equal_approx(light_transform130(descriptor)) or not light.visible: return "light_transform_or_visibility"
	var color := Color(float(descriptor.godot.color[0]),float(descriptor.godot.color[1]),float(descriptor.godot.color[2]),1.0)
	if not same130(light.light_color, color): return "light_color"
	for field: String in LIGHT_FIELDS130:
		if not same130(light.get(field), descriptor.godot[field]): return "light_property:" + field
	var defaults := SpotLight3D.new()
	for property: String in ["light_indirect_energy", "light_volumetric_fog_energy", "light_specular", "light_negative", "light_cull_mask", "light_bake_mode", "shadow_bias", "shadow_normal_bias", "shadow_reverse_cull_face", "shadow_transmittance_bias", "shadow_opacity", "distance_fade_enabled", "editor_only"]:
		if not same130(light.get(property), defaults.get(property)):
			defaults.free(); return "light_unapproved_property:" + property
	defaults.free()
	evidence130 = {"meshes":1,"surfaces":surfaces,"triangles":20,"vertices":60,"light":light_readback130(light),"source_geometry_sha256":geometry_sha,"source_descriptor_sha256":descriptor_sha,"source_master_sha256":master_sha}
	return ""

static func serial130(value: Variant) -> Variant:
	if value is Color: return [value.r,value.g,value.b,value.a]
	if value is Vector2: return [value.x,value.y]
	if value is Vector3: return [value.x,value.y,value.z]
	if value is Object: return null if value == null else str(value.get_class())
	return value

static func light_readback130(light: SpotLight3D) -> Dictionary:
	if not is_instance_valid(light): return {}
	var result: Dictionary = {"class":light.get_class(),"name":str(light.name),"position":serial130(light.position),"basis_columns":[serial130(light.basis.x),serial130(light.basis.y),serial130(light.basis.z)],"direction_aircraft":serial130(-light.basis.z),"color":serial130(light.light_color),"visible":light.visible}
	for property: Dictionary in light.get_property_list():
		var key := str(property.name)
		if key.begins_with("light_") or key.begins_with("spot_") or key.begins_with("shadow_") or key.begins_with("distance_fade") or key == "editor_only": result[key] = serial130(light.get(key))
	return result
