extends RefCounted
## Exact original public dimensional/contact contracts. No geometry construction.

static func reference_id(p:Dictionary)->String:
	return str(p.get("reference_id",{"atlas":"c130j","atlas_sentinel":"hc130j","mammoth_stretch":"c130j_30","mammoth":"a400m"}.get(str(p.get("id","atlas")),"c130j")))

static func cargo_geometry_contract(p:Dictionary)->Dictionary:
	var ref:=reference_id(p);var a400:=ref=="a400m";var stretch:=ref=="c130j_30"
	var fore:=2.54 if stretch else 0.0;var aft:=2.04 if stretch else 0.0
	var c:={"reference_id":ref,"length":45.1 if a400 else 34.37 if stretch else 29.79,"wingspan":42.4 if a400 else 40.41,"height":14.7 if a400 else 11.84,"fuselage_radius":2.70 if a400 else 2.16,"gear_height":3.50 if a400 else 2.75,"gear_track":3.18 if a400 else 2.17,"gear_main_z":0.85 if a400 else 0.56,"gear_nose_z":-14.50 if a400 else -9.20-fore,"cockpit_eye":Vector3(-0.73,1.74,-15.30) if a400 else Vector3(-0.64,1.48,-8.18-fore),"nose_z":-19.6 if a400 else -12.70-fore,"tail_z":25.5 if a400 else 17.09+aft,"cargo_floor_y":-1.08 if a400 else -1.45,"cargo_start_z":-8.30 if a400 else -6.35-fore,"cargo_end_z":9.40 if a400 else 5.84+aft,"cargo_width":4.0 if a400 else 3.05,"ramp_length":5.55 if a400 else 3.25,"prop_radius":2.665 if a400 else 2.0574,"prop_blades":8 if a400 else 6,"engine_x":[6.90,13.25] if a400 else [6.05,11.55],"engine_y":1.12 if a400 else 1.42,"engine_z":[-7.0,-5.2] if a400 else [-1.25,-0.88],"prop_z":[-9.20,-7.4] if a400 else [-3.50,-3.13],"tailplane_y":10.83 if a400 else 2.13,"fin_top_y":11.20 if a400 else 9.09,"fore_plug_m":fore,"aft_plug_m":aft,"gear_main_wheel_radius":0.56 if a400 else 0.55,"gear_nose_wheel_radius":0.40 if a400 else 0.40}
	c["geometry_datum"]={"description":"Original wing-centre construction datum; public-view station fit","nose_to_origin_m":-float(c.nose_z),"ground_to_origin_m":float(c.gear_height)}
	c["cabin_eye_bounds"]=AABB(Vector3(-0.45,float(c.cargo_floor_y)+1.5,float(c.cargo_start_z)+0.65),Vector3(0.9,0.25,float(c.cargo_end_z)-float(c.cargo_start_z)-1.3))
	c["collision_components"]=_collision_contract(c)
	return c

static func _cap(id:String,group:String,a:Vector3,b:Vector3,r:float,role:String="body")->Dictionary:
	return {"id":id,"group":group,"shape":"capsule","a":a,"b":b,"radius":r,"role":role}

static func _wheel(id:String,p:Vector3,r:float)->Dictionary:
	return {"id":id,"group":"gear","shape":"sphere","center":p,"radius":r,"role":"wheel"}

