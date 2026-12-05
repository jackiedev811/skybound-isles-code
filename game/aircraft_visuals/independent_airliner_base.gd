extends "res://family_aircraft.gd"
## Low-level mesh tools only. Each child owns a separately authored station loft,
## wing planform, tail, gear layout and engines; no stretched existing airframe.
const Finish=preload("res://aircraft_visuals/airliner_surface_finish.gd")
var _angle_cache:Dictionary={}
var _raw_point_cache:Dictionary={}
var _forebody_point_cache:Array[Dictionary]=[{},{},{}]
var _pane_planes:Array[Dictionary]=[]
var _sections:Array=[]
var _doors:Array[Dictionary]=[]
var _door_meshes:Array[Node3D]=[]
var _controls:Array[Node3D]=[]
var _throttles:Array[Node3D]=[]
var _windows:Array[Vector3]=[] # z, y, half width
var _hull_rx:=1.0
var _hull_ry:=1.0
var _flightdeck_y:=0.0
var _flightdeck_z:=0.0
var _deck_floor:=-0.5

func _hull_point(z:float,a:float)->Vector3:
	return _loft_point(_sections,z,a,_hull_rx,_hull_ry)
func _hull_normal(z:float,a:float)->Vector3:
	var da:=_hull_point(z,a+.0003)-_hull_point(z,a-.0003)
	var dz:=_hull_point(minf(z+.001,_sections[-1].x),a)-_hull_point(maxf(z-.001,_sections[0].x),a)
	return dz.cross(da).normalized()
func _door_at(z:float,a:float)->int:
	var p:=_hull_point(z,a)
	for i in _doors.size():
		var d:Dictionary=_doors[i]
		if signf(sin(a))==float(d.side) and absf(z-float(d.z))<float(d.width)*0.5+0.00001 and p.y>float(d.sill) and p.y<float(d.sill)+float(d.height):return i
	return -1
func _cockpit_panes()->Array[Dictionary]:
	# Six separate source-observed panes. The 747 upper-deck eye is unchanged.
	if str(_profile.get("reference_id",""))=="b747_8i":return [{"a":-32.15,"b":-30.95,"lo":2.78,"hi_a":3.53,"hi_b":4.00},{"a":-30.88,"b":-30.10,"lo":2.84,"hi_a":4.00,"hi_b":3.98},{"a":-30.03,"b":-29.45,"lo":2.94,"hi_a":3.96,"hi_b":3.78}]
	return [{"a":-15.20,"b":-14.23,"lo":.48,"hi_a":1.05,"hi_b":1.42},{"a":-14.16,"b":-13.55,"lo":.48,"hi_a":1.42,"hi_b":1.39},{"a":-13.48,"b":-13.05,"lo":.56,"hi_a":1.37,"hi_b":1.18}]
func _pane_from_polygon(polygon:Array[Vector2],plane_points:Array[Vector3]=[])->Dictionary:
	var lo:=INF;var hi:=-INF
	for point in polygon:lo=minf(lo,point.x);hi=maxf(hi,point.x)
	return {"a":lo,"b":hi,"polygon":polygon,"plane_points":plane_points}
func _pane_slice(pane:Dictionary,z:float)->Vector2:
	if not pane.has("polygon"):return Vector2(float(pane.lo),lerpf(float(pane.hi_a),float(pane.hi_b),clampf(inverse_lerp(float(pane.a),float(pane.b),z),0,1)))
	var poly:Array=pane.polygon;var ys:Array[float]=[]
	for i in poly.size():
		var a:Vector2=poly[i];var b:Vector2=poly[(i+1)%poly.size()]
		if z<minf(a.x,b.x)-.000001 or z>maxf(a.x,b.x)+.000001:continue
		if absf(a.x-b.x)<.000001:ys.append(a.y);ys.append(b.y)
		else:ys.append(lerpf(a.y,b.y,clampf(inverse_lerp(a.x,b.x,z),0,1)))
	if ys.is_empty():return Vector2(10000,10000)
	ys.sort();return Vector2(ys[0],ys[-1])
func _pane_height(pane:Dictionary,z:float)->float:return _pane_slice(pane,z).y
func _pane_low(pane:Dictionary,z:float)->float:return _pane_slice(pane,z).x
func _inside_pane(pane:Dictionary,z:float,y:float)->bool:
	if z<float(pane.a)-.000001 or z>float(pane.b)+.000001:return false
	var bounds:=_pane_slice(pane,z);return y>=bounds.x-.000001 and y<=bounds.y+.000001
func _unwarped_point(z:float,y:float)->Vector3:
	if _raw_point_cache.has(z) and _raw_point_cache[z].has(y):return _raw_point_cache[z][y]
	var lo:=0.0;var hi:=PI
	for i in 26:
		var a:=(lo+hi)*.5
		if _loft_point(_sections,z,a,_hull_rx,_hull_ry).y>y:lo=a
		else:hi=a
	var result:=_loft_point(_sections,z,(lo+hi)*.5,_hull_rx,_hull_ry)
	if not _raw_point_cache.has(z):_raw_point_cache[z]={}
	_raw_point_cache[z][y]=result
	return result
func _prepare_planar_panes()->void:
	_pane_planes.clear()
	for pane in _cockpit_panes():
		if not pane.has("polygon"):continue
		var points:Array[Vector3]=[]
		for v:Vector2 in pane.polygon:points.append(_unwarped_point(v.x,v.y))
		var explicit:Array=pane.get("plane_points",[])
		var n:=((points[1]-points[0]).cross(points[2]-points[0])+(points[2]-points[0]).cross(points[3]-points[0])).normalized()
		if explicit.size()==3:n=(Vector3(explicit[1])-Vector3(explicit[0])).cross(Vector3(explicit[2])-Vector3(explicit[0])).normalized()
		if n.x<0:n=-n
		var center:Vector3=explicit[0] if explicit.size()==3 else (points[0]+points[1]+points[2]+points[3])*.25
		_pane_planes.append({"pane":pane,"plane":Plane(n,n.dot(center))})
func _window_height(w:Vector3,z:float)->float:
	var cr:=.075;var x:=absf(z-w.x);return .20 if x<w.z-cr else .20-cr+sqrt(maxf(0.0,cr*cr-pow(x-(w.z-cr),2)))
func _is_glass(z:float,a:float)->bool:
	var p:=_hull_point(z,a)
	for pane in _cockpit_panes():
		if z>float(pane.a) and z<float(pane.b) and p.y>_pane_low(pane,z) and p.y<_pane_height(pane,z) and absf(_loft_point(_sections,z,a,_hull_rx,_hull_ry).x)>.04:return true
	for w in _windows:
		if absf(z-w.x)<w.z and absf(p.y-w.y)<_window_height(w,z) and absf(sin(a))>.40:return true
	return false
