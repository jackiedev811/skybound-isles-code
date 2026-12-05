extends "res://instrument_display.gd"
## Original simulation avionics; layout-informed, no copied vendor software/UI.
func _draw_engine()->void:
	var o:=1024.0;var piston:=bool(telemetry.get("piston_engine",false));var spool:=float(telemetry.get("engine_spool",0));var fuel:=float(telemetry.get("fuel",1))
	txt("PISTON / FIXED PITCH" if piston else "TURBOPROP / EPECS",Vector2(o+25,35),23,MUTED)
	gauge(Vector2(o+139,169),88,spool,"ENGINE RPM" if piston else "PROP RPM",GREEN);gauge(Vector2(o+375,169),88,fuel,"FUEL",CYAN)
	txt("RPM %04d"%int(float(telemetry.get("prop_rpm_actual",float(telemetry.get("prop_rpm_fraction",spool))*(2700.0 if piston else 1700.0)))),Vector2(o+28,302),30,WHITE)
	txt("FUEL %03d%%"%int(fuel*100),Vector2(o+28,350),28,CYAN)
	txt("FIXED GEAR" if piston else "GEAR %03d%%"%int(float(telemetry.get("gear_extension",1))*100),Vector2(o+28,397),26,WHITE)
	txt("SIMULATED SYSTEMS",Vector2(o+256,485),20,MUTED,true)
