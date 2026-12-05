class_name FlightHUD
extends Control
signal action(command: String)
var active := false
var metrics: Dictionary = {}
var airports: Array = []
var stick := Vector2.ZERO
var throttle := 0.0
var sensitivity := 0.8
var movement_mode := "pilot"
var pilot_look_enabled := false
var blocked_rect := Rect2()
var systems_open := false
var scroll_container:ScrollContainer
var _scroll_pointer:=-1
var _scroll_start:=Vector2.ZERO
var _scroll_last:=Vector2.ZERO
var _scroll_dragging:=false
var look_delta := Vector2.ZERO
var _look_pointer := -1
var _stick_pointer := -1
var _throttle_pointer := -1
var _rudder_pointer := -1
var _rudder := 0.0
var _font: Font
var _buttons: Dictionary = {}
var _button_pointers: Dictionary = {}
var _cyan := Color("59d7ed")
var _green := Color("68e1aa")
var _white := Color("eef3f4")
var _muted := Color("afbec3")
var _panel: StyleBoxFlat
var _handle: StyleBoxFlat

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_font = load("res://fonts/SkyboundUI.otf")
	_panel = _panel_style(0.68)
	_handle = _panel_style(1.0)
	_handle.bg_color = Color("dce2e4")
	_handle.border_color = Color("f7f9fa")
	_handle.set_corner_radius_all(5)
	resized.connect(_layout)
	add_action("look_center", "归中", Vector2.ZERO, Vector2(57,60))
	add_action("camera", "视角", Vector2.ZERO, Vector2(57,60))
	add_action("pause", "暂停", Vector2.ZERO, Vector2(57,60))
	add_action("operations", "系统", Vector2.ZERO, Vector2(57,60))
	add_action("gear", "起落架", Vector2.ZERO, Vector2(71,88))
	add_action("flaps", "襟翼 1", Vector2.ZERO, Vector2(71,88))
	add_action("context", "松开刹车", Vector2.ZERO, Vector2(148,40))
	_layout()

func add_action(cmd: String, title: String, offset: Vector2, dimensions: Vector2, _right: bool=false, _bottom: bool=false) -> void:
	var button := Button.new()
	button.text = title
	button.position = offset
	button.size = dimensions
	button.focus_mode = Control.FOCUS_NONE
	button.mouse_filter = Control.MOUSE_FILTER_IGNORE
	button.add_theme_font_size_override("font_size", 14)
	button.add_theme_color_override("font_color",_white)
	button.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
	button.add_theme_stylebox_override("hover", StyleBoxEmpty.new())
	var press := _panel_style(0.95)
	press.border_color = _cyan
	button.add_theme_stylebox_override("pressed",StyleBoxEmpty.new())
	button.add_theme_stylebox_override("disabled",StyleBoxEmpty.new())
	button.add_theme_color_override("font_disabled_color",_muted)
	button.pressed.connect(func(): action.emit(cmd))
	add_child(button)
	_buttons[cmd] = button

func _layout() -> void:
	release_pointers()
	if not _buttons.has("camera"): return
	_buttons.look_center.position = Vector2(size.x-215,14)
	_buttons.camera.position = Vector2(size.x-144,14)
	_buttons.pause.position = Vector2(size.x-73,14)
	_buttons.operations.position = Vector2(size.x-73,size.y-76)
	_buttons.flaps.position = Vector2(24,throttle_top()-134)
	_buttons.gear.position = Vector2(101,throttle_top()-134)
	_buttons.context.position = Vector2(24,throttle_top()-182)

func release_pointers() -> void:
	_look_pointer = -1
	look_delta = Vector2.ZERO
	_button_pointers.clear()
	stick = Vector2.ZERO
	_stick_pointer = -1
	_throttle_pointer = -1
	_rudder_pointer = -1
	_rudder = 0.0
	_scroll_pointer=-1
	_scroll_dragging=false

func reset_controls() -> void:
	release_pointers()
	throttle = 0.0

func register_action_button(command: String, button: Button) -> void:
	button.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_buttons[command] = button

func clear_action_buttons(prefix: String) -> void:
	for key in _buttons.keys():
		if str(key).begins_with(prefix): _buttons.erase(key)
	_button_pointers.clear()

func consume_look() -> Vector2:
	var value := look_delta
	look_delta = Vector2.ZERO
	return value