func _build_station_hull()->void:
	_angle_cache.clear();_raw_point_cache.clear();_forebody_point_cache=[{},{},{}];_forebody_rails.clear();_prepare_planar_panes()
	var planar_forebody:=not _pane_planes.is_empty() and _pane_planes.size()==_cockpit_panes().size()
	var hull:=_component("fuselage")
	var body:=SurfaceTool.new();body.begin(Mesh.PRIMITIVE_TRIANGLES)
	var glass:=SurfaceTool.new();glass.begin(Mesh.PRIMITIVE_TRIANGLES)
	var stripe:=SurfaceTool.new();stripe.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings:Array[float]=[]
	for i in 161:rings.append(lerpf(float(_sections[0].x),float(_sections.back().x),float(i)/160))
	for station:Vector3 in _sections:rings.append(station.x)
	for w in _windows:
		for f in [-1.0,-.88,-.68,-.46,0.0,.46,.68,.88,1.0]:rings.append(w.x+w.z*f)
	for d in _doors:rings.append(float(d.z)-float(d.width)*0.5);rings.append(float(d.z)+float(d.width)*0.5)
	for pane in _cockpit_panes():
		rings.append(float(pane.a));rings.append(float(pane.b))
		if pane.has("polygon"):
			for v:Vector2 in pane.polygon:rings.append(v.x);rings.append(v.x-.30);rings.append(v.x+.30)
	var nose_steps:=int(ceil((_forebody_start()-float(_sections[0].x))/.075))
	for j in nose_steps+1:rings.append(lerpf(float(_sections[0].x),_forebody_start(),float(j)/maxi(1,nose_steps)))
	rings.append(_forebody_cut())
	rings.sort()
	rings=_refine_boundary_crossings(rings)
	_door_meshes.clear()
	var door_surfaces:Array[SurfaceTool]=[]
	for d in _doors:
		var n:=Node3D.new();n.name=str(d.id);n.position=_hull_point(float(d.z),float(d.side)*(_angle_for_y(float(d.z),float(d.sill)+float(d.height)) if str(d.kind)=="hold" else PI*.5));hull.add_child(n);n.set_meta("closed_transform",n.transform);n.set_meta("aperture",d);_door_meshes.append(n)
		var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES);door_surfaces.append(st)
	if planar_forebody:_build_flat_forebody(body,glass)
	# Y-derived angular cut boundaries guarantee matched door/hull edges.
	for i in rings.size()-1:
		var za:=rings[i];var zb:=rings[i+1]
		if zb-za<0.00001:continue
		var zm:=(za+zb)*0.5
		if planar_forebody and zm>=_forebody_start() and zm<_forebody_cut():continue
		if planar_forebody and absf(zb-_forebody_start())<.000001 and za<_forebody_start():
			var previous:=za-.001
			for k in range(i-1,-1,-1):
				if rings[k]<za-.00001:previous=rings[k];break
			_stitch_transition(body,glass,_ordinary_ring(za,(previous+za)*.5),_sort_transition_ring(_transition_edges.front,zb),za,zb)
			continue
		if planar_forebody and absf(za-_forebody_cut())<.000001 and zb>_forebody_cut():
			var following:=zb+.001
			for k in range(i+2,rings.size()):
				if rings[k]>zb+.00001:following=rings[k];break
			_stitch_transition(body,glass,_sort_transition_ring(_transition_edges.rear,za),_ordinary_ring(zb,(following+zb)*.5),za,zb)
			continue
		var boundaries:=_surface_boundaries(zm)
		for j in boundaries.size()-1:
			var ba:Dictionary=boundaries[j];var bb:Dictionary=boundaries[j+1]
			var aa:=_bound_angle(ba,zm);var ab:=_bound_angle(bb,zm);var am:=(aa+ab)*.5
			var di:=_door_at(zm,am)
			var opening:=_is_glass(zm,am)
			var target:SurfaceTool=door_surfaces[di] if di>=0 else glass if opening else stripe if _hull_point(zm,am).y>-.20 and _hull_point(zm,am).y<.05 else body
			var av:=_bound_angle(ba,za);var bv:=_bound_angle(bb,za);var cv:=_bound_angle(bb,zb);var dv:=_bound_angle(ba,zb)
			if absf(av-bv)<.000001 and absf(cv-dv)<.000001:continue
			for v in [Vector2(za,av),Vector2(za,bv),Vector2(zb,cv),Vector2(za,av),Vector2(zb,cv),Vector2(zb,dv)]:
				target.set_normal(_hull_normal(v.x,v.y));target.add_vertex(_hull_point(v.x,v.y)-(_door_meshes[di].position if di>=0 else Vector3.ZERO))
	_surface(hull,body,"paint");_surface(hull,stripe,"accent");_surface(_glazing,glass,"glass")
	for i in _doors.size():
		var door_panel:=_surface(_door_meshes[i],door_surfaces[i],"paint")
		var d:=_doors[i];
		if str(d.kind)=="hold":
			var clearance_angle:=deg_to_rad(120.0)
			var vertices:PackedVector3Array=door_panel.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
			for v:Vector3 in vertices:
				if v.y<-.04:clearance_angle=maxf(clearance_angle,PI*.5+atan2(-float(d.side)*v.x,-v.y)+deg_to_rad(8.0))
			_door_meshes[i].set_meta("full_open_angle",minf(clearance_angle,deg_to_rad(165.0)))
		var at:=_hull_point(float(d.z),float(d.side)*_angle_for_y(float(d.z),float(d.sill)+float(d.height)*0.5))-_door_meshes[i].position
		_box(_door_meshes[i],at+Vector3(float(d.side)*0.02,0,0),Vector3(0.035,0.07,0.24),"dark")
	_glazing_seals()
	_raw_point_cache.clear();_forebody_point_cache=[{},{},{}]
func _surface_boundaries(zm:float)->Array[Dictionary]:
	var boundaries:Array[Dictionary]=[]
	var ys:Array[float]=[-.20,.05]
	for j in 49:boundaries.append({"a":TAU*float(j)/48})
	for pane in _cockpit_panes():
		if zm>float(pane.a)-.00001 and zm<float(pane.b)+.00001:
			for side in [-1.0,1.0]:boundaries.append({"pane":pane,"edge":"lo","side":side});boundaries.append({"pane":pane,"edge":"hi","side":side});boundaries.append({"center_frame":true,"side":side})
	for w in _windows:
		if absf(zm-w.x)<w.z+.00001:
			for side in [-1.0,1.0]:boundaries.append({"window":w,"edge":-1.0,"side":side});boundaries.append({"window":w,"edge":1.0,"side":side})
	for d in _doors:
		if absf(zm-float(d.z))<=float(d.width)*.5+.00001:ys.append(float(d.sill));ys.append(float(d.sill)+float(d.height))
	ys.sort()
	for i_y in range(ys.size()-1,-1,-1):boundaries.append({"y":ys[i_y],"side":1.0})
	for y in ys:boundaries.append({"y":y,"side":-1.0})
	boundaries.sort_custom(func(a:Dictionary,b:Dictionary)->bool:return _bound_angle(a,zm)<_bound_angle(b,zm))
	return boundaries
