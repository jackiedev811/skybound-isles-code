extends RefCounted
const Visual=preload("res://aircraft_visuals/f35a_aircraft.gd")
static func profile(scaffold:Dictionary)->Dictionary:
	var p:Dictionary={}
	# Copy only common estimated fighter-control parameters, never F16 source data.
	for key in ["thrust","pitch_rate","roll_rate","yaw_rate","jet_spool_up_s","jet_spool_down_s","cm_elevator","cl_aileron","control_schema","color","minimum_runway_m","ground_compliance_m"]:
		if scaffold.has(key):p[key]=scaffold[key].duplicate(true) if scaffold[key] is Dictionary or scaffold[key] is Array else scaffold[key]
	p.merge(Visual.geometry_contract({}),true)
	p["class"]="CTOL SINGLE-SEAT FIGHTER";p.description="Original F35A reconstruction with source dimensions and estimated game flight coefficients";p.geometry_version=int(p.reference_geometry_revision);p.flap_preset_count=4
	p.id="f35a";p.name="F-35A Lightning II";p.family="fighter";p.backend="jet";p.independent_airframe_family="f35"
	p.reference_builder_path="res://aircraft_visuals/f35a_aircraft.gd";p.geometry_status="review_pending";p.reference_physics_revision=3
	# Coherent Lockheed May2020 source edition; don't splice later USAF fuel/thrust.
	p.published_empty_mass_kg=29300.0*.45359237
	p.operating_empty_mass_kg=p.published_empty_mass_kg+100.0
	p.mass_basis="Published empty plus100kg authored pilot/equipment allowance plus full source internal fuel"
	p.fuel_capacity_kg=8278.0;p.usable_fuel_capacity_kg=8278.0;p.mass=p.operating_empty_mass_kg+p.fuel_capacity_kg;p.mtow_kg=70000.0*.45359237
	p.dry_thrust_n=25000.0*4.4482216153;p.afterburner_thrust_n=40000.0*4.4482216153
	p.engine_count=1;p.cargo=0.0;p.max_speed=500.0;p.stall_speed=65.0;p.cl_max=1.65;p.cd0=.028;p.limit_load=9.0;p.fuel_endurance_s=7200.0
	p.vtol=false;p.floatplane=false;p.parked_nacelle_blend=0.0;p.fixed_gear=false;p.mean_chord=3.9
	p.aerodynamic_calibration_status="Source reference area and thrust; coefficients, MAC, speed limits and moments estimated for game"
	p.capabilities=["gear","flaps","autopilot","afterburner","engine_shutdown"]
	p.cg_basis="Authored fixed visual/gear datum, not a published CG/loading envelope"
	return p
