extends RefCounted
## Only scalar metadata proven lossy in the frozen085 JSON serialization.
## Provenance: qa/METADATA_PRECISION086.json. All other values remain unchanged.
const A320 = preload("contracts/a320_base.gd")
const FLOAT32_APERTURE_FIELDS = {
    "forward_passenger":["height","z"], "aft_passenger":["height","z"],
    "forward_service":["height","z"], "aft_service":["height","z"],
    "forward_hold":["width","z"], "aft_hold":["width","z"]
}
const HOLD_ANGLES = {
    "a320_200":{"forward_hold":2.379252350193709,"aft_hold":2.379252350193709},
    "b747_8i":{"forward_hold":2.429267767223995,"aft_hold":2.7071238924895997}
}

static func restore(reference: String, node_name: String, key: String, value: Variant) -> Variant:
    if key=="full_open_angle" and HOLD_ANGLES.has(reference) and HOLD_ANGLES[reference].has(node_name):
        return HOLD_ANGLES[reference][node_name]
    if key=="aperture" and reference=="a320_200" and value is Dictionary and FLOAT32_APERTURE_FIELDS.has(str(value.get("id",""))):
        var result: Dictionary=value.duplicate(true)
        for original: Dictionary in A320.doors():
            if str(original.id)==str(value.id):
                for field: String in FLOAT32_APERTURE_FIELDS[str(value.id)]: result[field]=original[field]
                return result
    return value