func _refine_boundary_crossings(rings:Array[float])->Array[float]:
	# Every curved window/door boundary must retain its order across a strip.
	# Split at actual curve/grid crossings rather than connecting bow-tie quads.
	var out:Array[float]=rings.duplicate()
	for i in rings.size()-1:
		var za:=rings[i];var zb:=rings[i+1]
		if zb-za<.00001:continue
		var bs:=_surface_boundaries((za+zb)*.5);var aa:Array[float]=[];var ab:Array[float]=[]
		for b in bs:aa.append(_bound_angle(b,za));ab.append(_bound_angle(b,zb))
		for a in bs.size()-1:
			for b in range(a+1,bs.size()):
				var da:=aa[a]-aa[b];var db:=ab[a]-ab[b]
				if da*db>=-.0000000001:continue
				var lo:=za;var hi:=zb
				for iteration in 24:
					var mid:=(lo+hi)*.5;var dm:=_bound_angle(bs[a],mid)-_bound_angle(bs[b],mid)
					if dm*da>0:lo=mid
					else:hi=mid
				var crossing:=(lo+hi)*.5
				if crossing>za+.00001 and crossing<zb-.00001:out.append(crossing)
	out.sort();return out
func _glazing_seals()->void:
	var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for side in [-1.0,1.0]:
		for pane in _cockpit_panes():
			if pane.has("polygon"):
				var polygon:Array=pane.polygon
				for i in polygon.size():
					var a:Vector2=polygon[i];var b:Vector2=polygon[(i+1)%polygon.size()];var d:=(b-a).normalized();var perpendicular:=Vector2(-d.y,d.x);var normal:=perpendicular*(.012/_seal_metric(pane,perpendicular))
					for j in 12:
						var aa:=a.lerp(b,float(j)/12);var bb:=a.lerp(b,float(j+1)/12);_planar_seal_quad(st,pane,side,aa-normal,bb-normal,bb+normal,aa+normal)
				continue
			for edge in [0,1]:
				for i in 12:
					var za:=lerpf(float(pane.a),float(pane.b),float(i)/12);var zb:=lerpf(float(pane.a),float(pane.b),float(i+1)/12)
					var ya:=float(pane.lo) if edge==0 else _pane_height(pane,za);var yb:=float(pane.lo) if edge==0 else _pane_height(pane,zb)
					_seal_quad(st,side,Vector2(za,ya-.013),Vector2(zb,yb-.013),Vector2(zb,yb+.013),Vector2(za,ya+.013))
			for z in [float(pane.a),float(pane.b)]:
				for i in 8:
					var y0:=lerpf(float(pane.lo),_pane_height(pane,z),float(i)/8);var y1:=lerpf(float(pane.lo),_pane_height(pane,z),float(i+1)/8)
					_seal_quad(st,side,Vector2(z-.014,y0),Vector2(z+.014,y0),Vector2(z+.014,y1),Vector2(z-.014,y1))
		for w in _windows:
			var contour:Array[Vector2]=[]
			for i in 17:
				var z:=w.x-w.z+float(i)/16*w.z*2;contour.append(Vector2(z,w.y+_window_height(w,z)))
			for i in 17:
				var z:=w.x+w.z-float(i)/16*w.z*2;contour.append(Vector2(z,w.y-_window_height(w,z)))
			for i in contour.size():
				var a:Vector2=contour[i];var b:Vector2=contour[(i+1)%contour.size()];var da:=(a-Vector2(w.x,w.y)).normalized()*.012;var db:=(b-Vector2(w.x,w.y)).normalized()*.012
				_seal_quad(st,side,a-da,b-db,b+db,a+da)
	_surface(_parts.fuselage,st,"seal")
func _seal_quad(st:SurfaceTool,side:float,a:Vector2,b:Vector2,c:Vector2,d:Vector2)->void:
	for at in [a,b,c,a,c,d]:
		var angle:=_angle_for_y(at.x,at.y)*side;var n:=_hull_normal(at.x,angle);var p:=_hull_point(at.x,angle)
		if not _forebody_rails.is_empty() and at.x>=_forebody_start() and at.x<_forebody_cut():
			var uv:=_forebody_lower_coordinate(at.x,at.y);p=_forebody_point(uv.x,uv.y,2,side);n=_forebody_normal(uv.x,uv.y,2,side)
		st.set_normal(n);st.add_vertex(p+n*.004)

func _bound_angle(bound:Dictionary,z:float)->float:
	if bound.has("a"):return float(bound.a)
	if bound.has("center_frame"):
		var raw:=_loft_value(_sections,z);var a:=asin(clampf(.04/maxf(.0001,raw.x*_hull_rx),0,1));return a if float(bound.side)>0 else TAU-a
	var y:=float(bound.get("y",0.0))
	if bound.has("pane"):y=_pane_low(bound.pane,z) if str(bound.edge)=="lo" else _pane_height(bound.pane,z)
	if bound.has("window"):y=float(bound.window.y)+float(bound.edge)*_window_height(bound.window,z)
	var a:=_angle_for_y(z,y);return a if float(bound.side)>0 else TAU-a
func _angle_for_y(z:float,y:float)->float:
	var key:=Vector2(z,y)
	if _angle_cache.has(key):return float(_angle_cache[key])
	var low:=0.0;var high:=PI
	for i in 24:
		var mid:=(low+high)*0.5
		if _hull_point(z,mid).y>y:low=mid
		else:high=mid
	var result:=(low+high)*0.5
	_angle_cache[key]=result
	return result

func _build_planform(side:float,stations:Array[Vector3],rise:Array[float],thickness:float)->void:
	# Each Vector3 is x, leading-z, trailing-z; independent kinked/raked planforms.
	var wing:=_component("wing_left" if side<0 else "wing_right")
	var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in stations.size()-1:
		for j in 24:
			if i<2 and float(j)/24>=.75:continue
			for sign_y in [-1.0,1.0]:
				var verts:Array[Vector3]=[]
				for pair in [Vector2(0,float(j)/24),Vector2(1,float(j)/24),Vector2(1,float(j+1)/24),Vector2(0,float(j+1)/24)]:
					var s:Vector3=stations[i+int(pair.x)];var u:float=pair.y
					var chord:=s.z-s.y;var section:=5.0*thickness*(0.2969*sqrt(u)-0.126*u-0.3516*u*u+0.2843*u*u*u-0.1036*pow(u,4))
					verts.append(Vector3(side*s.x,rise[i+int(pair.x)]+section*chord*sign_y,lerpf(s.y,s.z,u)))
				for k in [0,1,2,0,2,3]:
					var span_i:=i+(1 if k in [1,2] else 0);var u:=float(j+(1 if k in [2,3] else 0))/24
					var x:=float(stations[span_i].x)
					var dx:=_planform_point(stations,rise,thickness,side,x+.005,u,sign_y)-_planform_point(stations,rise,thickness,side,x-.005,u,sign_y)
					var du:=_planform_point(stations,rise,thickness,side,x,minf(1,u+.001),sign_y)-_planform_point(stations,rise,thickness,side,x,maxf(0,u-.001),sign_y)
					var n:Vector3=(du.cross(dx)*side*sign_y).normalized();st.set_normal(n);st.add_vertex(verts[k])
	_surface(wing,st,"paint")
	# Separate two physical tapered flap panels per side, with span-aligned hinges.
	for i in range(0,mini(stations.size()-2,2)):
		var a:Vector3=stations[i];var b:Vector3=stations[i+1]
		var ha:=Vector3(side*a.x,rise[i],lerpf(a.y,a.z,0.75));var hb:=Vector3(side*b.x,rise[i+1],lerpf(b.y,b.z,0.75))
		var flap:=Node3D.new();flap.name="Flap%d"%i;flap.position=(ha+hb)*0.5
		var hx:=(hb-ha).normalized()*side;var hz:=hx.cross(Vector3.UP).normalized();flap.basis=Basis(hx,hz.cross(hx).normalized(),hz);flap.set_meta("hinge_basis",flap.basis);wing.add_child(flap);_flaps.append(flap)
		var inv:=flap.transform.affine_inverse()
		_panel(flap,[inv*ha,inv*hb,inv*Vector3(side*b.x,rise[i],b.z),inv*Vector3(side*a.x,rise[i],a.z)],Vector3(0,0.065,0),"paint")
		_sphere(wing,Vector3(side*lerpf(a.x,b.x,0.7),lerpf(rise[i],rise[i+1],0.7)-0.2,lerpf(a.z,b.z,0.7)-0.4),Vector3(0.25,0.35,1.6),"paint")

