extends "res://instrument_display.gd"
## Original circular standby presentation driven only by existing game telemetry.
## Appearance-informed by the selected 172S instrument; no vendor software,
## independent sensor, navigation, electrical-failure or certification claim.
const CENTER := Vector2(256,256)
const RADIUS := 242.0

func _point(local:Vector2,bank:float)->Vector2:
	return CENTER+local.rotated(-bank)

func _draw()->void:
	draw_circle(CENTER,256.0,Color("05090c"))
	draw_circle(CENTER,RADIUS,Color("237ba9"))
	var bank:float=float(telemetry.get("bank",0.0))
	var pitch:float=float(telemetry.get("pitch",0.0))
	var horizon:float=clampf(pitch*330.0,-RADIUS,RADIUS)
	# Clip the lower horizon half-plane to the circular source aperture.
	if horizon<=-RADIUS:
		draw_circle(CENTER,RADIUS,Color("78553b"))
	elif horizon<RADIUS:
		var start:float=asin(horizon/RADIUS)
		var ground:=PackedVector2Array()
		for i in range(97):
			var angle:float=lerpf(start,PI-start,float(i)/96.0)
			ground.append(_point(Vector2(cos(angle),sin(angle))*RADIUS,bank))
		draw_colored_polygon(ground,Color("78553b"))
		var half:float=sqrt(maxf(0.0,RADIUS*RADIUS-horizon*horizon))
		line(_point(Vector2(-half,horizon),bank),_point(Vector2(half,horizon),bank),WHITE,3.0)
	for degree in range(-30,31,5):
		if degree==0:continue
		var y:float=horizon-float(degree)*5.76
		var half:float=49.0 if degree%10==0 else 26.0
		if half*half+y*y<(RADIUS-22.0)*(RADIUS-22.0):
			line(_point(Vector2(-half,y),bank),_point(Vector2(half,y),bank),WHITE,2.0)
	for degree in [-60,-45,-30,-20,-10,0,10,20,30,45,60]:
		var direction:=Vector2.from_angle(deg_to_rad(float(degree)-90.0))
		line(CENTER+direction*201.0,CENTER+direction*(219.0 if degree%30==0 else 212.0),WHITE,3.0)
	line(Vector2(143,256),Vector2(215,256),AMBER,6.0)
	line(Vector2(215,256),Vector2(232,272),AMBER,6.0)
	line(Vector2(280,272),Vector2(297,256),AMBER,6.0)
	line(Vector2(297,256),Vector2(369,256),AMBER,6.0)
	draw_circle(CENTER,5.0,AMBER)
	box(Rect2(30,219,96,64),Color("071019"),WHITE)
	box(Rect2(386,219,96,64),Color("071019"),WHITE)
	txt("%03d"%roundi(float(telemetry.get("speed_knots",0.0))),Vector2(78,257),29,WHITE,true)
	txt(str(roundi(float(telemetry.get("altitude_feet",0.0)))),Vector2(434,257),22,WHITE,true)
	txt("KT",Vector2(78,279),16,CYAN,true)
	txt("FT",Vector2(434,279),16,CYAN,true)
	box(Rect2(177,413,158,42),Color("071019"))
	txt("%03d"%roundi(fposmod(float(telemetry.get("heading",0.0)),360.0)),Vector2(256,443),28,WHITE,true)
