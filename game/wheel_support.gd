class_name WheelSupport
extends RefCounted
## Geometry-based static spring shares, not measured tyre/strut calibration.
## Neutral points are tyre-ground contacts about the physical COM.
static func resolve(profile:Dictionary)->Dictionary:
	var declared:Variant=profile.get("wheel_support_points",[])
	if not declared is Array or declared.is_empty():return {"declared":false,"valid":true}
	if declared.size()<3 or declared.size()>8:return {"declared":true,"valid":false,"error":"Wheel support requires 3–8 stations"}
	var points:Array[Dictionary]=[]
	var seen:Dictionary={}
	for raw:Variant in declared:
		if not raw is Dictionary or not raw.get("position") is Vector3:return {"declared":true,"valid":false,"error":"Invalid wheel contact point"}
		var p:Vector3=raw.position
		var id:=str(raw.get("id",""))
		if not p.is_finite() or id.is_empty() or seen.has(id):return {"declared":true,"valid":false,"error":"Invalid or duplicate wheel support ID"}
		seen[id]=true;points.append(raw.duplicate(true))
	var active:Array[int]=[]
	for i in points.size():active.append(i)
	var fractions:Array[float]=[];fractions.resize(points.size());fractions.fill(0.0)
	# Minimum-norm nonnegative equilibrium: sum(w)=1, sum(w*x)=sum(w*z)=0.
	# Active-set removal handles redundant bogies, never relocates a contact/COM.
	for attempt in points.size():
		var gram:=Basis(Vector3.ZERO,Vector3.ZERO,Vector3.ZERO)
		for i in active:
			var p:Vector3=points[i].position
			var a:=Vector3(1.0,p.x,p.z)
			gram.x+=a*a.x;gram.y+=a*a.y;gram.z+=a*a.z
		if absf(gram.determinant())<0.000001:return {"declared":true,"valid":false,"error":"Wheel support polygon is degenerate"}
		var multiplier:=gram.inverse()*Vector3.RIGHT
		var worst:=-1;var low:=0.0
		for i in active:
			var p:Vector3=points[i].position
			fractions[i]=Vector3(1,p.x,p.z).dot(multiplier)
			if fractions[i]<low:low=fractions[i];worst=i
		if worst<0:
			var residual:=Vector3.ZERO
			for i in points.size():
				var p:Vector3=points[i].position
				residual+=Vector3(1,p.x,p.z)*fractions[i]
			if residual.distance_to(Vector3.RIGHT)>0.0001:return {"declared":true,"valid":false,"error":"Wheel load balance is inconsistent"}
			return {"declared":true,"valid":true,"points":points,"fractions":fractions}
		fractions[worst]=0.0;active.erase(worst)
		if active.size()<3:break
	return {"declared":true,"valid":false,"error":"Physical CG is outside wheel support polygon"}
