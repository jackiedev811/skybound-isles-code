class_name AircraftReferences
extends RefCounted
## A reviewed identity is never inferred from the existence of a mesh script.
const REGISTRY_PATH := "res://data/real_aircraft_references.json"
const Frames=preload("res://aircraft_frames.gd")
const Portable152 = preload("res://aircraft_visuals/portable_resource_contract152.gd")
const AERODYNAMICS_PATH := "res://data/real_aircraft_aerodynamics.json"
const PERFORMANCE_PATH := "res://data/real_aircraft_performance.json"
const BUILDERS := {
	"real_turboprop":"res://aircraft_visuals/real_turboprop_aircraft.gd",
	"v22":"res://aircraft_visuals/v22_aircraft.gd",
	"real_cargo":"res://aircraft_visuals/real_cargo_aircraft.gd",
	"c130_refinement":"res://aircraft_visuals/c130_refinement.gd",
	"real_rotorcraft":"res://aircraft_visuals/real_rotorcraft_aircraft.gd",
	"real_transport":"res://aircraft_visuals/c27j_aircraft.gd",
	"real_jet":"res://aircraft_visuals/real_jet_aircraft.gd",
	"e175_original":"res://aircraft_visuals/e175_aircraft.gd",
	"c172s":"res://aircraft_visuals/c172s_aircraft.gd","pc12_ngx":"res://aircraft_visuals/pc12_ngx_aircraft.gd",
	"uh60m":"res://aircraft_visuals/uh60m_aircraft.gd","ch47f":"res://aircraft_visuals/ch47f_aircraft.gd",
	"f35a":"res://aircraft_visuals/f35a_aircraft.gd","a320_200":"res://aircraft_visuals/a320_cockpit_candidate.gd","b747_8i":"res://aircraft_visuals/b7478_aircraft.gd",
	"f22a":"res://aircraft_visuals/f22a_aircraft.gd","su27s":"res://aircraft_visuals/su27s_aircraft.gd","rafale_c":"res://aircraft_visuals/rafale_c_aircraft.gd"}
static func registry()->Dictionary:
	var data:Variant=JSON.parse_string(FileAccess.get_file_as_string(REGISTRY_PATH))
	return data if data is Dictionary else {}
static func performance()->Dictionary:
	var data:Variant=JSON.parse_string(FileAccess.get_file_as_string(PERFORMANCE_PATH))
	return data if data is Dictionary else {}
static func aerodynamics()->Dictionary:
	var data:Variant=JSON.parse_string(FileAccess.get_file_as_string(AERODYNAMICS_PATH))
	return data if data is Dictionary else {}
static func independent_airframe_inventory()->Dictionary:
	var data:Dictionary=registry();var families:Dictionary={};var ready:Dictionary={};var missing:Array[String]=[]
	for stable_id:String in data.get("slots",{}):
		var slot:Dictionary=data.slots[stable_id]
		var family_id:String=str(slot.get("independent_airframe_family_id",""))
		if family_id.is_empty():missing.append(stable_id);continue
		if not families.has(family_id):families[family_id]=[]
		families[family_id].append(stable_id)
		if activation_error(slot).is_empty():
			if not ready.has(family_id):ready[family_id]=[]
			ready[family_id].append(stable_id)
	return {"count":ready.size(),"declared_count":families.size(),"required":int(data.get("required_independent_airframes",17)),"configuration_count":data.get("slots",{}).size(),"families":families,"ready_families":ready,"missing_family_ids":missing}

static func for_slot(stable_id:String)->Dictionary:
	var all:=registry()
	var result:Dictionary=all.get("slots",{}).get(stable_id,{}).duplicate(true)
	if result.is_empty():return result
	result["stable_id"]=stable_id
	result["geometry_status"]="reference_modeled" if activation_error(result).is_empty() else "review_pending" if development_error(result).is_empty() else "not_activated"
	result["dimensions"]=all.get("verified_dimensions",{}).get(str(result.reference_id),{}).duplicate(true)
	return result
static func list_slots()->Array[String]:
	var out:Array[String]=[]
	for id in registry().get("slots",{}):out.append(str(id))
	return out
