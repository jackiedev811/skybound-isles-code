extends RefCounted
const Visual=preload("res://aircraft_visuals/rafale_c_aircraft.gd")
static func profile(scaffold:Dictionary)->Dictionary:
	var p:Dictionary={}
	for key in ["thrust","pitch_rate","roll_rate","yaw_rate","jet_spool_up_s","jet_spool_down_s","cm_elevator","cl_aileron","control_schema","color","minimum_runway_m","ground_compliance_m"]:
		if scaffold.has(key):p[key]=scaffold[key].duplicate(true) if scaffold[key] is Dictionary or scaffold[key] is Array else scaffold[key]
	p.merge(Visual.geometry_contract({}),true)
	p.id="rafale_c";p.name="Dassault Rafale C";p.family="fighter";p.backend="jet";p.independent_airframe_family="rafale"
	p["class"]="CANARD-DELTA FIGHTER";p.description="Original clean Rafale C, source envelope and estimated game aerodynamics"
	p.reference_builder_path="res://aircraft_visuals/rafale_c_aircraft.gd";p.geometry_status="review_pending";p.geometry_version=1;p.reference_physics_revision=1
	p.published_empty_mass_class_kg=10000.0;p.operating_empty_mass_kg=10100.0;p.mass_basis="Dassault 10t empty class treated as nominal plus100kg authored pilot allowance; not certified exact C operating weight"
	p.fuel_capacity_kg=4700.0;p.usable_fuel_capacity_kg=4700.0;p.mass=p.operating_empty_mass_kg+p.fuel_capacity_kg;p.mtow_kg=24500.0
	p.dry_thrust_n=2*10971.0*4.4482216153;p.afterburner_thrust_n=2*16620.0*4.4482216153;p.thrust_basis="Dassault per-engine M88-2 dry10971lbf/reheat16620lbf summed across2 engines"
	p.engine_count=2;p.cargo=0.0;p.max_speed=500.0;p.stall_speed=59.0;p.cl_max=1.8;p.cd0=.027;p.limit_load=9.0;p.fuel_endurance_s=5000.0
	p.vtol=false;p.floatplane=false;p.fixed_gear=false;p.parked_nacelle_blend=0.0;p.mean_chord=4.2;p.flap_preset_count=4
	p.aerodynamic_calibration_status="Source dimensions/fuel and engine thrust; reference area provisional, coefficients/MAC/speed caps/canard mixing estimated"
	p.cg_basis="Authored fixed geometry datum, not published CG/loading envelope"
	p.capabilities=["gear","flaps","autopilot","afterburner","engine_shutdown"]
	return p
