class_name IndependentAirframes
extends RefCounted
## Ten distinct additions, appended after the existing seventeen variants.
const Single=preload("res://aircraft_profiles/single_engine_profiles.gd")
const Rotor=preload("res://aircraft_profiles/rotorcraft_profiles.gd")
const Fighter=preload("res://aircraft_profiles/f35a_profile.gd")
const Airliners=preload("res://aircraft_profiles/airliner_profiles.gd")
const F22=preload("res://aircraft_profiles/f22a_profile.gd")
const SU27=preload("res://aircraft_profiles/su27s_profile.gd")
const Rafale=preload("res://aircraft_profiles/rafale_c_profile.gd")
const IDS:=["c172s","pc12_ngx","uh60m","ch47f","f35a","a320_200","b747_8i","f22a","su27s","rafale_c"]
const FAMILIES:=["c172","pc12","uh60","ch47","f35","a320","b747","f22","su27","rafale"]
const PATHS:=["c172s_aircraft","pc12_ngx_aircraft","uh60m_aircraft","ch47f_aircraft","f35a_aircraft","a320_aircraft","b7478_aircraft","f22a_aircraft","su27s_aircraft","rafale_c_aircraft"]
static func profiles(existing:Array[Dictionary])->Array[Dictionary]:
	var by_id:Dictionary={}
	for p:Dictionary in existing:by_id[str(p.id)]=p
	var result:Array[Dictionary]=[]
	for i in IDS.size():
		var id:String=IDS[i];var p:Dictionary={}
		match i:
			0,1:p=Single.profile(id,by_id.kestrel)
			2,3:p=Rotor.profile(id,by_id.osprey_h6)
			4:p=Fighter.profile(by_id.tempest_f7)
			5,6:p=Airliners.profile(id,by_id.aurora_j90)
			7:p=F22.profile(by_id.tempest_f7)
			8:p=SU27.profile(by_id.tempest_f7)
			9:p=Rafale.profile(by_id.tempest_f7)
		p.independent_airframe_family_id=FAMILIES[i]
		p.reference_builder_path="res://aircraft_visuals/%s.gd"%PATHS[i]
		p.reference_id=id;p.reference_geometry_revision=int(p.get("reference_geometry_revision",1));p.reference_physics_revision=int(p.get("reference_physics_revision",1));p.geometry_version=p.reference_geometry_revision
		p.reference_physics_baseline_revision=p.reference_physics_revision
		p.geometry_status="review_pending";p.integration_pending=true
		p.uncalibrated_rotation_guidance=true
		p.description="独立真实机型外形候选；驾驶舱、操纵与任务仍在逐项验证。"
		p.initial_fuel_fraction=float(p.get("initial_fuel_fraction",.65))
		p.usable_fuel_capacity_kg=float(p.get("usable_fuel_capacity_kg",p.fuel_capacity_kg))
		p.operating_empty_mass_kg=float(p.get("operating_empty_mass_kg",float(p.mass)-float(p.fuel_capacity_kg)))
		p.mtow_kg=float(p.get("mtow_kg",p.get("max_takeoff_mass_kg",p.get("maximum_takeoff_mass_kg",0))))
		p.flap_preset_count=1 if p.family=="helicopter" else int(p.get("flap_preset_count",4))
		result.append(p)
	return result