static func builder_path(slot:Dictionary)->String:
	var reference:String=str(slot.get("reference_id",""))
	if reference=="f16c":return "res://aircraft_visuals/real_fighter_aircraft.gd"
	if reference=="kc46a":return "res://aircraft_visuals/real_tanker_aircraft.gd"
	return str(BUILDERS.get(str(slot.get("builder","")),""))
static func activation_error(slot:Dictionary,verify_sources:bool=OS.has_feature("editor"))->String:
	if not bool(slot.get("enabled",false)):return "not_enabled"
	if str(slot.get("review_status","pending"))!="accepted":return "independent_review_pending"
	if not bool(slot.get("production_review_accepted",false)):return "production_route_review_pending"
	var sources:Variant=slot.get("accepted_source_sha256",{})
	var path:String=builder_path(slot)
	if path.is_empty() or not ResourceLoader.exists(path):return "builder_missing"
	if not sources is Dictionary or not sources.has(path) or sources.size()<2:return "dependency_review_manifest_missing"
	for required:String in slot.get("required_review_dependencies",[]):
		if not sources.has(required):return "required_asset_review_missing"
	if Portable152.is_payload_mode():return Portable152.verify_slot(slot,path)
	if verify_sources or Portable152.is_candidate_mode():
		for source:String in sources:
			var error:String=Portable152.verify_candidate_source(source,str(sources[source]))
			if not error.is_empty():return error
	return ""
static func development_error(slot:Dictionary)->String:
	if Portable152.is_candidate_mode():return "portable_development_forbidden"
	# Reviewed exterior candidates can run through production routing in the
	# editor for integration tests. This never enables them in exported builds.
	if not OS.has_feature("editor"):return "development_only"
	if not bool(slot.get("development_integration",false)):return "development_disabled"
	if str(slot.get("exterior_review_status","pending"))!="pass":return "exterior_review_pending"
	var path:String=builder_path(slot)
	var sources:Variant=slot.get("accepted_source_sha256",{})
	if path.is_empty() or not ResourceLoader.exists(path):return "builder_missing"
	if not sources is Dictionary or not sources.has(path) or sources.size()<2:return "dependency_review_manifest_missing"
	for required:String in slot.get("required_review_dependencies",[]):
		if not sources.has(required):return "required_asset_review_missing"
	for source:String in sources:
		var error:String=Portable152.verify_candidate_source(source,str(sources[source]))
		if not error.is_empty():return error
	return ""

