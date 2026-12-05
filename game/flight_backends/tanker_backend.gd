extends "res://flight_backends/jet_backend.gd"
## Fuel is moved between two real backend reservoirs, never credited from a marker.
var transfer_fuel_kg := 0.0
var transferred_total_kg := 0.0
var transfer_state := "stowed"
var boom_extension := 0.0
var receiver: Object
var contact_dwell := 0.0
var receiver_distance_m := INF
var formation_stable := false
var _transfer_requested := false
var _last_transfer_kg := 0.0
var externally_synchronized_transfer := false
func configure(data:Dictionary,spawn:Vector3,start_heading:float=0.0)->void:
	super.configure(data,spawn,start_heading)
	transfer_fuel_kg=_shared_available() if _shared_reservoir() else float(profile.get("transfer_capacity_kg",0.0))
	transferred_total_kg=0.0
	transfer_state="stowed"
	boom_extension=0.0
	receiver=null
	contact_dwell=0.0
	receiver_distance_m=INF
	formation_stable=false
	_transfer_requested=false
	_last_transfer_kg=0.0
	externally_synchronized_transfer=false
func refresh_fuel_availability()->void:
	if _shared_reservoir():transfer_fuel_kg=_shared_available()
func _shared_reservoir()->bool:return str(profile.get("fuel_reservoir_mode","separate"))=="shared"
func _shared_available()->float:
	return maxf(0.0,fuel*float(profile.get("fuel_capacity_kg",0.0))-float(profile.get("transfer_reserve_kg",0.0)))
func current_mass()->float:
	return super.current_mass()+(0.0 if _shared_reservoir() else transfer_fuel_kg)
func set_refuel_receiver(other:Object)->void:
	receiver=null
	contact_dwell=0.0
	formation_stable=false
	receiver_distance_m=INF
	transfer_state="rendezvous" if _transfer_requested else "stowed"
	if other==self or (is_instance_valid(other) and other.has_method("backend_identity") and other.backend_identity()==self): return
	receiver=other
func refuel_contact_point()->Vector3:
	var boom:Dictionary=profile.get("refuel_boom",{})
	var pivot:Vector3=boom.get("pivot",Vector3(0,-float(profile.fuselage_radius)*0.8,float(profile.length)*0.30))
	var deployed_tip:=pivot+Basis(Vector3.RIGHT,float(boom.get("deployed_angle_rad",0.315)))*Vector3(0,0,float(boom.get("length_m",float(profile.length)*0.325)))
	return position+Basis(orientation)*deployed_tip
func step(dt:float,controls:Vector3,world:Object)->void:
	if dt<=0.0 or not is_finite(dt): return
	_advance_boom(minf(dt,2.0))
	super.step(dt,controls,world)
	refresh_fuel_availability()
	if not externally_synchronized_transfer: _update_transfer(minf(dt,2.0))
func advance_transfer(dt:float)->void:
	if dt>0.0 and is_finite(dt): _update_transfer(minf(dt,2.0))
func _sync_transfer_availability()->void:
	if crashed: _transfer_requested=false
	if float(component_effects.get("tanker_boom",1.0))<0.35:
		_transfer_requested=false
		transfer_state="damaged"
func _advance_boom(dt:float)->void:
	_sync_transfer_availability()
	boom_extension=move_toward(boom_extension,1.0 if _transfer_requested else 0.0,dt*0.22)