func get_rudder() -> float:
	return _rudder

func stick_center() -> Vector2:
	return Vector2(size.x-83, size.y-224)

func stick_radius() -> float:
	return 64.0

func throttle_top() -> float:
	return size.y-362.0

func throttle_length() -> float:
	return 240.0

func throttle_rect() -> Rect2:
	return Rect2(24,throttle_top()-40,148,326)

func rudder_rect() -> Rect2:
	return Rect2(size.x-220,size.y-138,192,51)

func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch and (not event.pressed or event.canceled):
		if event.index==_scroll_pointer:
			if _scroll_dragging: _button_pointers.erase(event.index)
			_scroll_pointer=-1
			_scroll_dragging=false
		var was_button := _button_pointers.has(event.index)
		if was_button:
			var command: String = _button_pointers[event.index]
			_button_pointers.erase(event.index)
			if active and visible and not event.canceled and _buttons.has(command):
				var button: Button = _buttons[command]
				if _button_contains(button,event.position):
					action.emit(command)
		if event.index == _stick_pointer:
			_stick_pointer = -1
			stick = Vector2.ZERO
		if event.index == _throttle_pointer: _throttle_pointer = -1
		if event.index == _rudder_pointer:
			_rudder_pointer = -1
			_rudder = 0.0
		if event.index == _look_pointer: _look_pointer = -1
		if was_button: get_viewport().set_input_as_handled()
		return
	if not active or not visible: return
	if event is InputEventScreenTouch:
		var p: Vector2 = event.position
		if systems_open and is_instance_valid(scroll_container) and scroll_container.get_global_rect().has_point(p) and _scroll_pointer<0:
			_scroll_pointer=event.index
			_scroll_start=p
			_scroll_last=p
			_scroll_dragging=false
		for command in _buttons:
			if systems_open and not str(command).begins_with("op_") and command not in ["operations","pause"]: continue
			var button: Button = _buttons[command]
			if _button_contains(button,p):
				_button_pointers[event.index] = command
				get_viewport().set_input_as_handled()
				return
		if systems_open or blocked_rect.has_point(p):
			get_viewport().set_input_as_handled()
			return
		if _rudder_pointer<0 and rudder_rect().grow(7).has_point(p):
			_rudder_pointer=event.index
			_update_rudder(p)
		elif _stick_pointer<0 and p.distance_to(stick_center())<=maxf(78.0,stick_radius()+10):
			_stick_pointer=event.index
			_update_stick(p)
		elif movement_mode in ["pilot","vehicle"] and _throttle_pointer<0 and throttle_rect().has_point(p):
			_throttle_pointer=event.index
			_update_throttle(p)
		elif (movement_mode!="pilot" or pilot_look_enabled) and _look_pointer<0 and p.y>110 and p.x>190 and p.x<size.x-235:
			_look_pointer=event.index
		else: return
		get_viewport().set_input_as_handled()
	elif event is InputEventScreenDrag:
		if event.index==_scroll_pointer and is_instance_valid(scroll_container):
			if event.position.distance_to(_scroll_start)>10.0: _scroll_dragging=true
			if _scroll_dragging:
				_button_pointers.erase(event.index)
				scroll_container.scroll_vertical=int(scroll_container.scroll_vertical- (event.position.y-_scroll_last.y))
			_scroll_last=event.position
			get_viewport().set_input_as_handled()
			return
		if event.index==_stick_pointer: _update_stick(event.position)
		elif event.index==_throttle_pointer: _update_throttle(event.position)
		elif event.index==_rudder_pointer: _update_rudder(event.position)
		elif event.index==_look_pointer: look_delta+=event.relative
		else: return
		get_viewport().set_input_as_handled()

func _button_contains(button:Button,point:Vector2)->bool:
	if not is_instance_valid(button) or button.disabled or not button.is_visible_in_tree() or not button.get_global_rect().has_point(point): return false
	var ancestor:Node=button.get_parent()
	while ancestor!=null:
		if ancestor is Control and ancestor.clip_contents and not ancestor.get_global_rect().has_point(point): return false
		ancestor=ancestor.get_parent()
	return true

func _notification(what: int) -> void:
	if what==NOTIFICATION_APPLICATION_FOCUS_OUT: release_pointers()