static func candidate_profile(base:Dictionary)->Dictionary:
	if base.has("portable_contract_error"):return base
	var slot:Dictionary=for_slot(str(base.id))
	if Portable152.is_candidate_mode():
		var error:String=activation_error(slot) if not slot.is_empty() else "reference_missing"
		if not error.is_empty():return contract_failure(base,error)
	if slot.is_empty():return {"candidate_error":"reference_missing"}
	var path:String=builder_path(slot)
	if path.is_empty() or not ResourceLoader.exists(path):return {"candidate_error":"builder_missing","reference_id":slot.reference_id}
	var builder:Script=load(path)
	if builder==null or not builder.has_method("geometry_contract"):return {"candidate_error":"builder_contract_missing"}
	var p:Dictionary=base.duplicate(true)
	p.reference_id=str(slot.reference_id)
	p.independent_airframe_family_id=str(slot.get("independent_airframe_family_id",""))
	var geometry:Dictionary=builder.geometry_contract(p)
	if geometry.is_empty() or str(geometry.get("reference_id",p.reference_id))!=p.reference_id:return {"candidate_error":"reference_contract_mismatch"}
	p.merge(geometry,true)
	if bool(slot.get("independent_profile",false)):p.backend=base.backend # Dynamics factory is selected by the fresh profile, not a visual compatibility alias.
	p.erase("physics_cg_offset");p.erase("visual_datum_fields");p.erase("airframe_datum_offset")
	p.id=base.id
	p.reference_physics_revision=int(geometry.get("reference_physics_revision",base.get("reference_physics_baseline_revision",1) if bool(slot.get("independent_profile",false)) else 0))
	if geometry.has("physical_wingspan"):p.wingspan=float(geometry.physical_wingspan)
	p.reference_variant=str(geometry.get("reference_variant",slot.get("variant","")))
	p.reference_dimensions=slot.get("dimensions",{}).duplicate(true)
	if (p.reference_id=="dhc6_guardian_400" and int(geometry.get("exterior_reference_revision",0))==164) or ("amphibian" in p.reference_id and int(geometry.get("exterior_reference_revision",0))==165):p.reference_dimensions=geometry.selected_reference_dimensions.duplicate(true)
	p.reference_builder_path=path
	# Registry revisions may conservatively invalidate saved contact/camera state
	# without rewriting a source-locked visual module merely to change metadata.
	p.reference_geometry_revision=maxi(int(geometry.get("reference_geometry_revision",1)),int(slot.get("geometry_revision",1)))
	p.geometry_version=p.reference_geometry_revision
	p.geometry_status="review_pending"
	p.name=str(slot.label)
	p.description="按公开机型尺寸与外形重新建模；驾驶舱细节和飞行系数仍是待验证的游戏实现。"
	if p.reference_id in ["mv22b","cv22b"]:p["class"]="TILTROTOR"
	elif p.reference_id.begins_with("dhc6_"):p["class"]="AMPHIBIOUS FLOATPLANE" if "amphibian" in p.reference_id else "UTILITY TURBOPROP"
	elif p.reference_id.begins_with("atr"):p["class"]="TURBOPROP FREIGHTER" if p.reference_id=="atr72_600f" else "REGIONAL TURBOPROP"
	elif p.reference_id in ["c130j","hc130j","c130j_30","a400m"]:p["class"]="MILITARY TRANSPORT"
	var perf:Dictionary=performance().get(str(p.reference_id),{})
	if perf.is_empty() and not bool(slot.get("independent_profile",false)):return {"candidate_error":"performance_metadata_missing","reference_id":p.reference_id}
	if not perf.is_empty():
		p.merge(perf,true)
		p.fuel_capacity_kg=float(perf.usable_fuel_capacity_kg)
		p.mass=float(perf.operating_empty_mass_kg)+float(perf.usable_fuel_capacity_kg)
	p.mass_semantics="operating_empty_plus_full_usable_fuel_no_payload"
	p.aerodynamic_calibration_status="game_authored_not_type_certified"
	p.wing_area_basis="rotorcraft_no_fixed_wing_lift" if str(p.get("family",""))=="helicopter" else "builder_declared_area_not_type_calibrated" if geometry.has("wing_area") else "reverse_derived_from_legacy_stall_target"
	p.stall_target_basis="not_applicable_rotorcraft" if str(p.get("family",""))=="helicopter" else "legacy_game_target_not_reference_validated"
	if p.reference_id=="kc46a":
		p.fuel_reservoir_mode="shared"
		p.transfer_capacity_kg=p.fuel_capacity_kg
		p.transfer_reserve_kg=16000.0
		p.transfer_reserve_status="game_mission_reserve_not_certified_operating_minimum"
		p.minimum_runway_m=3200.0
	if p.reference_id=="bell407gxi":
		p.shaft_power_w=float(perf.transmission_takeoff_kw_each)*1000.0
		p.shaft_continuous_power_w=float(perf.transmission_continuous_kw_each)*1000.0
		p.shaft_takeoff_duration_s=float(perf.transmission_takeoff_duration_s)
		if int(p.reference_physics_revision)==170 and p.has("skid_rig170"):
			# Geometry uses the January2025 high-skid/AA-step fit. Existing numeric
			# February2026 basic empty/crew/fuel masses deliberately remain unchanged.
			p.empty_mass_status="published_2026_basic_weight_2025_high_skid_AA_equipment_basis_incomplete"
			p.mass_qualification170="January2025 high-skid and AA long-step visual configuration; current February2026 basic-aircraft game mass retained. Equipment basis is incomplete, not a measured selected-aircraft empty weight."
			p.skid_equipment_mass_note170="January2025 lists the low-gear replacement as a net -32.1 lb / -14.5 kg change; this is not the high-skid assembly mass or a verified AA-step mass, and is not applied as a mass retune."
			var mass_notes170: Array = p.get("notes",[]).duplicate()
			for note170: int in range(mass_notes170.size()-1,-1,-1):
				if "High-skid-specific mass increment" in str(mass_notes170[note170]): mass_notes170.remove_at(note170)
			mass_notes170.append(p.mass_qualification170)
			mass_notes170.append(p.skid_equipment_mass_note170)
			p.notes=mass_notes170
	if p.reference_id=="e175_original":p.minimum_runway_m=2400.0
	var urls:Array=p.get("reference_source_urls",[]).duplicate()
	var dims:Dictionary=p.reference_dimensions
	if dims.has("source") and not urls.has(dims.source):urls.append(dims.source)
	for key:String in perf:
		if key.ends_with("_source") and perf[key] is String and not urls.has(perf[key]):urls.append(perf[key])
	p.reference_source_urls=urls
	if not geometry.has("cargo_access") and slot.has("cargo_access"):p.cargo_access=slot.cargo_access.duplicate(true)
	if not geometry.has("personnel_access") and slot.has("personnel_access"):p.personnel_access=slot.personnel_access.duplicate(true)
	var access:Dictionary=p.get("cargo_access",{})
	var schema:Dictionary=p.get("control_schema",{}).duplicate(true)
	schema.retractable_gear=not bool(p.get("fixed_gear",false))
	schema.has_cabin=bool(schema.get("has_cabin",true)) and str(p.get("family",""))!="fighter"
	p.control_schema=schema
	# All currently authored fixed-wing review meshes expose three deployed levels.
	var flap_angles:Variant=p.get("flap_angle_degrees",[])
	p.flap_preset_count=(clampi(flap_angles.size(),1,4) if flap_angles is Array and not flap_angles.is_empty() else 4) if bool(schema.get("has_flaps",true)) else 1
	if access.has("supports_airdrop") and not access.supports_airdrop:
		p.capabilities=Array(p.get("capabilities",[])).duplicate()
		p.capabilities.erase("airdrop")
	if p.reference_id=="atr42_600":
		# ATR manufacturer Performance guide p130 example:22.41%MAC,
		# station11.937m, datum2.362m forward of nose. Fixed game loading,
		# not a calculated fuel/passenger CG or a certified loading guarantee.
		p=Frames.rebase_longitudinal(p,11.937-2.362-float(p.length)*.5)
		p.reference_physics_revision=1000
		p.cg_percent_mac=22.41
		p.cg_basis="Published ATR42 example selected as fixed nominal gameplay loading; x/y symmetry/height and inertia estimated"
		p.cg_source="https://crewserver1.piac.com.pk/Documents/Manual/ATR42/Performance.pdf"
		p.cg_reference_source="https://crewserver1.piac.com.pk/Documents/Manual/ATR42/PK1.WBM.45.L.SI.full.Rev14.0.pdf"
	elif p.reference_id=="atr72_600f":
		# Distinct ATR72 manufacturer datum:2.303m MAC and13.604m LEMAC.
		# 25%MAC is the WBM reference-index loading selected for gameplay;
		# shared212A/600F applicability and actual dispatch balance are unverified.
		p=Frames.rebase_longitudinal(p,13.604+.25*2.303-2.362-float(p.length)*.5)
		p.reference_physics_revision=1000
		p.cg_percent_mac=25.0
		p.cg_basis="ATR72 WBM reference-index25%MAC selected as fixed game nominal;600F applicability, loading balance, COM height and inertia remain estimates"
		p.cg_source="https://pdfcoffee.com/atr-72-500-weight-and-balance-manual-pdf-free.html"
		p.cg_reference_source="https://www.scribd.com/document/650414721/Atr72-212a-600-Version-Aircraft-Flight-Manual-Afm"
	if (p.reference_id == "dhc6_400_wheels" and int(geometry.get("exterior_reference_revision",0))==163) or ((p.reference_id == "dhc6_guardian_400" and int(geometry.get("exterior_reference_revision",0))==164) or (p.reference_id in ["dhc6_400_amphibian","dhc6_400_amphibian_extended_fuel"] and int(geometry.get("exterior_reference_revision",0))==165)):
		# Existing DHC slot is not an independent_profile, so rebase explicitly.
		# All authored visual/cabin/door coordinates remain in their original datum.
		if not geometry.get("nominal_cg") is Vector3 or not Vector3(geometry.nominal_cg).is_equal_approx(Vector3(0, 0, -1.92)):
			return contract_failure(base, "dhc6_nominal_frame160_mismatch")
		p = Frames.rebase_longitudinal(p, float(geometry.nominal_cg.z))
		p.reference_physics_revision = int(geometry.reference_physics_revision)
		p.cg_percent_mac = 30.0
		p.cg_basis = str(geometry.physics_cg_basis)
	if bool(slot.get("independent_profile",false)) and geometry.get("nominal_cg") is Vector3:
		p=Frames.rebase(p,geometry.nominal_cg)
		p.reference_physics_revision=int(p.reference_physics_revision)+1000
	var aero:Dictionary=aerodynamics()
	var record:Dictionary=aero.get("records",{}).get(str(p.reference_id),{})
	var area:Dictionary=record.get("area",{})
	p.aerodynamic_source_record=record.duplicate(true)
	if area.get("value_m2") is float or area.get("value_m2") is int:
		p.source_reference_area_m2=float(area.value_m2)
		p.source_reference_area_status=str(area.get("status","qualified"))
	if str(p.reference_id) in aero.get("active_source_area_references",[]) and p.has("source_reference_area_m2"):
		p.wing_area=p.source_reference_area_m2
		p.wing_area_basis="source_qualified_reference_area_game_coefficients"
		p.stall_target_basis="calculated_from_mass_density_source_area_and_game_CLmax_not_certified_stall_data"
		p.aerodynamic_calibration_status="source_area_integrated_force_coefficients_unvalidated"
		if p.reference_id in ["atr42_600","atr72_600f"]:p.mean_chord=2.285 if p.reference_id=="atr42_600" else 2.303
		if not bool(p.get("vtol",false)):
			p.game_rotation_speed_ratio=1.28 if str(p.reference_id).begins_with("dhc6_") else 1.24
			p.game_approach_speed_ratio=1.45
			p.game_speed_schedule_basis="Control-driven test ratios only; not published type speeds or operating procedures"
		if not geometry.has("wing_area") or absf(float(geometry.wing_area)-float(p.wing_area))>.00001:
			p.reference_physics_revision=int(p.get("reference_physics_revision",0))+1
	p.reference_physics_revision=maxi(int(p.get("reference_physics_revision",0)),int(slot.get("physics_revision",0)))
	return p
