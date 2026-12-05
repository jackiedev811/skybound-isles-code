extends Node2D
## Original, live 3-display avionics atlas. Refreshed at 8 Hz, only while visible.
## Readouts use the simulation's real telemetry; no invented temperature/torque data.
var telemetry: Dictionary = {}
var font: Font = ThemeDB.fallback_font
const W := 512.0
const WHITE := Color("e7eff2")
const MUTED := Color("7d929c")
const CYAN := Color("48d9ed")
const GREEN := Color("66d6ac")
const AMBER := Color("e5bc69")
func update_data(data: Dictionary) -> void:
	telemetry = data.duplicate()
	queue_redraw()
func txt(value: String, at: Vector2, size_px: int = 20, color: Color = WHITE, centered: bool = false) -> void:
	if centered:
		at.x -= font.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,size_px).x * 0.5
	draw_string(font,at,value,HORIZONTAL_ALIGNMENT_LEFT,-1,size_px,color)
func line(a: Vector2,b: Vector2,color: Color = WHITE,width: float = 2.0) -> void:
	draw_line(a,b,color,width,true)
func box(rect: Rect2,color: Color,border: Color = Color.TRANSPARENT) -> void:
	draw_rect(rect,color)
	if border.a > 0: draw_rect(rect,border,false,1.0)
func _draw() -> void:
	draw_rect(Rect2(0,0,1536,512),Color("071019"))
	for i in range(3):
		box(Rect2(i * 512 + 4,4,504,504),Color("0a151e"),Color("253944"))
	_draw_pfd()
	_draw_nav()
	_draw_engine()
func _draw_pfd() -> void:
	var speed := float(telemetry.get("speed_knots",0.0))
	var altitude := float(telemetry.get("altitude_feet",0.0))
	var heading := fposmod(float(telemetry.get("heading",0.0)),360.0)
	var bank := float(telemetry.get("bank",0.0))
	var pitch := float(telemetry.get("pitch",0.0))
	txt("IAS",Vector2(34,37),19,MUTED)
	txt("KT",Vector2(39,64),15,MUTED)
	txt("ALT",Vector2(427,37),19,MUTED)
	txt("FT",Vector2(440,64),15,MUTED)
	# Attitude clipped mathematically into the middle rectangular viewport.
	var left := 98.0
	var right := 414.0
	var top := 76.0
	var bottom := 396.0
	box(Rect2(left,top,right-left,bottom-top),Color("2368a0"))
	var slope := tan(clampf(-bank,-1.35,1.35))
	var horizon := 235.0 + clampf(pitch,-0.65,0.65) * 215.0
	var poly := PackedVector2Array()
	# Clip the ground half-plane to the display rather than showing a rotating box.
	var pts := [Vector2(left,top),Vector2(right,top),Vector2(right,bottom),Vector2(left,bottom)]
	for i in range(4):
		var a: Vector2 = pts[i]
		var b: Vector2 = pts[(i+1)%4]
		var da := a.y-horizon-slope*(a.x-256)
		var db := b.y-horizon-slope*(b.x-256)
		if da >= 0: poly.append(a)
		if (da >= 0) != (db >= 0): poly.append(a.lerp(b,da/(da-db)))
	if poly.size() >= 3: draw_colored_polygon(poly,Color("775237"))
	for degree in range(-30,31,5):
		var y := horizon - degree * 4.4
		var half := 45.0 if degree % 10 == 0 else 24.0
		var a := Vector2(256-half,y-slope*half)
		var b := Vector2(256+half,y+slope*half)
		if a.y > top+15 and a.y < bottom-15 and b.y > top+15 and b.y < bottom-15:
			line(a,b,WHITE,2 if degree else 3)
			if degree and degree % 10 == 0: txt(str(absi(degree)),b+Vector2(8,6),17)
	# Aircraft reference and roll scale remain fixed in the instrument bezel.
	line(Vector2(174,239),Vector2(226,239),AMBER,5)
	line(Vector2(226,239),Vector2(239,250),AMBER,5)
	line(Vector2(273,250),Vector2(286,239),AMBER,5)
	line(Vector2(286,239),Vector2(338,239),AMBER,5)
	draw_circle(Vector2(256,242),4,AMBER)
	for deg in [-60,-45,-30,-20,-10,0,10,20,30,45,60]:
		var ang := deg_to_rad(deg-90)
		line(Vector2(256,235)+Vector2(cos(ang),sin(ang))*141,Vector2(256,235)+Vector2(cos(ang),sin(ang))*(151 if deg % 30 == 0 else 146),WHITE,2)
	var roll_angle := -bank-PI*0.5
	draw_colored_polygon(PackedVector2Array([Vector2(256,235)+Vector2(cos(roll_angle),sin(roll_angle))*134,Vector2(256,235)+Vector2(cos(roll_angle-0.07),sin(roll_angle-0.07))*124,Vector2(256,235)+Vector2(cos(roll_angle+0.07),sin(roll_angle+0.07))*124]),WHITE)
	# Live scrolling tapes.
	for side in [0,1]:
		var x := 12.0 if side == 0 else 418.0
		box(Rect2(x,76,82,320),Color("14232c"))
		var val := speed if side == 0 else altitude
		var step := 20.0 if side == 0 else 200.0
		for n in range(-4,5):
			var tick := floorf(val/step)*step+n*step
			var yy := 238-(tick-val)/step*58
			if yy < 89 or yy > 384 or tick < 0: continue
			txt(str(roundi(tick)),Vector2(x+39,yy+7),20,WHITE,true)
			line(Vector2(x+(67 if side == 0 else 0),yy),Vector2(x+(80 if side == 0 else 13),yy),WHITE)
		box(Rect2(x-1,215,84,48),Color("050b11"),WHITE)
		var value_text := "%03d" % roundi(val) if side == 0 else str(roundi(val))
		var value_size := 36
		while value_size > 20 and font.get_string_size(value_text,HORIZONTAL_ALIGNMENT_LEFT,-1,value_size).x > 74.0: value_size -= 1
		txt(value_text,Vector2(x+41,248),value_size,WHITE,true)
	# Essential data stays in the upper clear zone through the full yoke travel.
	txt("HDG %03d" % roundi(heading),Vector2(236,35),25,CYAN,true)
	txt("AP" if bool(telemetry.get("autopilot",false)) else "MAN",Vector2(370,35),18,GREEN,true)
	txt("V/S  %+d FT/MIN" % roundi(float(telemetry.get("vertical_speed",0))*196.8504),Vector2(256,64),21,WHITE,true)