func _planform_point(stations:Array[Vector3],rise:Array[float],thickness:float,side:float,x:float,u:float,upper:float)->Vector3:
	x=clampf(x,stations[0].x,stations[-1].x)
	for i in stations.size()-1:
		if x>stations[i+1].x:continue
		var t:=inverse_lerp(stations[i].x,stations[i+1].x,x);var p:=stations[i].lerp(stations[i+1],t);var chord:=p.z-p.y
		var section:=5.0*thickness*(.2969*sqrt(u)-.126*u-.3516*u*u+.2843*u*u*u-.1036*pow(u,4))
		return Vector3(side*x,lerpf(rise[i],rise[i+1],t)+section*chord*upper,lerpf(p.y,p.z,u))
	return Vector3.ZERO

func _build_nacelle(index:int,at:Vector3,diameter:float,long:float,chevrons:bool)->void:
	var node:=_component("engine_%d"%index);node.set_meta("engine_center",at)
	var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings:Array[Vector2]=[Vector2(-.50,.44),Vector2(-.46,.50),Vector2(-.30,.51),Vector2(.16,.48),Vector2(.34,.38),Vector2(.43,.27),Vector2(.5,.19)]
	for i in rings.size()-1:
		for j in 48:
			var a:=TAU*float(j)/48;var b:=TAU*float(j+1)/48
			var va:=at+Vector3(sin(a)*rings[i].y*diameter,cos(a)*rings[i].y*diameter,rings[i].x*long)
			var vb:=at+Vector3(sin(b)*rings[i].y*diameter,cos(b)*rings[i].y*diameter,rings[i].x*long)
			var vc:=at+Vector3(sin(b)*rings[i+1].y*diameter,cos(b)*rings[i+1].y*diameter,rings[i+1].x*long)
			var vd:=at+Vector3(sin(a)*rings[i+1].y*diameter,cos(a)*rings[i+1].y*diameter,rings[i+1].x*long)
			if chevrons and i==3:vc.z+=.14 if j%4<2 else 0.0;vd.z+=.14 if j%4<2 else 0.0
			var previous:Vector2=rings[maxi(0,i-1)];var following:Vector2=rings[mini(rings.size()-1,i+2)]
			var slope0:=(previous.y-rings[i+1].y)*diameter/maxf(.0001,(rings[i+1].x-previous.x)*long)
			var slope1:=(rings[i].y-following.y)*diameter/maxf(.0001,(following.x-rings[i].x)*long)
			var points:=[va,vb,vc,vd]
			for k in [0,1,2,0,2,3]:
				var angle:=a if k in [0,3] else b;st.set_normal(Vector3(sin(angle),cos(angle),slope0 if k<2 else slope1).normalized());st.add_vertex(points[k])
	_surface(node,st,"paint")
	_cylinder(node,at+Vector3(0,0,-long*.417),Vector3(diameter*.84,.04,diameter*.84),"dark",Vector3(PI/2,0,0))
	_sphere(node,at+Vector3(0,0,-long*.430),Vector3.ONE*diameter*.20,"metal")
	_inlet_lip(node,at,diameter,long)
	var blade_count:=18 if chevrons else 36
	for j in blade_count:
		var a:=TAU*float(j)/blade_count;var b:=a+TAU/float(blade_count)*.55
		_panel(node,[at+Vector3(sin(a)*diameter*.09,cos(a)*diameter*.09,-long*.424),at+Vector3(sin(b)*diameter*.40,cos(b)*diameter*.40,-long*.420),at+Vector3(sin(b+TAU/float(blade_count)*.35)*diameter*.40,cos(b+TAU/float(blade_count)*.35)*diameter*.40,-long*.420)],Vector3(0,0,.016),"metal")
	_panel(node,[at+Vector3(0,diameter*.30,-long*.15),at+Vector3(0,diameter*.95,long*.05),at+Vector3(0,diameter*.90,long*.60),at+Vector3(0,diameter*.20,long*.40)],Vector3(.20,0,0),"paint")

func _inlet_lip(node:Node3D,at:Vector3,diameter:float,long:float)->void:
	var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings:Array[Vector2]=[Vector2(-long*.50,diameter*.44),Vector2(-long*.503,diameter*.425),Vector2(-long*.493,diameter*.410),Vector2(-long*.418,diameter*.401)]
	for i in rings.size()-1:
		for j in 64:
			for q:Vector2i in [Vector2i(0,0),Vector2i(1,0),Vector2i(1,1),Vector2i(0,0),Vector2i(1,1),Vector2i(0,1)]:
				var ring:Vector2=rings[i+q.y];var a:=TAU*float(j+q.x)/64
				st.set_normal(Vector3(-sin(a),-cos(a),-.35 if i==0 else 0).normalized());st.add_vertex(at+Vector3(sin(a)*ring.y,cos(a)*ring.y,ring.x))
	_surface(node,st,"metal")

