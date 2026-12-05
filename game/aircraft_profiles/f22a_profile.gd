extends RefCounted
const Visual=preload("res://aircraft_visuals/f22a_aircraft.gd")
static func profile(scaffold:Dictionary)->Dictionary:
	var p:Dictionary={}
	for key in ["thrust","pitch_rate","roll_rate","yaw_rate","jet_spool_up_s","jet_spool_down_s","cm_elevator","cl_aileron","control_schema","color","minimum_runway_m","ground_compliance_m"]:
		if scaffold.has(key):p[key]=scaffold[key].duplicate(true) if scaffold[key] is Dictionary or scaffold[key] is Array else scaffold[key]
	p.merge(Visual.geometry_contract({}),true)
	p.reference_source_urls.append("https://www.af.mil/About-Us/Fact-Sheets/Display/Article/104506/f-22-raptor/")
	p.id="f22a";p.name="F-22A Raptor";p.family="fighter";p.backend="jet";p["class"]="TWIN-ENGINE PITCH-VECTORING FIGHTER";p.independent_airframe_family="f22";p.independent_airframe_family_id="f22"
	p.reference_builder_path="res://aircraft_visuals/f22a_aircraft.gd";p.geometry_status="review_pending";p.reference_physics_revision=1;p.reference_physics_baseline_revision=1;p.geometry_version=1
	p.description="独立F-22A外形：双矩形矢量喷口、深进气道和单座驾驶舱；游戏飞行参数仍需校准。"
	# USAF fact-sheet weight/fuel and minimum stated thrust; local coefficients are estimates.
	p.published_empty_mass_kg=43340.*.45359237;p.operating_empty_mass_kg=p.published_empty_mass_kg+100.;p.fuel_capacity_kg=18000.*.45359237;p.usable_fuel_capacity_kg=p.fuel_capacity_kg;p.mass=p.operating_empty_mass_kg+p.fuel_capacity_kg;p.mtow_kg=83500.*.45359237
	p.mass_basis="USAF43340lb empty plus100kg authored pilot/equipment plus18000lb source internal fuel; no external stores"
	p.afterburner_thrust_n=2.*35000.*4.4482216153;p.dry_thrust_n=2.*24000.*4.4482216153;p.dry_thrust_basis="Authored game estimate; not manufacturer certified dry thrust";p.afterburner_thrust_basis="USAF35000lb class per engine minimum treated as game baseline"
	p.thrust_vectoring_enabled=true;p.nozzle_rate_rad_s=.65;p.engine_count=2;p.cargo=0.;p.max_speed=600.;p.stall_speed=70.;p.cl_max=1.60;p.cd0=.026;p.limit_load=9.;p.fuel_endurance_s=6500.;p.vtol=false;p.floatplane=false;p.parked_nacelle_blend=0.;p.fixed_gear=false;p.mean_chord=4.2;p.flap_preset_count=4
	p.aerodynamic_calibration_status="Published envelope/area; dry thrust, speed cap, MAC, stall, coefficients and moments are authored game estimates"
	p.capabilities=["gear","flaps","autopilot","afterburner","engine_shutdown"];p.cg_basis="Authored geometry/gear datum, not a published CG/loading envelope";p.initial_fuel_fraction=.65
	return p