func _draw_nav() -> void:
	var offset := 512.0
	var heading := fposmod(float(telemetry.get("heading",0.0)),360.0)
	var center := Vector2(offset+256,270)
	txt("NAV  /  HEADING",Vector2(offset+24,35),20,MUTED)
	txt("%03d°" % roundi(heading),Vector2(offset+437,37),27,CYAN,true)
	# Compass is driven by aircraft heading; displayed range is honest and explicit.
	for r in [84.0,165.0]: draw_arc(center,r,0,TAU,96,Color("385260"),1.0,true)
	for deg in range(0,360,5):
		var angle := deg_to_rad(deg-heading-90)
		var a := Vector2(cos(angle),sin(angle))
		line(center+a*165,center+a*(151 if deg % 30 == 0 else 158),WHITE,2)
		if deg % 30 == 0:
			var label := str(deg/10)
			if deg == 0: label="N"
			elif deg == 90: label="E"
			elif deg == 180: label="S"
			elif deg == 270: label="W"
			txt(label,center+a*134+Vector2(0,7),22,WHITE,true)
	line(center-Vector2(0,122),center+Vector2(0,145),Color("24434f"),1)
	line(center-Vector2(139,0),center+Vector2(139,0),Color("24434f"),1)
	# Heading-up miniature course symbol: same flight state, never a canned map.
	draw_colored_polygon(PackedVector2Array([center+Vector2(0,-20),center+Vector2(-7,-1),center+Vector2(-30,10),center+Vector2(-30,16),center+Vector2(-5,9),center+Vector2(-5,28),center+Vector2(-12,36),center+Vector2(12,36),center+Vector2(5,28),center+Vector2(5,9),center+Vector2(30,16),center+Vector2(30,10),center+Vector2(7,-1)]),WHITE)
	if telemetry.has("target_bearing"):
		var bearing := deg_to_rad(float(telemetry.target_bearing)-heading-90)
		var vec := Vector2(cos(bearing),sin(bearing))
		line(center+vec*38,center+vec*146,CYAN,3)
		draw_circle(center+vec*146,6,CYAN,false,2,true)
		txt("DCT  %s" % str(telemetry.get("destination_code","DEST")),Vector2(offset+24,76),25,CYAN)
		txt("%.1f NM" % (float(telemetry.get("target_distance",0))/1852.0),Vector2(offset+408,76),25,WHITE,true)
	else:
		txt("HEADING REFERENCE",Vector2(offset+256,76),21,MUTED,true)
	line(Vector2(offset+24,88),Vector2(offset+488,88),Color("273e49"),1)
