class_name FloatHydrostatics
extends RefCounted
## Displacement curve from the same authored V-hull sections used by the mesh.
## This is game geometry, not a certified Wipline hydrodynamic performance model.
const TABLE_STEPS := 128
var valid := false
var keel_y := 0.0
var deck_y := 0.0
var max_volume_m3 := 0.0
var _sections: Array[Vector3] = []
var _count := 2
var _chine_fraction := 0.78
var _chine_rise := 0.15
var _volumes := PackedFloat64Array()
var _cached_key := ""
var _cached_result: Dictionary = {}

func configure(hull: Dictionary) -> bool:
	if str(hull.get("schema",""))=="authored_closed_float_mesh165.v1":return _configure_mesh165(hull)
	valid=false; _sections.clear(); _volumes.clear(); _cached_key=""; _cached_result.clear()
	var source:Variant=hull.get("stations",[])
	if not source is Array or source.size()<2 or source.size()>64: return false
	deck_y=float(hull.get("deck_y",NAN))
	_count=int(hull.get("count",2))
	_chine_fraction=float(hull.get("chine_width_fraction",0.78))
	_chine_rise=float(hull.get("chine_rise_m",0.15))
	if not is_finite(deck_y) or _count<1 or _count>4 or not is_finite(_chine_fraction) or _chine_fraction<=0 or _chine_fraction>1 or not is_finite(_chine_rise) or _chine_rise<0: return false
	keel_y=INF
	for item:Variant in source:
		var station:Vector3
		if item is Vector3: station=item
		elif item is Array and item.size()==3: station=Vector3(float(item[0]),float(item[1]),float(item[2]))
		else: return false
		if not station.is_finite() or station.y<=0.0 or station.z+_chine_rise>=deck_y: return false
		if not _sections.is_empty() and station.x<=_sections.back().x: return false
		_sections.append(station)
		keel_y=minf(keel_y,station.z)
	for index in TABLE_STEPS+1:
		var y:=lerpf(keel_y,deck_y,float(index)/TABLE_STEPS)
		_volumes.append(_integrated_volume(y))
	max_volume_m3=_volumes[-1]
	valid=is_finite(max_volume_m3) and max_volume_m3>0.0
	return valid

func sample(waterline_local_y: float) -> Vector2:
	## x: total displaced volume, y: waterplane area dV/dh; metres cubed/squared.
	if not valid or not is_finite(waterline_local_y) or waterline_local_y<=keel_y:return Vector2.ZERO
	if waterline_local_y>=deck_y:return Vector2(max_volume_m3,0.0)
	var f:float=(waterline_local_y-keel_y)/(deck_y-keel_y)*TABLE_STEPS
	var index:=clampi(int(floor(f)),0,TABLE_STEPS-1)
	var volume:=lerpf(_volumes[index],_volumes[index+1],f-index)
	var area:=(_volumes[index+1]-_volumes[index])*TABLE_STEPS/(deck_y-keel_y)
	return Vector2(volume,maxf(0.0,area))

func equilibrium(mass_kg:float,density_kg_m3:=1000.0) -> Dictionary:
	if not valid or not is_finite(mass_kg) or mass_kg<=0.0 or not is_finite(density_kg_m3) or density_kg_m3<=0.0:return {"valid":false}
	# Deterministic 0.5kg bins avoid rebuilding a lookup for every gram of fuel.
	var used_mass:=maxf(0.5,round(mass_kg*2.0)/2.0)
	var key:=str(used_mass)+"/"+str(density_kg_m3)
	if key==_cached_key:return _cached_result.duplicate()
	var target:=used_mass/density_kg_m3
	var waterline:=deck_y
	var overloaded:=target>max_volume_m3
	if not overloaded:
		var low:=keel_y;var high:=deck_y
		for i in 24:
			var mid:float=(low+high)*0.5
			if sample(mid).x<target:low=mid
			else:high=mid
		waterline=(low+high)*0.5
	_cached_key=key
	_cached_result={"valid":true,"overloaded":overloaded,"mass_used_kg":used_mass,"waterline_local_y":waterline,"draft_m":waterline-keel_y,"body_clearance_m":-waterline,"volume_m3":sample(waterline).x,"waterplane_area_m2":sample(waterline).y,"max_supported_mass_kg":max_volume_m3*density_kg_m3,"geometry_derived":true}
	return _cached_result.duplicate()

