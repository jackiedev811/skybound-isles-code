extends RefCounted
## Fresh independent airframes; no Catalog/References recursion and no Bell dimensions.
const UH=preload("res://aircraft_visuals/uh60m_aircraft.gd")
const CH=preload("res://aircraft_visuals/ch47f_aircraft.gd")
static func profile(id:String,scaffold:Dictionary)->Dictionary:
	if id not in ["uh60m","ch47f"]:return {}
	var tandem:=id=="ch47f"
	var p:Dictionary=(CH if tandem else UH).geometry_contract({})
	p.control_schema=scaffold.get("control_schema",{}).duplicate(true)
	p.id=id;p.name="Boeing CH-47F Block II" if tandem else "Sikorsky UH-60M Black Hawk"
	p["class"]="TANDEM-ROTOR TRANSPORT" if tandem else "TWIN-ENGINE UTILITY HELICOPTER"
	p.family="helicopter";p.backend="tandem_rotor" if tandem else "rotorcraft"
	p.independent_airframe_family="ch47" if tandem else "uh60"
	p.reference_builder_path="res://aircraft_visuals/ch47f_aircraft.gd" if tandem else "res://aircraft_visuals/uh60m_aircraft.gd"
	p.description="Independent real-reference rotorcraft; simplified systems and qualified game flight model"
	p.geometry_status="review_pending";p.geometry_version=1;p.reference_physics_revision=1;p.development_integration=true
	p.color=Color("777866") if tandem else Color("454e44")
	var historical_empty:=12156.275516 if tandem else 5669.904625
	var crew_estimate:=270.0 if tandem else 180.0
	p.operating_empty_mass_kg=historical_empty+crew_estimate
	p.fuel_capacity_kg=4088.0*0.8 if tandem else 360.0*3.785411784*0.8
	p.mass=p.operating_empty_mass_kg+p.fuel_capacity_kg
	p.initial_fuel_fraction=.75;p.fuel_endurance_s=10800.0 if tandem else 9000.0
	p.maximum_takeoff_mass_kg=24494.0 if tandem else 9979.0;p.mtow_kg=p.maximum_takeoff_mass_kg
	p.cargo=11000.0 if tandem else 2500.0
	p.max_speed=87.0 if tandem else 82.0;p.stall_speed=0.0;p.thrust=12.0
	p.pitch_rate=.55;p.roll_rate=.65;p.yaw_rate=.40
	p.limit_load=2.5;p.wing_area=1.0;p.cl_max=1.0;p.floatplane=false;p.vtol=false
	p.fixed_gear=true;p.landing_gear_mode="wheels";p.ground_compliance_m=.12;p.minimum_runway_m=0.0
	p.capabilities=["cargo","cabin","rotor","collective","cyclic","pedals","hover_hold","autopilot","engine_shutdown"]
	if tandem:p.capabilities.append("ramp")
	p.inertia_pitch=220000.0 if tandem else 110000.0;p.inertia_yaw=240000.0 if tandem else 130000.0;p.inertia_roll=100000.0 if tandem else 42000.0
	p.mass_source_qualification={"empty_kg":historical_empty,"empty_basis":"Army2018 explicitly estimated BlockII empty" if tandem else "Sikorsky historical nominal UH60M empty, not equipped OEW","crew_mass_estimate_kg":crew_estimate,"fuel_density_kg_l":.8,"fuel_unusable_estimate_kg":0.0,"initial_fraction_is_game_choice":true,"source":"https://api.army.mil/e2/c/downloads/533115.pdf" if tandem else "https://sikorskyarchives.com/home/sikorsky-product-history/helicopter-innovation-era/sikorsky-s-70a-uh-60m-black-hawk-family/","fuel_volume_source":"https://www.boeing.com/defense/military-rotorcraft/h-47-chinook" if tandem else "Army FM3-04 March2025 p109"}
	p.aerodynamic_calibration_status="Reduced-order rotor game model; inertia, damping, pitch range and duration limits not calibrated to flight-test data"
	if tandem:
		p.rotor_blade_count=3;p.rotor_blade_chord_m=.8128;p.rotor_section_lift_slope_rad=5.7;p.rotor_collective_pitch_range_rad=.25
		p.rotor_profile_power_w=150000.0
	else:
		#2.982MW is contingency reference, NOT continuously implemented power.
		p.shaft_power_w=2500000.0;p.engine_shaft_power_w=1250000.0
		p.shaft_power_semantics="Total game continuous estimate2.5MW; GE2x2000shp contingency reference not treated as unlimited continuous power"
		p.rotor_profile_power_w=105000.0;p.rotor_drive_torque_limit_nm=185000.0
		p.rotor_ct_slope=4.0*.55/(PI*8.1788)*5.7/6.0;p.rotor_collective_pitch_range_rad=.25
		p.rotor_body_drag_axes=Vector3(5,7,1.6);p.rotor_rate_damping=Vector3(100000,140000,55000)
		p.tail_rotor_yaw_arm_m=9.9314;p.tail_rotor_mast_position=Vector3(.42,2.1811,9.9314)
		p.tail_rotor_force_direction=Vector3(cos(deg_to_rad(20)),sin(deg_to_rad(20)),0);p.tail_rotor_rotation_sign=1.0
		p.physical_rotor_mast_forces=true;p.rotor_hub_control_arm_m=.60
	return p