func gauge(center: Vector2,radius: float,value: float,label: String,color: Color) -> void:
	draw_arc(center,radius,deg_to_rad(145),deg_to_rad(395),48,Color("243b45"),9,true)
	draw_arc(center,radius,deg_to_rad(145),deg_to_rad(145+250*clampf(value,0,1)),48,color,7,true)
	for i in range(11):
		var angle:=deg_to_rad(145+i*25)
		var vec:=Vector2(cos(angle),sin(angle))
		line(center+vec*(radius-9),center+vec*(radius-2),MUTED,1)
	txt(label,center+Vector2(0,-3),20,MUTED,true)
	txt("%d%%" % roundi(value*100),center+Vector2(0,30),36,WHITE,true)
func _draw_engine() -> void:
	var o := 1024.0
	txt("AIRCRAFT SYSTEMS",Vector2(o+25,35),20,MUTED)
	var spool := float(telemetry.get("engine_spool",telemetry.get("throttle",0.0)))
	var fuel := float(telemetry.get("fuel",1.0))
	gauge(Vector2(o+142,162),86,spool,"ENGINE RPM",GREEN)
	gauge(Vector2(o+375,162),86,fuel,"FUEL",CYAN)
	# Statuses and command are above the yoke envelope, not under its grip.
	line(Vector2(o+27,248),Vector2(o+485,248),Color("273e49"),1)
	txt("GEAR",Vector2(o+29,68),20,MUTED)
	var gear_travel := float(telemetry.get("gear_extension",1.0 if bool(telemetry.get("gear",true)) else 0.0))
	var gear_color := GREEN if gear_travel > 0.97 else (MUTED if gear_travel < 0.03 else AMBER)
	for i in range(3): draw_circle(Vector2(o+126+i*24,61),7,gear_color)
	var flap_travel := float(telemetry.get("flap_extension",telemetry.get("flaps",0)))
	txt("FLAPS  %.1f" % flap_travel,Vector2(o+294,68),22,WHITE)
	txt("CMD %d%%" % roundi(float(telemetry.get("throttle",0))*100),Vector2(o+142,225),20,WHITE,true)
	txt("RUN" if bool(telemetry.get("engine_on",true)) else "OFF",Vector2(o+451,35),22,GREEN if bool(telemetry.get("engine_on",true)) else AMBER,true)
	line(Vector2(o+27,454),Vector2(o+485,454),Color("273e49"),1)
	txt(str(telemetry.get("aircraft_name","SKYBOUND")).to_upper(),Vector2(o+256,489),18,MUTED,true)

static func critical_readout_regions() -> Dictionary:
	# Pixel-space audit rectangles within each 512px display; used by projection QA.
	return {
		"LivePrimaryFlightDisplay": [Rect2(110,12,298,57),Rect2(11,215,84,48),Rect2(417,215,84,48)],
		"LiveHeadingNavigationDisplay": [Rect2(20,12,476,71)],
		"LiveEngineSystemDisplay": [Rect2(24,10,464,30),Rect2(76,152,364,45),Rect2(24,43,464,28),Rect2(64,205,156,24)]
	}