func _update_transfer(dt:float)->void:
	_last_transfer_kg=0.0
	_sync_transfer_availability()
	if _shared_reservoir():transfer_fuel_kg=_shared_available()
	if not _transfer_requested:
		if transfer_state!="damaged": transfer_state="stowed" if boom_extension<0.01 else "retracting"
		contact_dwell=0.0
		formation_stable=false
		return
	if grounded or not is_instance_valid(receiver) or bool(receiver.get("crashed")) or bool(receiver.get("grounded")):
		transfer_state="rendezvous"
		contact_dwell=0.0
		formation_stable=false
		receiver_distance_m=INF
		return
	var rp:Dictionary=receiver.get("profile")
	var equipment:Dictionary=rp.get("refuel_receiver",{})
	if str(equipment.get("connector",""))!="boom" or not equipment.get("position") is Vector3:
		transfer_state="incompatible"
		formation_stable=false
		contact_dwell=0.0
		receiver_distance_m=INF
		return
	var receiver_pose:=Basis(receiver.get("orientation"))
	var receptacle:Vector3=receiver.get("position")+receiver_pose*Vector3(equipment.position)
	receiver_distance_m=refuel_contact_point().distance_to(receptacle)
	var relative_speed:float=(velocity-Vector3(receiver.get("velocity"))).length()
	var aligned:float=(-Basis(orientation).z).dot(-receiver_pose.z)
	formation_stable=receiver_distance_m<30.0 and relative_speed<3.0 and aligned>0.97 and absf(bank)<0.18 and absf(pitch)<0.18 and speed>70.0 and speed<160.0
	var contact:=formation_stable and receiver_distance_m<float(equipment.get("capture_radius_m",0.65)) and relative_speed<1.3 and boom_extension>0.97
	if not contact:
		contact_dwell=0.0
		transfer_state="stabilizing" if formation_stable else "rendezvous"
		return
	contact_dwell+=dt
	if contact_dwell<3.0:
		transfer_state="contact_pending"
		return
	var capacity:=float(rp.get("fuel_capacity_kg",0.0))
	var receiver_fuel:=clampf(float(receiver.get("fuel")),0.0,1.0)
	if capacity<=0.0:
		transfer_state="incompatible"
		return
	var flow:=minf(float(profile.transfer_rate_kg_s),float(equipment.get("max_flow_kg_s",0.0)))
	var amount:=minf(flow*dt,minf(transfer_fuel_kg,(1.0-receiver_fuel)*capacity))
	if amount<=0.00001:
		transfer_state="complete" if receiver_fuel>0.99999 else "empty"
		return
	if _shared_reservoir():
		fuel=maxf(0.0,fuel-amount/float(profile.fuel_capacity_kg))
		transfer_fuel_kg=_shared_available()
	else:transfer_fuel_kg-=amount
	receiver.set("fuel",receiver_fuel+amount/capacity)
	transferred_total_kg+=amount
	_last_transfer_kg=amount
	transfer_state="transferring"
func set_role_command(command:String,value:Variant=true)->bool:
	if command in ["transfer_boom","refuel_connect"]:
		if bool(value) and (grounded or float(component_effects.get("tanker_boom",1.0))<0.35): return false
		_transfer_requested=bool(value)
		return true
	if command=="refuel_disconnect":
		_transfer_requested=false
		return true
	return super.set_role_command(command,value)
func telemetry()->Dictionary:
	var data:=super.telemetry()
	data.merge({"fuel_reservoir_mode":str(profile.get("fuel_reservoir_mode","separate")),"transfer_state":transfer_state,"transfer_fuel_kg":_shared_available() if _shared_reservoir() else transfer_fuel_kg,"transferred_total_kg":transferred_total_kg,"last_transfer_kg":_last_transfer_kg,"boom_extension":boom_extension,"refuel_formation_stable":formation_stable,"refuel_connected":transfer_state in ["transferring","complete","empty"],"receiver_distance_m":receiver_distance_m,"refuel_contact_dwell_s":contact_dwell},true)
	return data
func serialize_state()->Dictionary:
	var data:=super.serialize_state()
	data["tanker"]={"transfer_fuel_kg":transfer_fuel_kg,"transferred_total_kg":transferred_total_kg,"boom_extension":boom_extension,"requested":_transfer_requested}
	return data
func restore_state(data:Dictionary)->bool:
	var state:Variant=data.get("tanker",{})
	if not state is Dictionary: return false
	for key in ["transfer_fuel_kg","transferred_total_kg","boom_extension"]:
		if not _finite_number(state.get(key)): return false
	if not state.get("requested",false) is bool or not super.restore_state(data): return false
	transfer_fuel_kg=_shared_available() if _shared_reservoir() else clampf(float(state.transfer_fuel_kg),0.0,float(profile.transfer_capacity_kg))
	transferred_total_kg=maxf(0.0,float(state.transferred_total_kg))
	boom_extension=clampf(float(state.boom_extension),0.0,1.0)
	_transfer_requested=bool(state.requested)
	# A restored physical receiver must be re-associated; no phantom connection or transfer.
	receiver=null
	formation_stable=false
	receiver_distance_m=INF
	transfer_state="rendezvous" if _transfer_requested else "stowed"
	contact_dwell=0.0
	return true