func _update_stick(p: Vector2) -> void:
	var raw := ((p-stick_center())/74.0).limit_length(1.35)
	# Progressive centre: precise small corrections, full authority at the edge.
	var magnitude := clampf((raw.length()-0.025)/0.975,0.0,1.0)
	stick=raw.normalized()*pow(magnitude,1.55)*clampf(sensitivity/0.8,0.5,1.75)
	stick=stick.limit_length(1.0)

func _update_throttle(p: Vector2) -> void:
	throttle=clampf(1.0-(p.y-throttle_top())/throttle_length(),0.0,1.0)

func _update_rudder(p: Vector2) -> void:
	_rudder=clampf((p.x-rudder_rect().get_center().x)/72.0,-1.0,1.0)

func _process(_delta: float) -> void:
	if visible:
		_update_buttons()
		queue_redraw()

func _update_buttons() -> void:
	if not _buttons.has("gear"): return
	_buttons.flaps.visible=movement_mode=="pilot" and not systems_open and bool(metrics.get("has_flaps",true))
	_buttons.gear.visible=movement_mode=="pilot" and not systems_open and bool(metrics.get("retractable_gear",true))
	_buttons.operations.visible=not systems_open
	_buttons.look_center.visible=movement_mode=="pilot" and pilot_look_enabled and not systems_open and bool(metrics.get("look_displaced",false))
	_buttons.flaps.text=""
	_buttons.gear.text=""
	_buttons.camera.text=""
	_buttons.pause.text=""
	_buttons.operations.text=""
	var context: String=metrics.get("context_action","")
	_buttons.context.visible=not context.is_empty() and not systems_open
	_buttons.context.text=context
	_buttons.context.disabled=not bool(metrics.get("context_enabled",true))

func txt(text: String, p: Vector2, font_size: int=18, color: Color=Color("eef3f4")) -> void:
	draw_string(_font,p,text,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size,color)

func centered(text: String, center: Vector2, font_size: int=18, color: Color=Color("eef3f4")) -> void:
	txt(text,center-Vector2(_font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size).x*0.5,0),font_size,color)

func _panel_style(alpha: float) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color=Color(0.035,0.055,0.065,alpha)
	sb.set_corner_radius_all(11)
	sb.border_color=Color(0.62,0.72,0.76,0.55)
	sb.set_border_width_all(1)
	return sb

func _draw() -> void:
	if metrics.is_empty() or _font==null: return
	var w:=size.x
	# Three essential readings only. The centre windshield stays completely clear.
	if movement_mode=="pilot":
		var top:=Rect2(w*0.5-210,0,420,51)
		draw_style_box(_panel,top)
		centered("%d kt" % roundi(metrics.get("speed",0)),Vector2(w*0.5-141,34),25)
		centered("%s ft" % _thousands(roundi(metrics.get("alt",0))),Vector2(w*0.5,34),25)
		centered("HDG %03d" % int(metrics.get("heading",0)),Vector2(w*0.5+145,34),22)
		for x in [w*0.5-76,w*0.5+80]: draw_line(Vector2(x,15),Vector2(x,35),Color(0.8,0.88,0.9,0.5),1)
	else:
		draw_style_box(_panel,Rect2(w*0.5-310,0,620,51))
		var mode_title:String={"cabin":"机舱行走","walk":"地面行走","vehicle":"地勤卡车"}.get(movement_mode,"地面")
		centered(mode_title,Vector2(w*0.5-242,33),18)
		var distance:float=metrics.get("local_distance",0.0)
		var range_text:="%.1f m" % distance if distance<20 else "%.0f m" % distance
		centered("%s · %s" % [str(metrics.get("local_target","")),range_text],Vector2(w*0.5-2,33),18,_cyan)
		centered("%.1f km/h" % float(metrics.get("speed",0)),Vector2(w*0.5+238,33),21)
		for x in [w*0.5-175,w*0.5+169]: draw_line(Vector2(x,15),Vector2(x,35),Color(0.8,0.88,0.9,0.5),1)
	var mission_info:Dictionary=metrics.get("mission_status",{})
	var mission_active:bool=str(mission_info.get("phase","idle"))!="idle"
	if mission_active:
		var stage:int=mini(int(mission_info.get("stage",0))+1,int(mission_info.get("stage_count",0)))
		txt("%s · %d/%d" % [str(mission_info.get("title","任务")),stage,int(mission_info.get("stage_count",0))],Vector2(24,33),14,_cyan)
		if not systems_open:
			var objective:String=str(mission_info.get("objective",""))
			while _font.get_string_size(objective,HORIZONTAL_ALIGNMENT_LEFT,-1,14).x>650 and objective.length()>3:objective=objective.left(objective.length()-2)
			centered(objective,Vector2(w*.5,77),14,_white)
	if systems_open:
		centered("系统操作 · 飞行已暂停",Vector2(w*0.5,79),16,_cyan)
	else:
		_draw_controls()
	_draw_icons()
	var notice: String=metrics.get("notice","")
	if not notice.is_empty():
		var width:float=minf(w-420,_font.get_string_size(notice,HORIZONTAL_ALIGNMENT_LEFT,-1,16).x+34)
		draw_style_box(_panel,Rect2(w*.5-width*.5,93,width,34))
		centered(notice,Vector2(w*.5,116),16,Color("ffe1a0"))
	elif not mission_active and movement_mode=="pilot" and (metrics.get("assist",false) or metrics.get("autopilot",false)):
		txt("航向／高度保持" if metrics.get("autopilot",false) else "协调辅助",Vector2(24,35),14,_muted)