static func _collision_contract(c:Dictionary)->Array[Dictionary]:
	var a400:bool=c.reference_id=="a400m";var r:float=c.fuselage_radius;var aft:float=c.aft_plug_m
	var result:Array[Dictionary]=[]
	result.append(_cap("fuselage","fuselage",Vector3(0,0,float(c.nose_z)+5.0),Vector3(0,0,float(c.cargo_end_z)-0.3),r*0.85))
	result.append(_cap("fuselage","fuselage",Vector3(0,-0.30,float(c.nose_z)+0.65),Vector3(0,0,float(c.nose_z)+3.8),r*0.38))
	result.append(_cap("fuselage","fuselage",Vector3(0,1,float(c.cargo_end_z)),Vector3(0,2.1 if a400 else 1.8,float(c.tail_z)-1.0),0.55))
	for side in [-1.0,1.0]:
		var wingid:="wing_left" if side<0 else "wing_right"
		for fraction in [0.12,0.48,0.85]:
			var root_le:=-6.0 if a400 else -1.28;var tip_le:=0.25 if a400 else -0.35
			var root_chord:=7.25 if a400 else 5.15;var tip_chord:=2.5 if a400 else 2.55
			result.append(_cap(wingid,"wing",Vector3(side*r*0.7,2.27 if a400 else 1.88,root_le+root_chord*fraction),Vector3(side*float(c.wingspan)*0.49,1.30 if a400 else 2.17,tip_le+tip_chord*fraction),0.18))
		result.append(_cap("tail_horizontal","control",Vector3(side*0.3,float(c.tailplane_y),18.0 if a400 else 11.3+aft),Vector3(side*(9.55 if a400 else 8.025),float(c.tailplane_y),23.6 if a400 else 14.3+aft),0.22))
		var gearid:="gear_left" if side<0 else "gear_right"
		for axle in (3 if a400 else 2):
			var z:float=c.gear_main_z+(float(axle)-1.0)*1.10 if a400 else c.gear_main_z+(float(axle)-0.5)*1.12
			for pair in ([-1.0,1.0] if a400 else [0.0]):
				result.append(_wheel(gearid,Vector3(side*float(c.gear_track)+float(pair)*0.31,-float(c.gear_height)+float(c.gear_main_wheel_radius),z),float(c.gear_main_wheel_radius)))
		for slot in 2:
			var i:=slot if side<0 else slot+2
			result.append(_cap("engine_%d"%i,"engine",Vector3(side*float(c.engine_x[slot]),float(c.engine_y),float(c.prop_z[slot])+0.15),Vector3(side*float(c.engine_x[slot]),float(c.engine_y),float(c.engine_z[slot])+2.0),0.61 if a400 else 0.49))
	result.append(_cap("tail_vertical","control",Vector3(0,2.0,14.0 if a400 else 10.0+aft),Vector3(0,float(c.fin_top_y)-0.25,23.0 if a400 else 15.00+aft),0.28))
	for pair in [-1.0,1.0]:result.append(_wheel("gear_nose",Vector3(pair*0.23,-float(c.gear_height)+float(c.gear_nose_wheel_radius),float(c.gear_nose_z)),float(c.gear_nose_wheel_radius)))
	return result

static func c27_geometry_contract(_p:Dictionary)->Dictionary:
	var c:={"reference_id":"c27j","length":22.70,"wingspan":28.70,"height":9.60,"fuselage_radius":1.775,"gear_height":2.45,"gear_track":1.835,"gear_main_z":1.18,"gear_nose_z":-5.12,"cockpit_eye":Vector3(-0.54,1.20,-6.0),"nose_z":-9.60,"tail_z":13.10,"cargo_floor_y":-1.10,"cargo_start_z":-4.10,"cargo_end_z":4.48,"cargo_width":2.45,"cargo_max_width":3.33,"cargo_height":2.60,"ramp_length":3.02,"prop_radius":2.055,"prop_blades":6,"engine_x":[4.75],"engine_y":1.03,"engine_z":[-0.85],"prop_z":[-3.10],"tailplane_y":0.85,"fin_top_y":7.15,"fore_plug_m":0.0,"aft_plug_m":0.0,"gear_main_wheel_radius":0.483,"gear_nose_wheel_radius":0.365}
	c["geometry_datum"]={"description":"Original near-wing datum; baseline public-photo station fit","nose_to_origin_m":9.60,"ground_to_origin_m":2.45}
	c["cabin_eye_bounds"]=AABB(Vector3(-0.32,0.40,-3.45),Vector3(0.64,0.20,7.28))
	var colliders:Array[Dictionary]=[]
	colliders.append(_cap("fuselage","fuselage",Vector3(0,0,-5.95),Vector3(0,0,4.20),1.53))
	colliders.append(_cap("fuselage","fuselage",Vector3(0,-0.18,-8.90),Vector3(0,-0.06,-6.40),0.60))
	colliders.append(_cap("fuselage","fuselage",Vector3(0,0.6,5.1),Vector3(0,1.22,12.70),0.43))
	for side in [-1.0,1.0]:
		var wing_id:="wing_left" if side<0 else "wing_right"
		for f in [0.1,0.48,0.86]:colliders.append(_cap(wing_id,"wing",Vector3(side*1.1,1.70,-1.15+f*3.92),Vector3(side*14.1,1.76,0.2+f*1.65),0.14))
		colliders.append(_cap("tail_horizontal","control",Vector3(side*0.1,0.85,9.4),Vector3(side*6.12,0.96,10.25),0.15))
		colliders.append(_cap("engine_0" if side<0 else "engine_1","engine",Vector3(side*4.75,1.03,-2.93),Vector3(side*4.75,1.30,1.53),0.53))
		for dz in [-0.54,0.54]:colliders.append(_wheel("gear_left" if side<0 else "gear_right",Vector3(side*1.835,-2.45+0.483,1.18+dz),0.483))
	colliders.append(_cap("tail_vertical","control",Vector3(0,1.70,7.1),Vector3(0,6.98,10.70),0.21))
	for side in [-1.0,1.0]:colliders.append(_wheel("gear_nose",Vector3(side*0.22,-2.45+0.365,-5.12),0.365))
	c["collision_components"]=colliders
	return c