func _gear_leg(id:String,at:Vector3,wheel_radius:float,twin_spacing:float,bogie:bool)->void:
	var node:=_parts.get(id) as Node3D
	if node==null:node=_component(id)
	var leg:=Node3D.new();leg.name="Bogie" if bogie else "TwinWheelLeg";node.add_child(leg);leg.position=at;leg.set_meta("gear_origin",at);leg.set_meta("support_id",id);_gear.append(leg)
	_strut(leg,Vector3(0,0,0),Vector3(0,1.9 if bogie else 1.35,.15),.11 if bogie else .07,"metal")
	for x in [-twin_spacing*.5,twin_spacing*.5]:
		for z in ([-.8,.8] if bogie else [0.0]):
			_cylinder(leg,Vector3(x,0,z),Vector3(wheel_radius*2,.35 if bogie else .25,wheel_radius*2),"rubber",Vector3(0,0,PI/2))
			_cylinder(leg,Vector3(x+signf(x)*.19,0,z),Vector3(wheel_radius,.035,wheel_radius),"metal",Vector3(0,0,PI/2))
	if bogie:_strut(leg,Vector3(0,0,-.90),Vector3(0,0,.90),.14,"metal")
	_box(leg,Vector3(.3,.90,0),Vector3(.10,1.4,1.55 if bogie else .75),"paint")

func _flightdeck(sidestick:bool)->void:
	_eye=Vector3(-.60,_flightdeck_y+1.0,_flightdeck_z)
	var z:=_flightdeck_z-1.25;var y:=_flightdeck_y+.32
	_box(_interior,Vector3(0,y-.10,z),Vector3(2.65,.83,.18),"panel")
	_box(_interior,Vector3(0,y+.39,z-.15),Vector3(2.70,.10,.65),"dark")
	_display_viewport=SubViewport.new();_display_viewport.size=Vector2i(1536,512);_display_viewport.disable_3d=true;_display_viewport.render_target_update_mode=SubViewport.UPDATE_ONCE;_interior.add_child(_display_viewport)
	_display_canvas=preload("res://aircraft_visuals/family_instrument_display.gd").new();_display_viewport.add_child(_display_canvas)
	var locations:Array[Vector2]=[Vector2(-1.03,0),Vector2(-.65,0),Vector2(0,.08),Vector2(0,-.32),Vector2(.65,0),Vector2(1.03,0)]
	for i in 6:
		var xy:=locations[i];var at:=Vector3(xy.x,y+xy.y,z+.105)
		_box(_interior,at,Vector3(.35,.33,.05),"dark")
		var screen:=MeshInstance3D.new();screen.name=["CaptainPFD","CaptainND","UpperSystemDisplay","LowerSystemDisplay","FirstOfficerND","FirstOfficerPFD"][i]
		var q:=QuadMesh.new();q.size=Vector2(.29,.27);screen.mesh=q;screen.position=at+Vector3(0,0,.032)
		var m:=StandardMaterial3D.new();m.albedo_texture=_display_viewport.get_texture();m.uv1_scale=Vector3(1.0/3,1,1);m.uv1_offset=Vector3(float([0,1,2,2,1,0][i])/3,0,0);m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED;screen.material_override=m;_interior.add_child(screen)
	for side in [-1.0,1.0]:
		var seat:=Vector3(side*.60,_flightdeck_y-.30,_flightdeck_z+.35)
		_box(_interior,seat,Vector3(.51,.22,.65),"seat");_box(_interior,seat+Vector3(0,.48,.30),Vector3(.55,.94,.16),"seat")
		var control:=Node3D.new();control.name="Sidestick" if sidestick else "ControlYoke";control.position=Vector3(side*(1.08 if sidestick else .60),_flightdeck_y+.05,_flightdeck_z-.45);_interior.add_child(control);_controls.append(control)
		if sidestick:
			_box(_interior,control.position+Vector3(0,-.17,.14),Vector3(.25,.28,.75),"panel");_strut(control,Vector3.ZERO,Vector3(0,.20,-.035),.025,"dark");_sphere(control,Vector3(0,.20,-.035),Vector3(.065,.08,.075),"dark")
		else:
			_strut(control,Vector3(0,-.7,.20),Vector3.ZERO,.045,"metal")
			for hand in [-1.0,1.0]:_strut(control,Vector3.ZERO,Vector3(hand*.21,0,0),.037,"dark");_strut(control,Vector3(hand*.21,0,0),Vector3(hand*.21,.17,-.04),.04,"dark")
		for foot in [-.12,.12]:_box(_interior,Vector3(side*.60+foot,_flightdeck_y-.55,_flightdeck_z-.9),Vector3(.18,.08,.24),"metal")
	_box(_interior,Vector3(0,_flightdeck_y-.37,_flightdeck_z-.05),Vector3(.43,.54,1.7),"panel")
	for i in int(_profile.engine_count):
		var n:=Node3D.new();n.position=Vector3((float(i)-float(_profile.engine_count-1)*.5)*.085,_flightdeck_y-.05,_flightdeck_z-.13);_interior.add_child(n);_throttles.append(n);_strut(n,Vector3.ZERO,Vector3(0,.22,-.05),.018,"metal");_box(n,Vector3(0,.24,-.05),Vector3(.07,.055,.13),"white")
	# Overhead is geometry, not invented working switches. Dynamic screens show only game telemetry.
	_box(_interior,Vector3(0,_flightdeck_y+1.40,_flightdeck_z-.45),Vector3(.8,.05,1.3),"panel",Vector3(.16,0,0))
	for i in 8:_box(_interior,Vector3((i%4-1.5)*.16,_flightdeck_y+1.35,_flightdeck_z-.75+float(i/4)*.3),Vector3(.08,.025,.09),"metal")
func _cabin(start:float,end:float,rows:int,wide:bool)->void:
	_box(_interior,Vector3(0,_deck_floor,(start+end)*.5),Vector3(_hull_rx*1.72,.08,end-start),"floor")
	for row in rows:
		var z:=lerpf(start+.5,end-.5,float(row)/maxf(1,rows-1))
		for x in ([-2.4,-1.88,-1.36,-.28,.28,1.36,1.88,2.4] if wide else [-1.45,-.96,-.47,.47,.96,1.45]):
			_box(_interior,Vector3(x,_deck_floor+.35,z),Vector3(.44,.18,.48),"seat");_box(_interior,Vector3(x,_deck_floor+.79,z+.25),Vector3(.44,.85,.11),"seat")
func animate(dt:float,spool:float,gear_down:bool,flaps:int,nacelle:float=0.0)->void:
	super.animate(dt,spool,gear_down,flaps,nacelle)
	var compression:Dictionary=_telemetry.get("wheel_compressions_by_id",{})
	var steering:Dictionary=_telemetry.get("wheel_steering_by_id",{})
	for leg in _gear:
		var id:=str(leg.get_meta("support_id",""))
		leg.position.y+=maxf(0.0,float(compression.get(id,0.0)))
		leg.rotation.y=float(steering.get(id,0.0))
	for i in _doors.size():
		var d:=_doors[i];var n:=_door_meshes[i];n.transform=n.get_meta("closed_transform")
		if bool(d.get("fixed",false)):continue
		var f:=float(_telemetry.get("cargo_door_fraction",_door_fraction)) if str(d.kind)=="hold" else _door_fraction
		if str(d.kind)=="hold":n.rotation.z=float(d.side)*f*float(n.get_meta("full_open_angle",2.5))
		else:n.position+=Vector3(float(d.side)*f*.65,0,-f*float(d.width)*.95)
	for c in _controls:
		var input:Vector3=_telemetry.get("control_surfaces",Vector3.ZERO);c.rotation=Vector3(input.y*.2,0,-input.x*.25)
	for t in _throttles:t.rotation.x=lerpf(-.3,.4,float(_telemetry.get("throttle",spool)))
	for f in _flaps:f.basis=Basis(f.get_meta("hinge_basis"))*Basis(Vector3.RIGHT,float(_telemetry.get("flap_extension",flaps))*.145)