func _thousands(value: int) -> String:
	var digits:=str(abs(value))
	var result:=""
	for i in range(digits.length()):
		if i>0 and (digits.length()-i)%3==0: result+="," 
		result+=digits[i]
	return ("−" if value<0 else "")+result

func _draw_controls() -> void:
	if movement_mode in ["pilot","vehicle"]:
		var top:=throttle_top()
		draw_style_box(_panel,throttle_rect())
		centered(str(metrics.get("power_label","油门")) if movement_mode=="pilot" else "动力",Vector2(98,top-14),19)
		draw_style_box(_panel,Rect2(59,top-4,58,throttle_length()+8))
		draw_line(Vector2(85,top),Vector2(85,top+throttle_length()),Color(0.03,0.11,0.14,0.9),15,true)
		draw_line(Vector2(85,top+(1-throttle)*throttle_length()),Vector2(85,top+throttle_length()),_cyan,15,true)
		if str(metrics.get("family",""))=="fighter":
			draw_line(Vector2(69,top+throttle_length()*0.12),Vector2(102,top+throttle_length()*0.12),Color("efb264"),3)
			centered("加力" if float(metrics.get("afterburner",0))>0.01 else "88%",Vector2(142,top+12),12,Color("efb264"))
		if str(metrics.get("family",""))=="helicopter":centered("旋翼 %.0f" % float(metrics.get("rotor_rpm",0)),Vector2(92,top+298),12,_cyan)
		for i in range(5):
			var y:float=top+i*throttle_length()/4.0
			draw_line(Vector2(103,y),Vector2(113,y),_muted,1)
			txt(str(100-i*25),Vector2(124,y+5),13,_muted)
		var handle_y:float=top+(1-throttle)*throttle_length()
		draw_style_box(_handle,Rect2(58,handle_y-12,56,25))
		draw_line(Vector2(64,handle_y+2),Vector2(108,handle_y+2),Color("acb5b9"),2,true)
		centered("%d%%" % roundi(throttle*100),Vector2(88,top+274),14,_muted)
	var sc:=stick_center()
	var radius:=stick_radius()
	draw_circle(sc,radius,Color(0.015,0.04,0.05,0.38))
	draw_arc(sc,radius,0,TAU,80,Color(0.36,0.79,0.85,0.63),3,true)
	draw_arc(sc,radius*.63,0,TAU,64,Color(0.44,0.7,0.74,0.35),1,true)
	draw_line(sc+Vector2(-radius*.81,0),sc+Vector2(radius*.81,0),Color(0.5,0.75,0.78,0.35),1)
	draw_line(sc+Vector2(0,-radius*.81),sc+Vector2(0,radius*.81),Color(0.5,0.75,0.78,0.35),1)
	for angle in [0.0,PI*0.5,PI,PI*1.5]:
		var tip:=Vector2(0,-radius*.88).rotated(angle)
		var poly:=PackedVector2Array([sc+tip,sc+Vector2(-6,-radius*.75).rotated(angle),sc+Vector2(6,-radius*.75).rotated(angle)])
		draw_colored_polygon(poly,Color(0.86,0.9,0.91,0.85))
	var knob:=sc+stick*(radius-24)
	draw_circle(knob+Vector2(0,3),23,Color(0,0,0,0.25))
	draw_circle(knob,22,Color("cfd9dc"))
	draw_arc(knob,21,PI,TAU,32,Color("f0f5f7"),1.5,true)
	var r:=rudder_rect()
	draw_style_box(_panel,r)
	centered(("脚蹬" if str(metrics.get("family",""))=="helicopter" else "方向舵") if movement_mode=="pilot" else "转向",Vector2(r.get_center().x,r.position.y+16),12)
	var center:=Vector2(r.get_center().x,r.position.y+33)
	draw_line(center+Vector2(-67,0),center+Vector2(67,0),Color("83a2ab"),1,true)
	for i in range(-3,4): draw_line(center+Vector2(i*22,-5),center+Vector2(i*22,6),Color("7997a1"),1)
	draw_line(center+Vector2(_rudder*67,-8),center+Vector2(_rudder*67,8),_cyan,6,true)
	txt("L",center+Vector2(-84,5),13,_muted)
	txt("R",center+Vector2(78,5),13,_muted)

