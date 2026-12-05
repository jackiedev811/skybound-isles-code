extends RefCounted
class_name TerrainSpecs
## Stable terrain/facility data shared by world, mission and save integration.
## Legacy indices 0, 1 and 2 are never reordered. Positions are world metres.
const IDS: Array[String] = ["pelican_archipelago","aster_alpine_valley","saffron_desert_basin","meridian_metropolis","evergreen_lakes"]
const LABELS: Array[String] = ["01  鹈鹕群岛 / PELICAN","02  雪峰山谷 / ASTER","03  藏红沙漠 / SAFFRON","04  都市港湾 / MERIDIAN","05  森林湖区 / EVERGREEN"]
static func index_for_id(id: String) -> int:
	var index: int = IDS.find(id)
	return index if index>=0 else 0
static func labels() -> Array[String]: return LABELS.duplicate()
static func regions() -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for i in range(IDS.size()): result.append(region(i))
	return result
static func region(index_or_id: Variant = 0) -> Dictionary:
	var i: int = index_for_id(str(index_or_id)) if index_or_id is String else clampi(int(index_or_id),0,4)
	var data: Dictionary = _definitions()[i]
	data["index"] = i; data["id"] = IDS[i]; data["menu_label"] = LABELS[i]
	return data
static func _airport(id: String, name: String, code: String, pos: Vector3, heading: float, length: float, width: float, surface: String = "asphalt") -> Dictionary:
	var roles: Array[String] = ["helicopter"]
	for entry in [["propeller",420.0],["transport",1200.0],["fighter",1400.0],["airliner",2000.0],["tanker",2400.0]]:
		if length>=float(entry[1]):roles.append(str(entry[0]))
	return {"id":id,"name":name,"code":code,"position":pos,"heading":heading,"length":length,"width":width,"surface":surface,"friction":1.0 if surface=="asphalt" else 0.65,"elevation_m":pos.y,"supported_roles":roles,"recommended_max_mass_kg":11000.0 if length<900 else 30000.0 if length<1400 else 55000.0 if length<2100 else 90000.0,"suitability_basis":"fictional nominal minima; loaded/hot/high departures require extra margin"}
static func _site(id: String, kind: String, name: String, pos: Vector3, size: Vector2, surface: String, roles: Array, elevation_mode: String = "terrain", heading: float = 0.0) -> Dictionary:
	return {"id":id,"kind":kind,"name":name,"position":pos,"size":size,"radius_m":maxf(size.x,size.y)*0.5,"surface":surface,"friction":0.4 if surface=="snow" else 0.65 if surface=="gravel" else 0.9,"supported_roles":roles,"elevation_mode":elevation_mode,"heading":heading,"elevation_m":pos.y,"requires_floatplane":kind=="water_berth","landing_surface":kind in ["offshore_platform","mountain_pad","hospital_roof","ranger_pad","remote_strip"],"max_groundspeed_mps":2.0 if "pad" in kind or kind in ["hospital_roof","offshore_platform"] else 10.0,"clearance_radius_m":maxf(size.x,size.y)*0.5+28.0}