func cockpit_transform()->Transform3D:return Transform3D(Basis.from_euler(Vector3(-.17,0,0)),_eye)
func cabin_bounds()->AABB:return _profile.get("cabin_eye_bounds",AABB(Vector3(-.2,_deck_floor+1.6,-5),Vector3(.4,.1,10)))
func cabin_entry()->Vector3:return cabin_bounds().position+Vector3(.2,.03,.5)
func door_exit()->Vector3:
	for d in _doors:
		if d.kind=="cabin" and float(d.side)<0:return Vector3(-_hull_rx-1.5,-float(_profile.gear_height)+1.65,float(d.z))
	return Vector3.ZERO
func cargo_loading_points()->Dictionary:
	var points:Dictionary={}
	for d in _doors:
		if d.kind=="hold":points[d.id]=Vector3(float(d.side)*(_hull_rx+2),-float(_profile.gear_height),float(d.z))
	return points
func cargo_loading_point()->Vector3:return cargo_loading_points().get("forward_hold",Vector3.ZERO)

func get_geometry_stats()->Dictionary:
	var out:=super.get_geometry_stats();out["passenger_seats"]=174 if str(_profile.reference_id)=="a320_200" else 356;out["cockpit_display_count"]=6;out["control_type"]=_profile.control_type;out["main_gear_bogies"]=_profile.main_gear_bogies;return out

func _make_materials(accent:Color)->void:
	super._make_materials(accent)
	Finish.prepare(_materials,"b747" if str(_profile.get("reference_id",""))=="b747_8i" else "a320")
func _cylinder(parent:Node3D,pos:Vector3,size:Vector3,mat:String,rot:=Vector3.ZERO)->MeshInstance3D:
	if mat=="rubber":return _mesh(parent,Finish.rounded_tire(),pos,size,mat,rot)
	return super._cylinder(parent,pos,size,mat,rot)

func _planar_seal_quad(st:SurfaceTool,pane:Dictionary,side:float,a:Vector2,b:Vector2,c:Vector2,d:Vector2)->void:
	var plane:=Plane(Vector3.RIGHT,0)
	for entry in _pane_planes:
		if is_equal_approx(float(entry.pane.a),float(pane.a)) and is_equal_approx(float(entry.pane.b),float(pane.b)):plane=entry.plane;break
	var n:=Vector3(side*absf(plane.normal.x),plane.normal.y,plane.normal.z)
	for v in [a,b,c,a,c,d]:
		var x:float=(plane.d-plane.normal.y*v.y-plane.normal.z*v.x)/plane.normal.x
		st.set_normal(n);st.add_vertex(Vector3(side*x,v.y,v.x)+n*.004)

func _flatten_cockpit_glass()->void:
	if _pane_planes.is_empty():return
	for child:Node in _glazing.get_children():
		if not child is MeshInstance3D:continue
		var st:=SurfaceTool.new();st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for sf in child.mesh.get_surface_count():
			var arrays:Array=child.mesh.surface_get_arrays(sf);var vertices:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX];var normals:PackedVector3Array=arrays[Mesh.ARRAY_NORMAL];var indices:PackedInt32Array=arrays[Mesh.ARRAY_INDEX]
			for i in range(0,indices.size(),3):
				var center:Vector3=(vertices[indices[i]]+vertices[indices[i+1]]+vertices[indices[i+2]])/3;var selected:Dictionary={}
				for entry in _pane_planes:
					if _inside_pane(entry.pane,center.z,center.y):selected=entry;break
				for j in 3:
					var k:=indices[i+j];var v:Vector3=vertices[k];var normal:Vector3=normals[k]
					if not selected.is_empty():
						var plane:Plane=selected.plane;var side:=signf(center.x);v.x=side*(plane.d-plane.normal.y*v.y-plane.normal.z*v.z)/plane.normal.x;normal=Vector3(side*plane.normal.x,plane.normal.y,plane.normal.z)
					st.set_normal(normal);st.add_vertex(v)
		st.index();child.mesh=st.commit()
	var first:Dictionary=_cockpit_panes()[0];var points:Array=first.get("plane_points",[])
	if points.size()==3:
		var a:Vector3=points[0];var b:Vector3=points[1]
		_panel(_parts.fuselage,[Vector3(-maxf(.045,a.x),a.y,a.z),Vector3(maxf(.045,a.x),a.y,a.z),Vector3(maxf(.045,b.x),b.y,b.z),Vector3(-maxf(.045,b.x),b.y,b.z)],Vector3(0,0,.018),"paint")

func _seal_metric(pane:Dictionary,direction:Vector2)->float:
	for entry in _pane_planes:
		if is_equal_approx(float(entry.pane.a),float(pane.a)) and is_equal_approx(float(entry.pane.b),float(pane.b)):
			var n:Vector3=entry.plane.normal;var dx:=-(n.y*direction.y+n.z*direction.x)/n.x
			return sqrt(1.0+dx*dx)
	return 1.0

var _forebody_rails:Array[Dictionary]=[]
var _transition_edges:Dictionary={"front":[],"rear":[]}
var _gather_transition_edges:=false
func _forebody_start()->float:
	return float(_cockpit_panes()[0].a)
func _forebody_cut()->float:
	return float(_cockpit_panes()[-1].b)+.80
func _prepare_forebody_rails()->void:
	_forebody_rails.clear()
	for pane in _cockpit_panes():
		var poly:Array=pane.polygon;var points:Array[Vector3]=[]
		var plane:=Plane()
		for entry in _pane_planes:
			if entry.pane==pane:plane=entry.plane;break
		for yz:Vector2 in poly:points.append(Vector3((plane.d-plane.normal.y*yz.y-plane.normal.z*yz.x)/plane.normal.x,yz.y,yz.x))
		_forebody_rails.append({"upper":points[1],"lower":points[0],"glass_to_next":true,"slope":-plane.normal.y/plane.normal.x})
		_forebody_rails.append({"upper":points[2],"lower":points[3],"glass_to_next":false,"slope":-plane.normal.y/plane.normal.x})
	var rear_upper:=_unwarped_point(_forebody_cut(),Vector3(_forebody_rails[-1].upper).y)
	var rear_lower:=_unwarped_point(_forebody_cut(),Vector3(_forebody_rails[-1].lower).y)
	_forebody_rails.append({"upper":rear_upper,"lower":rear_lower,"glass_to_next":false,"slope":0.0})
