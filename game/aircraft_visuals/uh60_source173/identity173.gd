extends RefCounted
const Portable152 = preload("res://aircraft_visuals/portable_resource_contract152.gd")
const CONTRACT_PATH := "res://assets/original/uh60_master173/CONTRACT173.json"
const CONTRACT_SHA256 := "a4f27362a517cc6d53a372c1e7e4eaef0c45e43897d3e0bf1e80ca5fdba719a9"
const SOURCE_SHA256 := "1d2208dacc64e908c8a57219cb62266aecef4b0c97ccd42f816e31379b8b3db9"
const EXPORT_MANIFEST_SHA256 := "1fa36f55f9c0a6f140157f3a47df47cd83cc115ad41ae97d032fff3380c70ad0"

const MANIFEST_PATH151 := "res://assets/original/uh60_master173/manifest173.json"
const MANIFEST_SHA151 := "da544557cd4172c507b5383cb26e339a1ddaadb112ea66ede36f2925d9969e99"
const SOURCE150_SHA151 := "d75c7f94b085a8a1889fb4b37604b089e8302376ee9600c893332520c5b9c98b"

static func envelope151() -> Dictionary:
	if not FileAccess.file_exists(MANIFEST_PATH151) or FileAccess.get_sha256(MANIFEST_PATH151) != MANIFEST_SHA151: return {}
	var result: Variant = JSON.parse_string(FileAccess.get_file_as_string(MANIFEST_PATH151))
	if not result is Dictionary or result.get("schema", "") != "uh60.refinement173.runtime_manifest.v1": return {}
	if result.get("source150_identity", {}).get("sha256", "") != SOURCE150_SHA151: return {}
	if result.get("source173_identity", {}).get("sha256", "") != SOURCE_SHA256: return {}
	return result

static func runtime_config151() -> Dictionary:
	var envelope := envelope151()
	if envelope.is_empty(): return {}
	var config: Dictionary = envelope.runtime_config.duplicate(true)
	config["manifest_sha256"] = MANIFEST_SHA151
	return config

static func verify_providers151() -> String:
	var envelope := envelope151()
	if envelope.is_empty(): return "manifest151_identity"
	for collection: String in ["texture_provider_pins", "runtime_data_pins"]:
		for row: Dictionary in envelope[collection]:
			var path := str(row.resource_path)
			if collection == "texture_provider_pins":
				if not path.begins_with("res://"): return "provider_hash:" + path
				var identity_error152 := Portable152.verify_identity(path, str(row.sha256))
				if not identity_error152.is_empty(): return "provider_hash:" + path + ":" + identity_error152
				if Portable152.is_payload_mode():
					# Source-provider length is certified; selected platform texture bytes/type are verified by the helper.
					var facts152 := Portable152.source_descriptor_text(path, str(row.sha256))
					if not str(facts152.get("error", "missing_source_facts")).is_empty(): return "provider_bytes:" + path + ":" + str(facts152.get("error", "missing_source_facts"))
					if int(facts152.get("source_bytes", -1)) != int(row.bytes): return "provider_bytes:" + path
					continue
			# Runtime JSON and all source-mode provider lengths retain their direct raw-byte checks.
			if not path.begins_with("res://") or not FileAccess.file_exists(path) or FileAccess.get_sha256(path) != str(row.sha256): return "provider_hash:" + path
			var file := FileAccess.open(path, FileAccess.READ)
			if file == null or file.get_length() != int(row.bytes): return "provider_bytes:" + path
	return ""

static func hash_bytes151(bytes: PackedByteArray) -> String:
	var context := HashingContext.new(); context.start(HashingContext.HASH_SHA256)
	context.update(bytes); return context.finish().hex_encode()

static func equal(a: Variant, b: Variant) -> bool:
	if typeof(a) != typeof(b): return false
	if a is Dictionary:
		if a.size() != b.size(): return false
		for key: Variant in a:
			if not b.has(key) or not equal(a[key], b[key]): return false
		return true
	if a is Array:
		if a.size() != b.size(): return false
		for i: int in a.size():
			if not equal(a[i], b[i]): return false
		return true
	return a == b

static func json_value(value: Variant) -> Variant:
	if value is Vector2 or value is Vector2i: return [value.x, value.y]
	if value is Vector3 or value is Vector3i: return [value.x, value.y, value.z]
	if value is Vector4 or value is Quaternion: return [value.x, value.y, value.z, value.w]
	if value is Color: return [value.r, value.g, value.b, value.a]
	if value is Basis: return [json_value(value.x), json_value(value.y), json_value(value.z)]
	if value is Transform3D: return {"origin":json_value(value.origin), "basis":json_value(value.basis)}
	if value is AABB: return {"position":json_value(value.position), "size":json_value(value.size)}
	if value is Dictionary:
		var result := {}
		for key: Variant in value: result[str(key)] = json_value(value[key])
		return result
	if value is Array or value is PackedVector3Array or value is PackedVector2Array or value is PackedInt32Array or value is PackedFloat32Array or value is PackedFloat64Array or value is PackedStringArray:
		var result: Array = []
		for item: Variant in value: result.append(json_value(item))
		return result
	if value is StringName or value is NodePath: return str(value)
	assert(not value is Object, "Live Object cannot enter evidence JSON")
	return value

static func approx_json(actual: Variant, expected: Variant, epsilon: float) -> bool:
	if (actual is float or actual is int) and (expected is float or expected is int):
		return absf(float(actual) - float(expected)) <= epsilon
	if actual is Dictionary and expected is Dictionary:
		if actual.size() != expected.size(): return false
		for key: Variant in expected:
			if not actual.has(key) or not approx_json(actual[key], expected[key], epsilon): return false
		return true
	if actual is Array and expected is Array:
		if actual.size() != expected.size(): return false
		for index: int in expected.size():
			if not approx_json(actual[index], expected[index], epsilon): return false
		return true
	return actual == expected

static func hash_value130(value: Variant) -> String:
	var hash := HashingContext.new(); assert(hash.start(HashingContext.HASH_SHA256) == OK)
	assert(hash.update(var_to_bytes(value)) == OK)
	return hash.finish().hex_encode()

static func relative_to_actor130(actor: Node3D, leaf: Node3D) -> Transform3D:
	var result := Transform3D.IDENTITY
	var node: Node = leaf
	while node != actor and node != null:
		if node is Node3D: result = node.transform * result
		node = node.get_parent()
	assert(node == actor)
	return result