static func _definitions() -> Array[Dictionary]:
	return [
		{"name":"Pelican Archipelago","biome":"coast","temperature_c":25.0,"base_wind":Vector3(3.0,0,1.5),"terrain_surface":"grass","terrain_friction":0.60,"description":"Separated coastal islands, offshore platforms and short exposed runways.",
		"airports":[_airport("plb","PELICAN BAY","PLB",Vector3(-1700,28,1750),0,1120,52),_airport("crp","CORAL POINT","CRP",Vector3(2050,48,-1500),-0.42,900,46),_airport("nhv","NORTH HAVEN","NHV",Vector3(-2200,42,-2700),0.34,1040,48)],
		"mission_sites":[_site("plb_platform_alpha","offshore_platform","Pelican Alpha Platform",Vector3(-4050,24,2350),Vector2(38,38),"deck",["helicopter"],"absolute"),_site("plb_platform_beta","offshore_platform","Coral Research Platform",Vector3(4050,20,2000),Vector2(32,32),"deck",["helicopter"],"absolute"),_site("plb_coastal_search","search_area","West Headland Search",Vector3(-4930,0,1120),Vector2(90,90),"grass",["helicopter"]),_site("plb_supply_drop","supply_zone","Coastal Supply Clearing",Vector3(-2750,0,1600),Vector2(90,65),"grass",["transport","propeller"])]},
		{"name":"Aster Alpine Valley","biome":"snow","temperature_c":-9.0,"base_wind":Vector3(5.0,0,-2.0),"terrain_surface":"snow","terrain_friction":0.4,"description":"A high-walled alpine valley, snow line, remote rescue decks and weather station.",
		"airports":[_airport("ast","ASTER VALLEY","AST",Vector3(-700,235,1900),0,1250,54),_airport("glg","GLACIER GATE","GLG",Vector3(2300,390,-1800),-0.35,970,46),_airport("cdr","CEDAR RIDGE","CDR",Vector3(-2600,310,-1950),0.24,1050,48)],
		"mission_sites":[_site("ast_summit_pad","mountain_pad","High Pass Rescue Deck",Vector3(1900,0,750),Vector2(30,30),"snow",["helicopter"]),_site("ast_rescue_ledge","mountain_pad","West Ridge Refuge",Vector3(-3400,0,550),Vector2(24,24),"snow",["helicopter"]),_site("ast_weather_station","inspection","Summit Weather Station",Vector3(3850,0,2450),Vector2(65,65),"snow",["helicopter","propeller"])]},
		{"name":"Saffron Desert Basin","biome":"desert","temperature_c":39.0,"base_wind":Vector3(6.0,0,3.0),"terrain_surface":"sand","terrain_friction":0.38,"description":"Mesas, dunes, a dry gorge and remote gravel supply strip; high heat reduces density.",
		"airports":[_airport("saf","SAFFRON FIELD","SAF",Vector3(-1400,85,1900),0,1240,54),_airport("rdm","RED MESA","RDM",Vector3(2350,155,-1400),-0.48,1100,50),_airport("mir","MIRAGE STATION","MIR",Vector3(-2450,110,-2700),0.28,950,46)],
		"mission_sites":[_site("saf_oasis_strip","remote_strip","Oasis Gravel Strip",Vector3(3500,0,2650),Vector2(28,520),"gravel",["propeller"],"terrain",0.24),_site("saf_canyon_entry","route_gate","Dry Gorge Entry",Vector3(4130,170,900),Vector2(180,180),"sand",["fighter","propeller"],"above_terrain"),_site("saf_canyon_exit","route_gate","Dry Gorge Exit",Vector3(3840,170,-1100),Vector2(180,180),"sand",["fighter","propeller"],"above_terrain"),_site("saf_supply_camp","supply_zone","Eastern Survey Camp",Vector3(3500,0,2310),Vector2(70,70),"sand",["transport","propeller"])]},
		{"name":"Meridian Metropolitan Coast","biome":"urban","temperature_c":20.0,"base_wind":Vector3(2.0,0,4.0),"terrain_surface":"grass","terrain_friction":0.60,"description":"Long international runway, river bridges, port cranes, city towers and hospital roof.",
		"airports":[_airport("met","MERIDIAN INTERNATIONAL","MET",Vector3(-1850,16,900),0,3200,62),_airport("rvr","RIVERSIDE REGIONAL","RVR",Vector3(2450,24,-2500),-0.55,1700,52),_airport("dck","WEST DOCK FIELD","DCK",Vector3(-3350,10,-2650),0.20,1050,44)],
		"mission_sites":[_site("met_hospital_roof","hospital_roof","Meridian Hospital Roof",Vector3(1100,94,500),Vector2(34,34),"deck",["helicopter"],"absolute"),_site("met_port_apron","supply_zone","Commercial Port Apron",Vector3(700,0,2400),Vector2(130,95),"concrete",["transport","helicopter"]),_site("met_river_bridge","inspection","Central River Crossing",Vector3(100,62,-550),Vector2(150,150),"concrete",["helicopter"],"absolute")]},
		{"name":"Evergreen Forest and Lakes","biome":"forest","temperature_c":12.0,"base_wind":Vector3(-2.0,0,2.0),"terrain_surface":"grass","terrain_friction":0.60,"description":"Connected lake basins, wooded ridges, a dam and remote gravel runway with water landing opportunities.",
		"airports":[_airport("evg","EVERGREEN FIELD","EVG",Vector3(-2200,72,1500),0,1350,48),_airport("lkh","LAKEHAVEN","LKH",Vector3(2450,32,-1600),-0.40,930,40),_airport("pnr","PINE REACH","PNR",Vector3(-1900,110,-2850),0.24,760,32,"gravel")],
		"mission_sites":[_site("evg_ranger_pad","ranger_pad","Forest Ranger Station",Vector3(2850,0,2300),Vector2(28,28),"gravel",["helicopter"]),_site("evg_lake_berth","water_berth","Lake Service Berth",Vector3(350,0,850),Vector2(180,280),"water",["propeller"],"absolute"),_site("evg_fire_lookout","inspection","North Ridge Lookout",Vector3(3650,0,-3200),Vector2(70,70),"grass",["helicopter"]),_site("evg_remote_supply","supply_zone","Pine Reach Supply Clearing",Vector3(-1450,0,-2800),Vector2(80,70),"grass",["transport","propeller"])]}
	]