func _forebody_point(s:float,t:float,region:int,side:float)->Vector3:
	if _forebody_point_cache[region].has(s) and _forebody_point_cache[region][s].has(t):
		var saved:Vector3=_forebody_point_cache[region][s][t];saved.x*=side;return saved
	var segment:=mini(int(floor(s)),_forebody_rails.size()-2);var f:=clampf(s-float(segment),0,1)
	var upper:Vector3=Vector3(_forebody_rails[segment].upper).lerp(_forebody_rails[segment+1].upper,f)
	var lower:Vector3=Vector3(_forebody_rails[segment].lower).lerp(_forebody_rails[segment+1].lower,f)
	var p:Vector3
	if region==1:
		p=upper.lerp(lower,t)
		if segment==_forebody_rails.size()-2:
			var rear_surface:=_unwarped_point(p.z,p.y)
			p.x=lerpf(p.x,rear_surface.x,smoothstep(0,1,f))
	else:
		var rail:Vector3=upper if region==0 else lower
		var end:=_loft_point(_sections,rail.z,0.0 if region==0 else PI,_hull_rx,_hull_ry)
		p=_unwarped_point(rail.z,lerpf(rail.y,end.y,t))
		var edge:=_unwarped_point(rail.z,rail.y)
		if absf(rail.y-_loft_point(_sections,rail.z,0.0,_hull_rx,_hull_ry).y)<.001:edge=_loft_point(_sections,rail.z,0.0,_hull_rx,_hull_ry)
		if t<.0000001:return _forebody_cached(rail,s,t,region,side)
		if t>1.0-.0000001:return _forebody_cached(end,s,t,region,side)
		var delta:=rail.x-edge.x
		var slope:float=lerpf(float(_forebody_rails[segment].slope),float(_forebody_rails[segment+1].slope),f)
		var influence:=smoothstep(0.0,.16,absf(delta))
		if region==2:
			# Bound lower-sill shaping in actual metres; keep the ordinary lower nose.
			var cy:=_loft_value(_sections,rail.z).y;var anchor_y:=maxf(cy,rail.y-.30)
			if p.y>=anchor_y and rail.y-anchor_y>.0001:
				var anchor:=_unwarped_point(rail.z,anchor_y);var span:=rail.y-anchor_y;var u:=clampf((p.y-anchor_y)/span,0,1);var secant:=(rail.x-anchor.x)/span
				var sample:=_unwarped_point(rail.z,anchor_y+.001);var lower_slope:=(sample.x-anchor.x)/.001
				lower_slope=clampf(lower_slope,2.0*minf(0,secant),0.0);slope=2.0*secant-lower_slope
				var h00:=2*u*u*u-3*u*u+1;var h10:=u*u*u-2*u*u+u;var h01:=-2*u*u*u+3*u*u;var h11:=u*u*u-u*u
				var shaped:=h00*anchor.x+h10*span*lower_slope+h01*rail.x+h11*span*slope
				var mild:=p.x+delta*smoothstep(0,1,u)
				p.x=lerpf(mild,shaped,influence)
		else:
			var top:=_loft_point(_sections,rail.z,0.0,_hull_rx,_hull_ry)
			if top.y-rail.y>.0001:
				var q:=sqrt(clampf((top.y-p.y)/(top.y-rail.y),0,1));var control_x:=clampf(rail.x+slope*(top.y-rail.y),0,rail.x)
				var shaped:=q*q*rail.x+2*q*(1-q)*control_x
				p.x=lerpf(p.x+delta*pow(1.0-t,2),shaped,influence)
			else:p.x+=delta*pow(1.0-t,2)
	return _forebody_cached(p,s,t,region,side)
func _forebody_cached(p:Vector3,s:float,t:float,region:int,side:float)->Vector3:
	if not _forebody_point_cache[region].has(s):_forebody_point_cache[region][s]={}
	_forebody_point_cache[region][s][t]=p
	p.x*=side;return p
func _forebody_normal(s:float,t:float,region:int,side:float)->Vector3:
	var ds:=_forebody_point(minf(s+.0001,_forebody_rails.size()-1),t,region,side)-_forebody_point(maxf(s-.0001,0),t,region,side)
	var dt:=_forebody_point(s,minf(1,t+.0001),region,side)-_forebody_point(s,maxf(0,t-.0001),region,side)
	var n:=dt.cross(ds).normalized();var p:=_forebody_point(s,t,region,side)
	var cy:=_loft_value(_sections,p.z).y
	if n.dot(Vector3(p.x,p.y-cy,0))<0:n=-n
	if n.length_squared()<.5:n=Vector3(side,0,0)
	return n
func _forebody_triangle(st:SurfaceTool,coords:Array[Vector2],region:int,side:float,glass:SurfaceTool)->void:
	var poly:Array=[]
	for uv:Vector2 in coords:poly.append({"v":_forebody_point(uv.x,uv.y,region,side),"n":_forebody_normal(uv.x,uv.y,region,side)})
	if region==2:_forebody_window_split(poly,st,glass)
	else:_forebody_emit(st,poly)
func _build_flat_forebody(body:SurfaceTool,glass:SurfaceTool)->void:
	_prepare_forebody_rails();_transition_edges={"front":[],"rear":[]};_gather_transition_edges=true;set_meta("airliner_transition_strips",[])
	for side in [-1.0,1.0]:
		for segment in _forebody_rails.size()-1:
			for region in 3:
				var target:=glass if region==1 and bool(_forebody_rails[segment].glass_to_next) else body
				var across:=1 if region==1 else 24
				for j in 12:
					var sa:=float(segment)+float(j)/12;var sb:=float(segment)+float(j+1)/12
					var ts:Array[float]=[]
					for k in across+1:ts.append(float(k)/across)
					if region==2:
						for at in [sa,(sa+sb)*.5,sb]:ts.append(_forebody_anchor_t(at))
					ts.sort()
					for k in ts.size()-1:
						var ta:=ts[k];var tb:=ts[k+1]
						if tb-ta<.000001:continue
						_forebody_triangle(target,[Vector2(sa,ta),Vector2(sb,ta),Vector2(sb,tb)],region,side,glass)
						_forebody_triangle(target,[Vector2(sa,ta),Vector2(sb,tb),Vector2(sa,tb)],region,side,glass)
	_gather_transition_edges=false
	var first:Dictionary=_cockpit_panes()[0];var points:Array=first.plane_points
	var a:Vector3=points[0];var b:Vector3=points[1]
	_panel(_parts.fuselage,[Vector3(-maxf(.045,a.x),a.y,a.z),Vector3(maxf(.045,a.x),a.y,a.z),Vector3(maxf(.045,b.x),b.y,b.z),Vector3(-maxf(.045,b.x),b.y,b.z)],Vector3(0,0,.018),"paint")

