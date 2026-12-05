extends RefCounted
## Batch086: geometry-free extraction of the frozen original static contract.
## Numeric literals, typed constructors, return types and absent keys are preserved.

const A320Base = preload("a320_base.gd")

static func geometry_contract(p:Dictionary)->Dictionary:
	var out:Dictionary=A320Base.geometry_contract(p)
	if out.is_empty():return out
	out.cockpit_eye=Vector3(-.53,.74,-14.59);out.reference_geometry_revision=2
	out["cockpit_datum_basis"]="Airbus APM 4-4-0-991-001-A01 approximate static eye; game nominal datum conversion. Local seats/panel/panes authored fit."
	out["cockpit_geometry_candidate"]=true
	out.collision_components.append_array(_photo_forebody_contacts())
	return out

static func _photo_forebody_contacts()->Array[Dictionary]:
	return [
		{"id":"fuselage","group":"fuselage","shape":"capsule","a":Vector3(0.4726,-0.3877,-15.6619),"b":Vector3(0.1104,-0.5688,-16.1645),"radius":0.7271},
		{"id":"fuselage","group":"fuselage","shape":"capsule","a":Vector3(-0.4726,-0.3877,-15.6619),"b":Vector3(-0.1104,-0.5688,-16.1645),"radius":0.7271},
		{"id":"fuselage","group":"fuselage","shape":"capsule","a":Vector3(0.7702,-0.9956,-13.9832),"b":Vector3(0.0303,-0.7320,-16.0899),"radius":0.8527},
		{"id":"fuselage","group":"fuselage","shape":"capsule","a":Vector3(-0.7702,-0.9956,-13.9832),"b":Vector3(-0.0303,-0.7320,-16.0899),"radius":0.8527},
		{"id":"fuselage","group":"fuselage","shape":"capsule","a":Vector3(0.3320,-0.6675,-15.2512),"b":Vector3(0.8772,-0.0871,-14.1105),"radius":1.1850},
		{"id":"fuselage","group":"fuselage","shape":"capsule","a":Vector3(-0.3320,-0.6675,-15.2512),"b":Vector3(-0.8772,-0.0871,-14.1105),"radius":1.1850},
		{"id":"fuselage","group":"fuselage","shape":"capsule","a":Vector3(0.0656,-0.7095,-15.1563),"b":Vector3(0.2947,-0.7685,-14.4927),"radius":1.2443},
		{"id":"fuselage","group":"fuselage","shape":"capsule","a":Vector3(-0.0656,-0.7095,-15.1563),"b":Vector3(-0.2947,-0.7685,-14.4927),"radius":1.2443},
		{"id":"fuselage","group":"fuselage","shape":"capsule","a":Vector3(0.2620,-0.1754,-13.7515),"b":Vector3(0.2945,-0.0495,-13.2799),"radius":1.7418},
		{"id":"fuselage","group":"fuselage","shape":"capsule","a":Vector3(-0.2620,-0.1754,-13.7515),"b":Vector3(-0.2945,-0.0495,-13.2799),"radius":1.7418},
		{"id":"fuselage","group":"fuselage","shape":"capsule","a":Vector3(0.1514,-0.4682,-14.2006),"b":Vector3(0.2288,-0.5594,-13.1878),"radius":1.5435},
		{"id":"fuselage","group":"fuselage","shape":"capsule","a":Vector3(-0.1514,-0.4682,-14.2006),"b":Vector3(-0.2288,-0.5594,-13.1878),"radius":1.5435},
		{"id":"fuselage","group":"fuselage","shape":"capsule","a":Vector3(0.2219,0.0937,-12.6038),"b":Vector3(0.0671,0.4151,-10.5114),"radius":1.7603},
		{"id":"fuselage","group":"fuselage","shape":"capsule","a":Vector3(-0.2219,0.0937,-12.6038),"b":Vector3(-0.0671,0.4151,-10.5114),"radius":1.7603},
		{"id":"fuselage","group":"fuselage","shape":"capsule","a":Vector3(0.3333,-0.0337,-12.6911),"b":Vector3(0.3730,0.0488,-8.8949),"radius":1.7195},
		{"id":"fuselage","group":"fuselage","shape":"capsule","a":Vector3(-0.3333,-0.0337,-12.6911),"b":Vector3(-0.3730,0.0488,-8.8949),"radius":1.7195},
		{"id":"fuselage","group":"fuselage","shape":"capsule","a":Vector3(0.0595,-0.2171,-13.5456),"b":Vector3(0.0679,-0.2907,-9.8616),"radius":1.8283},
		{"id":"fuselage","group":"fuselage","shape":"capsule","a":Vector3(-0.0595,-0.2171,-13.5456),"b":Vector3(-0.0679,-0.2907,-9.8616),"radius":1.8283},
		{"id":"fuselage","group":"fuselage","shape":"capsule","a":Vector3(0.1998,-0.7653,-15.5506),"b":Vector3(0.3505,0.6570,-13.8521),"radius":1.0598},
		{"id":"fuselage","group":"fuselage","shape":"capsule","a":Vector3(-0.1998,-0.7653,-15.5506),"b":Vector3(-0.3505,0.6570,-13.8521),"radius":1.0598},
		{"id":"fuselage","group":"fuselage","shape":"capsule","a":Vector3(0.3968,-0.6870,-15.4177),"b":Vector3(0.7846,0.1882,-14.1816),"radius":1.0781},
		{"id":"fuselage","group":"fuselage","shape":"capsule","a":Vector3(-0.3968,-0.6870,-15.4177),"b":Vector3(-0.7846,0.1882,-14.1816),"radius":1.0781},
		{"id":"fuselage","group":"fuselage","shape":"capsule","a":Vector3(0.2816,0.1805,-13.7384),"b":Vector3(0.2309,0.4595,-12.7050),"radius":1.4169},
		{"id":"fuselage","group":"fuselage","shape":"capsule","a":Vector3(-0.2816,0.1805,-13.7384),"b":Vector3(-0.2309,0.4595,-12.7050),"radius":1.4169},
		{"id":"fuselage","group":"fuselage","shape":"capsule","a":Vector3(0.8445,0.3279,-14.0005),"b":Vector3(0.7579,0.6643,-12.9373),"radius":1.0145},
		{"id":"fuselage","group":"fuselage","shape":"capsule","a":Vector3(-0.8445,0.3279,-14.0005),"b":Vector3(-0.7579,0.6643,-12.9373),"radius":1.0145}
	]

static func doors()->Array[Dictionary]:
	return A320Base.doors()

static func wheel_stations()->Array[Dictionary]:
	return A320Base.wheel_stations()

static func colliders()->Array[Dictionary]:
	return A320Base.colliders()

