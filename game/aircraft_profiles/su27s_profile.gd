extends RefCounted
const Visual=preload("res://aircraft_visuals/su27s_aircraft.gd")
static func profile(scaffold:Dictionary)->Dictionary:
	var p:Dictionary={}
	for key in ["thrust","pitch_rate","roll_rate","yaw_rate","jet_spool_up_s","jet_spool_down_s","cm_elevator","cl_aileron","control_schema","color","minimum_runway_m","ground_compliance_m"]:
		if scaffold.has(key):p[key]=scaffold[key].duplicate(true) if scaffold[key] is Dictionary or scaffold[key] is Array else scaffold[key]
	p.merge(Visual.geometry_contract({}),true)
	p.id="su27s";p.name="Su-27S Flanker";p.family="fighter";p.backend="jet";p.independent_airframe_family="su27";p["class"]="TWIN-ENGINE SINGLE-SEAT FIGHTER"
	p.description="Original Su-27S/SK clean single-seat reconstruction; nominal institutional envelope and estimated game coefficients"
	p.reference_builder_path="res://aircraft_visuals/su27s_aircraft.gd";p.geometry_version=1;p.geometry_status="review_pending";p.reference_physics_revision=1;p.flap_preset_count=4
	p.operating_empty_mass_kg=16400.0;p.fuel_capacity_kg=9400.0;p.usable_fuel_capacity_kg=9400.0;p.mass=25800.0;p.mtow_kg=30000.0
	p.mass_basis="Authored provisional gameplay estimates; no primary-verified Su27S mass/fuel table in current source pass"
	p.dry_thrust_n=150000.0;p.afterburner_thrust_n=245000.0;p.thrust_basis="Total twin-engine provisional gameplay estimates, not primary-verified engine rating"
	p.engine_count=2;p.cargo=0.0;p.max_speed=560.0;p.stall_speed=69.0;p.cl_max=1.55;p.cd0=.030;p.limit_load=9.0;p.fuel_endurance_s=7400.0
	p.vtol=false;p.floatplane=false;p.parked_nacelle_blend=0.0;p.fixed_gear=false;p.mean_chord=4.8
	p.aerodynamic_calibration_status="62m2 estimated reference area not primary verified; all coefficients, moments and speeds authored for gameplay"
	p.capabilities=["gear","flaps","autopilot","afterburner","engine_shutdown"];p.cg_basis="Authored visual and gear datum, not source-certified CG/loading envelope"
	return p