func _forebody_clip_half(poly:Array,edge_a:Vector2,edge_b:Vector2,inside:bool)->Array:
	var out:Array=[]
	if poly.is_empty():return out
	for i in poly.size():
		var a:Dictionary=poly[i];var b:Dictionary=poly[(i+1)%poly.size()]
		var pa:=Vector2(a.v.z,a.v.y);var pb:=Vector2(b.v.z,b.v.y)
		var da:=(edge_b-edge_a).cross(pa-edge_a);var db:=(edge_b-edge_a).cross(pb-edge_a)
		var oka:=da<=.0000001 if inside else da>=-.0000001;var okb:=db<=.0000001 if inside else db>=-.0000001
		if oka:out.append(a)
		if oka!=okb:
			var t:=clampf(da/(da-db),0,1);out.append({"v":Vector3(a.v).lerp(b.v,t),"n":Vector3(a.n).lerp(b.n,t).normalized()})
	return out
func _forebody_emit(st:SurfaceTool,poly:Array)->void:
	if _gather_transition_edges:
		for item in poly:
			if absf(float(item.v.z)-_forebody_start())<.00005:_transition_edges.front.append(item.duplicate())
			if absf(float(item.v.z)-_forebody_cut())<.00005:_transition_edges.rear.append(item.duplicate())
	for i in range(1,poly.size()-1):
		var tri:Array=[poly[0],poly[i],poly[i+1]]
		var cross:Vector3=(Vector3(tri[1].v)-tri[0].v).cross(Vector3(tri[2].v)-tri[0].v)
		if cross.length_squared()<.000000000001:continue
		var order:Array=[0,1,2] if cross.dot(Vector3(tri[0].n)+tri[1].n+tri[2].n)<0 else [0,2,1]
		for k in order:st.set_normal(tri[k].n);st.add_vertex(tri[k].v)
func _forebody_window_split(poly:Array,body:SurfaceTool,glass:SurfaceTool)->void:
	var low_z:=INF;var hi_z:=-INF;var low_y:=INF;var hi_y:=-INF
	for p in poly:low_z=minf(low_z,p.v.z);hi_z=maxf(hi_z,p.v.z);low_y=minf(low_y,p.v.y);hi_y=maxf(hi_y,p.v.y)
	for w in _windows:
		if hi_z<w.x-w.z or low_z>w.x+w.z or hi_y<w.y-.20 or low_y>w.y+.20:continue
		var contour:Array[Vector2]=[]
		for i in 17:
			var z:=w.x-w.z+float(i)/16*w.z*2;contour.append(Vector2(z,w.y+_window_height(w,z)))
		for i in 17:
			var z:=w.x+w.z-float(i)/16*w.z*2;contour.append(Vector2(z,w.y-_window_height(w,z)))
		var remaining:Array=poly
		for i in contour.size():
			var a:Vector2=contour[i];var b:Vector2=contour[(i+1)%contour.size()]
			_forebody_emit(body,_forebody_clip_half(remaining,a,b,false));remaining=_forebody_clip_half(remaining,a,b,true)
			if remaining.is_empty():return
		_forebody_emit(glass,remaining);return
	_forebody_emit(body,poly)
func _forebody_lower_coordinate(z:float,y:float)->Vector2:
	for i in _forebody_rails.size()-1:
		var a:Vector3=_forebody_rails[i].lower;var b:Vector3=_forebody_rails[i+1].lower
		if z<a.z-.000001 or z>b.z+.000001:continue
		var f:=clampf(inverse_lerp(a.z,b.z,z),0,1);var rail:=a.lerp(b,f)
		var bottom:=_loft_point(_sections,z,PI,_hull_rx,_hull_ry)
		return Vector2(float(i)+f,clampf((rail.y-y)/(rail.y-bottom.y),0,1))
	return Vector2.ZERO

func _forebody_anchor_t(s:float)->float:
	var segment:=mini(int(floor(s)),_forebody_rails.size()-2);var f:=clampf(s-float(segment),0,1)
	var rail:Vector3=Vector3(_forebody_rails[segment].lower).lerp(_forebody_rails[segment+1].lower,f)
	var bottom:=_loft_point(_sections,rail.z,PI,_hull_rx,_hull_ry)
	var anchor_y:=maxf(_loft_value(_sections,rail.z).y,rail.y-.30)
	return clampf((rail.y-anchor_y)/(rail.y-bottom.y),0,1)

# Join unlike tessellations by zippering the actual end-ring polylines. Both
# ends retain their existing vertices; inserted samples stay on existing edges.
func _sort_transition_ring(entries:Array,z:float)->Array:
	var unique:Dictionary={};var cy:=_loft_value(_sections,z).y
	for item in entries:
		var p:Vector3=item.v;var key:=p.snapped(Vector3(.000001,.000001,.000001))
		if unique.has(key):continue
		var angle:=fposmod(atan2(p.x,p.y-cy),TAU)
		if angle<.000001 or angle>TAU-.000001:angle=0
		unique[key]={"v":p,"n":Vector3(item.n),"angle":angle}
	var ring:Array=unique.values();ring.sort_custom(func(a:Dictionary,b:Dictionary)->bool:return float(a.angle)<float(b.angle));return ring
func _ordinary_ring(z:float,probe:float)->Array:
	var entries:Array=[]
	for bound in _surface_boundaries(probe):
		var q:=Vector2(z,_bound_angle(bound,z));entries.append({"v":_hull_point(q.x,q.y),"n":_hull_normal(q.x,q.y)})
	return _sort_transition_ring(entries,z)
func _sample_transition_ring(ring:Array,angle:float)->Dictionary:
	for i in ring.size():
		var a:Dictionary=ring[i];var b:Dictionary=ring[(i+1)%ring.size()];var lo:=float(a.angle);var hi:=float(b.angle)
		if i==ring.size()-1:hi+=TAU
		var at:=angle
		if i==ring.size()-1 and at<lo:at+=TAU
		if at<lo-.00000001 or at>hi+.00000001:continue
		var t:=clampf((at-lo)/maxf(.0000000001,hi-lo),0,1)
		return {"v":Vector3(a.v).lerp(b.v,t),"n":Vector3(a.n).lerp(b.n,t).normalized()}
	return {"v":ring[0].v,"n":ring[0].n}
func _stitch_transition(body:SurfaceTool,glass:SurfaceTool,a:Array,b:Array,za:float,zb:float)->void:
	get_meta("airliner_transition_strips").append([za,zb])
	var angles:Array[float]=[0.0,TAU]
	for ring in [a,b]:
		for item in ring:angles.append(float(item.angle))
	angles.sort();var unique:Array[float]=[]
	for angle in angles:
		if unique.is_empty() or angle-unique[-1]>.00000001:unique.append(angle)
	for i in unique.size()-1:
		var lo:=unique[i];var hi:=unique[i+1]
		var aa:=_sample_transition_ring(a,lo);var ab:=_sample_transition_ring(a,hi);var ba:=_sample_transition_ring(b,lo);var bb:=_sample_transition_ring(b,hi)
		var center:Vector3=(Vector3(aa.v)+ab.v+ba.v+bb.v)*.25;var angle:=_angle_for_y((za+zb)*.5,center.y)*signf(center.x)
		var target:=glass if _is_glass((za+zb)*.5,angle) else body
		_forebody_emit(target,[aa,ab,bb]);_forebody_emit(target,[aa,bb,ba])