static func contract_failure(base:Dictionary,error:String)->Dictionary:
	var rejected:Dictionary=base.duplicate(true)
	rejected["portable_contract_error"]=error
	rejected["candidate_error"]=error
	return rejected

static func apply_active(base:Dictionary)->Dictionary:
	if base.has("portable_contract_error"):return base
	var slot:Dictionary=for_slot(str(base.id))
	if slot.is_empty():return contract_failure(base,"reference_missing") if Portable152.is_candidate_mode() else base
	var error:String=activation_error(slot)
	var final_accepted:bool=error.is_empty()
	if not final_accepted and Portable152.is_candidate_mode():return contract_failure(base,error)
	if not final_accepted and not development_error(slot).is_empty():return base
	var p:Dictionary=candidate_profile(base)
	if p.has("candidate_error"):return contract_failure(base,str(p.candidate_error)) if Portable152.is_candidate_mode() else base
	p.geometry_status="reference_modeled" if final_accepted else "review_pending"
	p.development_integration=not final_accepted
	p.integration_pending=false
	p.exterior_review_status=str(slot.get("exterior_review_status","pending"))
	p.cockpit_review_status=str(slot.get("cockpit_review_status","partial"))
	p.flight_integration_status=str(slot.get("flight_integration_status","pending"))
	return p