func _draw_icons() -> void:
	# Icons are original vector shapes; they stay crisp at tablet resolution.
	if not _buttons.has("camera"): return
	for key in ["look_center","camera","pause","operations","flaps","gear","context"]:
		var button:Button=_buttons[key]
		if button.visible: draw_style_box(_panel,button.get_rect())
	centered("视角" if movement_mode=="pilot" else "驾驶位",_buttons.camera.position+Vector2(28,50),13)
	centered("暂停",_buttons.pause.position+Vector2(28,50),13)
	if _buttons.operations.visible:centered("系统",_buttons.operations.position+Vector2(28,50),13)
	var cp:Vector2=_buttons.camera.position+Vector2(28,23)
	draw_rect(Rect2(cp-Vector2(9,6),Vector2(18,12)),_white,false,2)
	draw_arc(cp,3,0,TAU,16,_white,1.5,true)
	draw_line(cp+Vector2(-5,-8),cp+Vector2(3,-8),_white,2)
	var pp:Vector2=_buttons.pause.position+Vector2(28,23)
	for x in [-4,4]: draw_line(pp+Vector2(x,-6),pp+Vector2(x,6),_white,3,true)
	var sp:Vector2=_buttons.operations.position+Vector2(28,23)
	if _buttons.operations.visible:
		draw_arc(sp,7,0,TAU,24,_white,2,true)
		for i in range(8): draw_line(sp+Vector2(8,0).rotated(i*TAU/8),sp+Vector2(11,0).rotated(i*TAU/8),_white,2,true)
	if movement_mode!="pilot" or systems_open: return
	if _buttons.flaps.visible:
		centered("襟翼 "+str(metrics.get("flap_label",metrics.get("flaps",0))),_buttons.flaps.position+Vector2(35,23),14)
		var fp:Vector2=_buttons.flaps.position+Vector2(35,49)
		draw_colored_polygon(PackedVector2Array([fp+Vector2(-14,4),fp+Vector2(10,-4),fp+Vector2(14,-4),fp+Vector2(14,7),fp+Vector2(-2,7)]),_white)
		draw_line(fp+Vector2(-12,24),fp+Vector2(12,24),_cyan if int(metrics.get("flaps",0))>0 else _muted,4,true)
	if _buttons.gear.visible:
		centered("起落架",_buttons.gear.position+Vector2(35,23),14)
		var gp:Vector2=_buttons.gear.position+Vector2(35,49)
		draw_arc(gp,7,0,TAU,24,_white,3,true)
		draw_line(gp+Vector2(0,-13),gp+Vector2(0,-6),_white,3)
		draw_line(gp+Vector2(-12,0),gp+Vector2(-7,0),_white,3)
		draw_line(gp+Vector2(7,0),gp+Vector2(12,0),_white,3)
		var extension:float=metrics.get("gear_position",1.0 if metrics.get("gear",true) else 0.0)
		var gear_state:="已放下" if extension>0.97 else "已收起" if extension<0.03 else "过渡 %d%%" % int(extension*100)
		centered(gear_state,gp+Vector2(0,31),11,_green if extension>0.97 else _cyan if extension>0.03 else _muted)
