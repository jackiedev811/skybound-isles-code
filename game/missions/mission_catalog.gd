extends RefCounted
## Original authored missions. Features are explicitly capability-gated.
static func c(key: String, op: String, value: Variant) -> Dictionary:
	return {"key":key,"op":op,"value":value}
static func stage(text: String, conditions: Array, hold_s := 1.0, effects: Array = []) -> Dictionary:
	return {"text":text,"conditions":conditions,"hold_s":hold_s,"effects":effects}
static func stopped(airport: int) -> Array:
	return [c("airport_index","eq",airport),c("grounded","eq",true),c("ground_speed_mps","le",0.5)]
static func airborne() -> Array:
	return [c("grounded","eq",false),c("altitude_agl_m","ge",30.0)]
static func build(airports: Array, region: int, mission_sites: Array = []) -> Array:
	if airports.size() < 3: return []
	var origin := str(airports[0].get("name", "起飞机场"))
	var target := str(airports[1].get("name", "目的机场"))
	var alternate := str(airports[2].get("name", "备降机场"))
	var terrain_titles := ["群岛急件", "雪谷补给", "沙漠驿站", "都市货运", "林湖运补"]
	var title := str(terrain_titles[clampi(region,0,4)])
	var prefix := "region_%d_" % region
	var missions: Array = []
	missions.append({"id":prefix+"supply","title":title,"description":"在基地装货，安全飞抵目的地，用地勤车完成最后一段交付。","requires":["cargo_delivery"],"reward":300,"time_limit_s":2400.0,"stages":[
		stage("在 %s 装载至少 300 kg 补给" % origin, stopped(0)+[c("cargo_loaded_kg","ge",300.0)]),
		stage("关闭货舱门，起飞并爬升至 30 m AGL",airborne()+[c("cargo_door_open","eq",false)],3.0),
		stage("飞往 %s，着陆并停稳" % target,stopped(1),3.0),
		stage("使用地勤运输完成至少 300 kg 交付",[c("delta:cargo_delivered_kg","ge",300.0),c("airport_index","eq",1)],1.0)]})
	missions.append({"id":prefix+"circuit","title":"本场精确起落","description":"完整起飞、爬升、返场和滑停。起飞后才接受落地。","requires":["fixed_wing"],"reward":120,"time_limit_s":1200.0,"stages":[
		stage("在 %s 停稳，准备起飞" % origin,stopped(0),2.0),
		stage("起飞并保持 80 m AGL 以上",[c("grounded","eq",false),c("altitude_agl_m","ge",80.0)],5.0),
		stage("返回起飞机场，轻柔着陆后停稳",stopped(0)+[c("damage_fraction","le",0.1)],5.0)]})
	missions.append({"id":prefix+"route","title":"平稳航班","description":"抵达只是基本要求，过大坡度和载荷会降低乘坐舒适度评分。","requires":["passenger_operations"],"comfort":true,"reward":400,"time_limit_s":2400.0,"stages":[
		stage("在 %s 完成登机" % origin,stopped(0)+[c("passengers_onboard","ge",1)]),
		stage("平稳起飞并爬升",airborne(),5.0),
		stage("抵达 %s 并停稳" % target,stopped(1),5.0),
		stage("完成下客",[c("airport_index","eq",1),c("passengers_onboard","eq",0),c("grounded","eq",true)],2.0)]})
	missions.append({"id":prefix+"diversion","title":"航路突变：备降","description":"起飞后目的机场天气恶化，收到明确通知后改飞备降场。","requires":["fixed_wing","weather_effects"],"reward":350,"time_limit_s":2400.0,"stages":[
		stage("从 %s 起飞" % origin,airborne(),5.0),
		stage("目的地天气恶化，改飞 %s" % alternate,stopped(2),5.0,[{"type":"weather_changed","preset":"crosswind","notice":"目的地低能见度，航管要求改飞备降场"},{"type":"destination_changed","airport_index":2}])]})
	missions.append({"id":prefix+"airdrop","title":"隔绝补给点","description":"装载补给并飞至空投区，物资实际落入区域才算交付。","requires":["cargo_delivery","targeted_airdrop"],"reward":450,"time_limit_s":2400.0,"stages":[
		stage("装载至少 300 kg 空投物资",stopped(0)+[c("cargo_loaded_kg","ge",300.0)]),
		stage("起飞前往补给区",airborne(),3.0),
		stage("空投物资：至少 200 kg 实际落入指定区域",[c("event:target_airdrop_kg","ge",200.0)]),
		stage("返回基地，安全停稳",stopped(0),3.0)]})
	missions.append({"id":prefix+"rescue","title":"搜寻与吊运救援","description":"到达搜索区、定位人员、稳定悬停吊运，随后送回基地。","requires":["helicopter","hoist","search_detection"],"reward":600,"time_limit_s":1800.0,"stages":[
		stage("起飞进入搜索区",airborne(),3.0),
		stage("搜索并确认被困者位置",[c("survivor_located","eq",true)]),
		stage("稳定悬停，完成吊运",[c("survivors_onboard","ge",1)]),
		stage("返回基地停稳，交接获救人员",stopped(0)+[c("survivors_onboard","ge",1)],5.0)]})
	missions.append({"id":prefix+"tanker","title":"空中加油训练","start_mode":"airborne_rendezvous","initial_speed_mps":120.0,"minimum_agl_m":600.0,"initial_autopilot":true,"description":"空中起始训练：初始开启高度与航向保持，可随时手动接管。会合输油后断开并返场。","requires":["tanker","air_refueling"],"reward":650,"time_limit_s":2400.0,"stages":[
		stage("保持稳定飞行，进入会合航线",airborne(),5.0),
		stage("展开加油设备，与受油机保持稳定编队",[c("refuel_formation_stable","eq",true)],8.0),
		stage("连接设备并实际输送 500 kg 燃油",[c("delta:transferred_total_kg","ge",500.0)]),
		stage("断开连接并保持安全间距",[c("refuel_connected","eq",false),c("receiver_distance_m","ge",150.0)],5.0),
		stage("返场停稳",stopped(0),3.0)]})
	missions.append({"id":prefix+"identify","title":"未知目标识别","description":"安全接近、维持目视识别距离并完成返场，无武器任务。","requires":["fighter","target_identification"],"reward":450,"time_limit_s":1800.0,"stages":[
		stage("起飞前往指示空域",airborne(),3.0),
		stage("保持安全距离完成目视识别",[c("target_identified","eq",true)]),
		stage("返回基地停稳",stopped(0),3.0)]})
	for mission: Dictionary in missions:
		if str(mission.id).ends_with("_tanker"):
			if region == 3:
				mission["initial_position_m"] = [-5500.0,900.0,5500.0]
				mission["initial_heading_deg"] = 30.0
				mission["initial_fuel_fraction"] = 0.65
				mission["description"] = "都市地区空中起始训练：预设65%燃油，东北航向进入会合航线，初始开启高度与航向保持，可随时手动接管。输油后断开并返场；仅此地区完成航路验证。"
			else:
				mission["region_lock"] = "该地区加油航路尚未验收，请选择都市地区训练"
	for mission: Dictionary in missions:
		if str(mission.id).ends_with("_rescue") or str(mission.id).ends_with("_tanker") or str(mission.id).ends_with("_identify") or str(mission.id).ends_with("_airdrop"):
			mission.stages[-1].effects.append({"type":"destination_changed", "airport_index":0})
	var site_ids := [
		{"airdrop":"plb_supply_drop", "rescue":"plb_coastal_search"},
		{"airdrop":"ast_weather_station", "rescue":"ast_rescue_ledge"},
		{"airdrop":"saf_supply_camp", "rescue":"saf_oasis_strip"},
		{"airdrop":"met_port_apron", "rescue":"met_hospital_roof"},
		{"airdrop":"evg_remote_supply", "rescue":"evg_ranger_pad"}]
	var bindings: Dictionary = site_ids[clampi(region,0,4)]
	for mission: Dictionary in missions:
		for role: String in ["airdrop", "rescue"]:
			if not str(mission.id).ends_with("_"+role): continue
			var selected: Dictionary = {}
			for site: Dictionary in mission_sites:
				if str(site.get("id", "")) == str(bindings[role]): selected = site
			if selected.is_empty():
				mission["site_lock"] = "已加载的" + str(bindings[role]) + "任务站点"
				continue
			var bound_indices: Array = [2] if role == "airdrop" else [1,2]
			for index: int in bound_indices:
				mission.stages[index]["site_id"] = str(selected.id)
				var position: Variant = selected.get("position", Vector3.ZERO)
				mission.stages[index]["site_position"] = [position.x,position.y,position.z] if position is Vector3 else position
				mission.stages[index]["effects"].append({"type":"mission_site_changed","site_id":str(selected.id)})
	return missions
