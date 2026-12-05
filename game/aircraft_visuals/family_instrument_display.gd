extends "res://instrument_display.gd"
## Reuses original attitude/navigation drawing, with measured family-specific systems.
func _draw_engine()->void:
	var o:=1024.0
	var family:=str(telemetry.get("family",""))
	var name:=str(telemetry.get("aircraft_name","SKYBOUND"))
	txt(name.to_upper(),Vector2(o+25,35),20,MUTED)
	var fuel:=float(telemetry.get("fuel",1.0))
	var spool:=float(telemetry.get("engine_spool",0.0))
	if family=="helicopter":
		gauge(Vector2(o+139,169),88,float(telemetry.get("rotor_rpm",0.0)),"ROTOR RPM",GREEN)
		gauge(Vector2(o+375,169),88,float(telemetry.get("collective",0.0)),"COLLECTIVE",CYAN)
		txt("NR %03d RPM"%int(float(telemetry.get("rotor_rpm_actual",0.0))),Vector2(o+28,300),28,WHITE)
		txt("SHAFT %03d KW"%int(float(telemetry.get("shaft_power_w",0.0))/1000.0),Vector2(o+28,344),25,WHITE)
		txt("FUEL %03d%%"%int(fuel*100),Vector2(o+28,390),25,CYAN)
		if bool(telemetry.get("low_rotor_rpm",false)):txt("LOW ROTOR RPM",Vector2(o+256,446),30,AMBER,true)
		else:txt("GOVERNOR / CYCLIC / PEDALS",Vector2(o+256,446),18,MUTED,true)
	else:
		gauge(Vector2(o+139,169),88,spool,"PROP RPM" if family=="transport" else "ENGINE N1",GREEN)
		gauge(Vector2(o+375,169),88,fuel,"FUEL",CYAN)
		txt("GEAR "+("DOWN" if float(telemetry.get("gear_extension",1.0))>0.97 else "UP" if float(telemetry.get("gear_extension",1.0))<0.03 else "TRAVEL"),Vector2(o+27,298),25,WHITE)
		txt("FLAPS %.1f"%float(telemetry.get("flap_extension",0.0)),Vector2(o+281,298),25,WHITE)
		match family:
			"fighter":
				txt("MACH %.2f"%float(telemetry.get("mach",0.0)),Vector2(o+28,353),29,CYAN)
				txt("AFTERBURNER %02d%%"%int(float(telemetry.get("afterburner",0.0))*100),Vector2(o+28,400),24,AMBER)
			"tanker":
				txt("TRANSFER %05d KG"%int(float(telemetry.get("transfer_fuel_kg",0.0))),Vector2(o+28,352),26,CYAN)
				txt(str(telemetry.get("transfer_state","STOWED")).to_upper(),Vector2(o+28,398),25,WHITE)
			"airliner":
				txt("PAX %02d / %d"%[int(telemetry.get("passenger_count",0)),int(telemetry.get("passenger_capacity",80))],Vector2(o+28,353),28,CYAN)
				txt("COMFORT %03d"%int(float(telemetry.get("comfort",100))),Vector2(o+28,400),26,WHITE)
			"transport":
				txt("RAMP %03d%%"%int(float(telemetry.get("ramp_fraction",0.0))*100),Vector2(o+28,353),28,CYAN)
				txt("MASS %05d KG"%int(float(telemetry.get("mass_kg",0.0))),Vector2(o+28,400),26,WHITE)
	line(Vector2(o+25,464),Vector2(o+485,464),Color("273e49"),1)
	txt("LIVE SIMULATION DATA",Vector2(o+256,492),17,MUTED,true)
