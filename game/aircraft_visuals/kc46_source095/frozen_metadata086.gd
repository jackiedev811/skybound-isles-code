extends RefCounted
## KC46 has no correction entries in the proven086/091 metadata restorer.
## Preserve its exact value/type; no A320/B747 dependency or numeric repair.
static func restore(_reference: String, _node_name: String, _key: String, value: Variant) -> Variant:
    return value