func _integrated_volume(y:float) -> float:
	var total:=0.0
	# Simpson integration of interpolated polygon cross-sections at each station span.
	for index in _sections.size()-1:
		var a:=_sections[index];var b:=_sections[index+1]
		var length:=b.x-a.x
		var subtotal:=0.0
		for step in 9:
			var section:=a.lerp(b,float(step)/8.0)
			var weight:=1.0 if step==0 or step==8 else 4.0 if step%2==1 else 2.0
			subtotal+=_submerged_area(section.y,section.z,y)*weight
		total+=subtotal*length/24.0
	return total*_count

func _submerged_area(half_width:float,bottom:float,y:float) -> float:
	var points:Array[Vector2]=[Vector2(-half_width,deck_y),Vector2(half_width,deck_y),Vector2(half_width*_chine_fraction,bottom+_chine_rise),Vector2(0,bottom),Vector2(-half_width*_chine_fraction,bottom+_chine_rise)]
	var clipped:Array[Vector2]=[]
	for i in points.size():
		var a:=points[i];var b:=points[(i+1)%points.size()]
		var inside_a:=a.y<=y;var inside_b:=b.y<=y
		if inside_a:clipped.append(a)
		if inside_a!=inside_b:
			clipped.append(a.lerp(b,(y-a.y)/(b.y-a.y)))
	if clipped.size()<3:return 0.0
	var twice_area:=0.0
	for i in clipped.size():twice_area+=clipped[i].cross(clipped[(i+1)%clipped.size()])
	return absf(twice_area)*0.5

# Appended to the existing FloatHydrostatics class; only schema165 takes this path.
var _mesh_hulls165: Array = []
static var _mesh_tables165: Dictionary = {}

func _configure_mesh165(hull: Dictionary) -> bool:
	valid=false; _sections.clear(); _volumes.clear(); _cached_key=""; _cached_result.clear(); _mesh_hulls165.clear()
	var key := str(hull.get("source_geometry_sha256",""))
	if key.length()!=64:return false
	deck_y=float(hull.get("deck_y",NAN));keel_y=INF
	if not is_finite(deck_y):return false
	var bodies:Variant=hull.get("hulls",[])
	if not bodies is Array or bodies.size()!=2:return false
	for body:Dictionary in bodies:
		var vertices := PackedVector3Array()
		for raw:Variant in body.get("vertices_game_xyz",[]):
			if not raw is Array or raw.size()!=3:return false
			var point:=Vector3(float(raw[0]),float(raw[1]),float(raw[2]))
			if not point.is_finite():return false
			vertices.append(point);keel_y=minf(keel_y,point.y)
		var triangles := PackedInt32Array()
		for row:Variant in body.get("triangle_indices",[]):
			if not row is Array or row.size()!=3:return false
			for index:Variant in row:
				if not (index is float or index is int) or int(index)!=index or int(index)<0 or int(index)>=vertices.size():return false
				triangles.append(int(index))
		if vertices.size()<4 or triangles.size()<12:return false
		_mesh_hulls165.append({"vertices":vertices,"triangles":triangles})
	if keel_y>=deck_y:return false
	if _mesh_tables165.has(key):
		_volumes=PackedFloat64Array(_mesh_tables165[key])
	else:
		for index in TABLE_STEPS+1:
			var volume:=_integrated_mesh165(lerpf(keel_y,deck_y,float(index)/TABLE_STEPS))
			if not is_finite(volume) or volume<0 or (index>0 and volume+0.000001<_volumes[-1]):return false
			_volumes.append(volume)
		_mesh_tables165[key]=_volumes.duplicate()
	max_volume_m3=_volumes[-1]
	valid=is_finite(max_volume_m3) and max_volume_m3>0
	return valid

func _integrated_mesh165(y:float) -> float:
	# Exact clipped oriented surface. Closure cap is on y=0 after translation,
	# so its signed tetrahedral contribution is zero. No visual tire volume.
	var total:=0.0
	for hull:Dictionary in _mesh_hulls165:
		var vertices:PackedVector3Array=hull.vertices
		var indices:PackedInt32Array=hull.triangles
		var signed_volume:=0.0
		for offset in range(0,indices.size(),3):
			var polygon:Array[Vector3]=[]
			for corner in 3:
				var a:=vertices[indices[offset+corner]]-Vector3(0,y,0)
				var b:=vertices[indices[offset+(corner+1)%3]]-Vector3(0,y,0)
				var inside_a:=a.y<=0.0
				var inside_b:=b.y<=0.0
				if inside_a:polygon.append(a)
				if inside_a!=inside_b:polygon.append(a.lerp(b,-a.y/(b.y-a.y)))
			for corner in range(1,polygon.size()-1):
				signed_volume+=polygon[0].dot(polygon[corner].cross(polygon[corner+1]))/6.0
		total+=absf(signed_volume)
	return total
