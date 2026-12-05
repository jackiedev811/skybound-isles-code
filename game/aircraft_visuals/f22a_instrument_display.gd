extends Node2D
## Original game flight instruments, no combat/operational avionics simulation.
var data:Dictionary={}
var font:Font=preload("res://fonts/SkyboundUI.otf")
func update_data(value:Dictionary)->void:data=value;queue_redraw()
func _draw()->void:
	for i in 4:
		var origin:=Vector2((i%2)*512,(i/2)*512);draw_rect(Rect2(origin,Vector2(512,512)),Color("0b161b"))
		var title:String=["AIR DATA","ATTITUDE","ENGINES","NAVIGATION"][i]
		draw_string(font,origin+Vector2(30,47),title,HORIZONTAL_ALIGNMENT_LEFT,-1,26,Color("86dbc3"))
		match i:
			0:
				draw_string(font,origin+Vector2(35,150),"%03d KT"%int(data.get("speed_knots",0)),HORIZONTAL_ALIGNMENT_LEFT,-1,56,Color.WHITE)
				draw_string(font,origin+Vector2(35,255),"%05d FT"%int(data.get("altitude_feet",0)),HORIZONTAL_ALIGNMENT_LEFT,-1,48,Color.WHITE)
				draw_string(font,origin+Vector2(35,363),"MACH %.2f"%float(data.get("mach",0)),HORIZONTAL_ALIGNMENT_LEFT,-1,35,Color("86dbc3"))
			1:
				draw_rect(Rect2(origin+Vector2(45,92),Vector2(422,155)),Color("345368"));draw_rect(Rect2(origin+Vector2(45,247),Vector2(422,155)),Color("544c36"));draw_line(origin+Vector2(45,247),origin+Vector2(467,247),Color.WHITE,3)
				for y in [-80,-40,40,80]:draw_line(origin+Vector2(213,247+y),origin+Vector2(299,247+y),Color.WHITE,2)
				draw_line(origin+Vector2(173,247),origin+Vector2(231,247),Color("e7d56d"),5);draw_line(origin+Vector2(281,247),origin+Vector2(339,247),Color("e7d56d"),5)
				draw_string(font,origin+Vector2(175,459),"%03d°"%int(data.get("heading",0)),HORIZONTAL_ALIGNMENT_LEFT,-1,40,Color.WHITE)
			2:
				var spools:Variant=data.get("jet_n1",[float(data.get("throttle",0)),float(data.get("throttle",0))])
				for engine in 2:
					var pos:=origin+Vector2(140+engine*233,202);draw_arc(pos,81,PI*.72,PI*2.28,48,Color("59817d"),7);var value:float=spools[engine] if spools.size()>engine else 0;draw_arc(pos,81,PI*.72,PI*.72+value*PI*1.56,48,Color("91e6c7"),7);draw_string(font,pos+Vector2(-45,15),"%02d"%int(value*100),HORIZONTAL_ALIGNMENT_LEFT,-1,45,Color.WHITE)
				draw_string(font,origin+Vector2(35,380),"FUEL %02d%%"%int(float(data.get("fuel",1))*100),HORIZONTAL_ALIGNMENT_LEFT,-1,43,Color.WHITE)
			3:
				var center:=origin+Vector2(256,263);draw_arc(center,149,0,TAU,64,Color("86dbc3"),3)
				for a in 12:
					var v:=Vector2(sin(a*TAU/12.),-cos(a*TAU/12.));draw_line(center+v*132,center+v*149,Color.WHITE,3)
				draw_line(center+Vector2(0,70),center+Vector2(0,-95),Color("e7d56d"),4);draw_string(font,origin+Vector2(182,471),"%03d°"%int(data.get("heading",0)),HORIZONTAL_ALIGNMENT_LEFT,-1,39,Color.WHITE)
