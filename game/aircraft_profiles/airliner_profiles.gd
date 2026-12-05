extends RefCounted
const A=preload("res://aircraft_visuals/a320_aircraft.gd")
const B=preload("res://aircraft_visuals/b7478_aircraft.gd")
static func profile(id:String,scaffold:Dictionary)->Dictionary:
	var big:=id=="b747_8i"
	var p:Dictionary=(B if big else A).geometry_contract({})
	# Operational control schema only; none of E175's sourced dimensions/mass copied.
	p.control_schema=scaffold.control_schema.duplicate(true)
	p.id=id;p.name="Boeing 747-8 Intercontinental" if big else "Airbus A320-214";p["class"]="FOUR-ENGINE WIDEBODY" if big else "TWIN-ENGINE NARROWBODY"
	p.family="airliner";p.backend="airliner";p.independent_airframe_family="b747" if big else "a320"
	p.description="Independent source-proportioned airframe with qualified game dynamics and simplified live cockpit"
	p.reference_builder_path="res://aircraft_visuals/b7478_aircraft.gd" if big else "res://aircraft_visuals/a320_aircraft.gd"
	p.geometry_status="review_pending";p.geometry_version=1;p.reference_physics_revision=1;p.development_integration=true
	p.color=Color("286e92");p.passenger_capacity=356 if big else 174;p.passengers=p.passenger_capacity;p.passenger_mass_kg=90.0
	p.cargo=35000.0 if big else 7000.0;p.maximum_takeoff_mass_kg=447695.0 if big else 78000.0;p.mtow_kg=p.maximum_takeoff_mass_kg
	p.max_speed=255.0 if big else 245.0;p.stall_speed=75.0 if big else 62.0;p.thrust=4.0;p.pitch_rate=.30 if big else .42;p.roll_rate=.32 if big else .48;p.yaw_rate=.18 if big else .23
	p.jet_spool_up_s=5.8 if big else 4.8;p.jet_spool_down_s=3.5 if big else 2.8;p.limit_load=2.5;p.cl_max=1.7;p.cd0=.026 if big else .025;p.oswald=.80
	p.cm_elevator=.80 if big else .45;p.cl_aileron=.13 if big else .15;p.mean_chord=8.30 if big else 4.193
	p.fuel_endurance_s=48000.0 if big else 18000.0;p.minimum_runway_m=3600.0 if big else 2400.0
	p.flap_preset_count=4;p.fixed_gear=false;p.floatplane=false;p.vtol=false;p.parked_nacelle_blend=0.0;p.ground_compliance_m=.04
	p.capabilities=["cargo","cabin","passengers","gear","flaps","autopilot","comfort","engine_shutdown"]
	p.aerodynamic_calibration_status="Source-qualified dimensions/thrust/fuel; area values primary-unconfirmed; coefficients/control/inertia/MAC/CG are authored game estimates"
	p.cg_basis="Fixed authored visual datum with source-derived gear stations; not an OEM loaded CG or WBM envelope"
	return p
