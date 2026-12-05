extends "res://hud.gd"
## 0.5 simulation-control module. Same public contract as FlightHUD.
## Readouts display game telemetry; no certified instrument-system claims.
const AMBER := Color("f3be69")
const RED := Color("ff827b")
# Game airspeed is density-scaled EAS used as approximate indicated airspeed.
const AIRSPEED_LABEL := "IAS~"
var _unit := 1.0
var _starts: Dictionary = {}
var _canceled_buttons: Dictionary = {}
var _seen_mode := ""
var _seen_systems := false
var _last_frame: Dictionary = {}
var _cooldown: Dictionary = {}
var _clock := 0.0
var _scroll_remainder := 0.0
var auxiliary_instruments := false
const QUICK_ACTIONS := {"trim_up":"op_trim_up", "trim_down":"op_trim_down"}

func _ready() -> void:
	super._ready()
	_font=load("res://fonts/SkyboundUI157.otf")
	add_action("trim_down", "配平 −", Vector2.ZERO, Vector2(48,46))
	add_action("trim_up", "配平 +", Vector2.ZERO, Vector2(48,46))
	add_action("vtol", "短舱", Vector2.ZERO, Vector2(100,54))
	add_action("instruments", "仪表", Vector2.ZERO, Vector2(64,46))
	_layout()

func _panel_style(alpha: float) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(.035,.045,.052,alpha*.58)
	sb.set_corner_radius_all(5)
	sb.border_color = Color(.79,.84,.86,.26)
	sb.set_border_width_all(1)
	return sb

func _layout() -> void:
	release_pointers()
	if not _buttons.has("camera"): return
	_unit = clampf(minf(size.x/1280.0,size.y/720.0),.78,1.6)
	var u := _unit
	_place("pause",Rect2(20*u,20*u,60*u,46*u))
	_place("operations",Rect2(size.x-88*u,20*u,68*u,46*u))
	_place("camera",Rect2(size.x-88*u,78*u,68*u,46*u))
	_place("instruments",Rect2(size.x-88*u,130*u,68*u,46*u))
	_place("look_center",Rect2(size.x-88*u,182*u,68*u,46*u))
	_place("gear",Rect2(20*u,size.y-456*u,68*u,48*u))
	_place("flaps",Rect2(20*u,size.y-402*u,68*u,48*u))
	_place("vtol",Rect2(96*u,size.y-402*u,68*u,48*u))
	_place("context",Rect2(20*u,size.y-348*u,68*u,48*u))
	_place("trim_down",Rect2(96*u,size.y-104*u,48*u,44*u))
	_place("trim_up",Rect2(148*u,size.y-104*u,48*u,44*u))
	queue_redraw()

func _place(key:String,r:Rect2)->void:
	if not _buttons.has(key): return
	_buttons[key].position=r.position
	_buttons[key].size=r.size
	_buttons[key].add_theme_font_size_override("font_size",roundi(12*_unit))

func _console_top()->float:
	return size.y-290*_unit

func stick_center()->Vector2:
	return Vector2(size.x-116*_unit,clampf(size.y*.46,290*_unit,size.y-156*_unit))

func stick_radius()->float: return 76*_unit

func stick_hit_rect()->Rect2:
	return Rect2(stick_center()-Vector2.ONE*86*_unit,Vector2.ONE*172*_unit)

func throttle_top()->float: return _console_top()+30*_unit

func throttle_length()->float: return 204*_unit

func throttle_rect()->Rect2:
	return Rect2(20*_unit,_console_top(),68*_unit,262*_unit)

func throttle_axis_x()->float: return 54*_unit

func rudder_rect()->Rect2:
	return Rect2(size.x-202*_unit,stick_center().y+98*_unit,172*_unit,38*_unit)

func look_rect()->Rect2:
	return Rect2(100*_unit,78*_unit,maxf(0,size.x-202*_unit),maxf(0,size.y-158*_unit))

func release_pointers()->void:
	super.release_pointers()
	_scroll_remainder=0.0
	_starts.clear()
	_canceled_buttons.clear()

func _input(event:InputEvent)->void:
	if event is InputEventScreenTouch and (not event.pressed or event.canceled):
		var owned := _owns(event.index)
		if event.index==_scroll_pointer:
			if _scroll_dragging:_canceled_buttons[event.index]=true
			_scroll_pointer=-1;_scroll_dragging=false;_scroll_remainder=0.0
		if _button_pointers.has(event.index):
			var command:String=_button_pointers[event.index]
			_button_pointers.erase(event.index)
			if active and visible and not event.canceled and not _canceled_buttons.has(event.index) and _buttons.has(command) and _button_contains(_buttons[command],event.position):
				# Debounce duplicate platform release/repeat. Ordinary separate taps remain responsive.
				if _clock-float(_cooldown.get(command,-10.0))>.10:
					_cooldown[command]=_clock
					action.emit(str(QUICK_ACTIONS.get(command,command)))
		if event.index==_stick_pointer:_stick_pointer=-1;stick=Vector2.ZERO
		if event.index==_throttle_pointer:_throttle_pointer=-1
		if event.index==_rudder_pointer:_rudder_pointer=-1;_rudder=0.0
		if event.index==_look_pointer:_look_pointer=-1
		_starts.erase(event.index);_canceled_buttons.erase(event.index)
		if owned:get_viewport().set_input_as_handled()
		return
	if not active or not visible:return
	if event is InputEventScreenTouch:
		if _owns(event.index):get_viewport().set_input_as_handled();return
		var p:Vector2=event.position
		if systems_open and is_instance_valid(scroll_container) and scroll_container.get_global_rect().has_point(p) and _scroll_pointer<0:
			_scroll_pointer=event.index;_scroll_start=p;_scroll_last=p;_scroll_dragging=false;_scroll_remainder=0.0
		for command in _buttons:
			if systems_open and not str(command).begins_with("op_") and command not in ["operations","pause"]:continue
			if _button_contains(_buttons[command],p):
				# A button has one owner. A second finger cannot double-toggle it.
				if not _button_pointers.values().has(command):
					_button_pointers[event.index]=command;_starts[event.index]=p
				get_viewport().set_input_as_handled();return
		if systems_open or blocked_rect.has_point(p):get_viewport().set_input_as_handled();return
		# Hit regions are mutually exclusive; touches beginning in an occupied
		# control are consumed, never reassigned to head look or a nearby axis.
		if rudder_rect().has_point(p):
			if _rudder_pointer<0:_rudder_pointer=event.index;_update_rudder(p)
		elif stick_hit_rect().has_point(p):
			if _stick_pointer<0:_stick_pointer=event.index;_update_stick(p)
		elif movement_mode in ["pilot","vehicle"] and throttle_rect().has_point(p):
			if _throttle_pointer<0:_throttle_pointer=event.index;_update_throttle(p)
		elif (movement_mode!="pilot" or pilot_look_enabled) and look_rect().has_point(p):
			if _look_pointer<0:_look_pointer=event.index
		else:return
		_starts[event.index]=p;get_viewport().set_input_as_handled()
	elif event is InputEventScreenDrag:
		if event.index==_scroll_pointer and is_instance_valid(scroll_container):
			if event.position.distance_to(_scroll_start)>10*_unit:_scroll_dragging=true
			if _scroll_dragging:
				_canceled_buttons[event.index]=true
				var bar:=scroll_container.get_v_scroll_bar()
				# Retain subpixel motion, but discard overshoot at either scroll limit.
				var target:=clampf(float(scroll_container.scroll_vertical)+_scroll_remainder-event.position.y+_scroll_last.y,bar.min_value,maxf(bar.min_value,bar.max_value-bar.page))
				scroll_container.scroll_vertical=int(target)
				_scroll_remainder=target-float(scroll_container.scroll_vertical)
			_scroll_last=event.position;get_viewport().set_input_as_handled();return
		if _button_pointers.has(event.index):
			var command:String=_button_pointers[event.index]
			if not _button_contains(_buttons[command],event.position) or event.position.distance_to(_starts.get(event.index,event.position))>18*_unit:_canceled_buttons[event.index]=true
		elif event.index==_stick_pointer:_update_stick(event.position)
		elif event.index==_throttle_pointer:_update_throttle(event.position)
		elif event.index==_rudder_pointer:_update_rudder(event.position)
		elif event.index==_look_pointer:look_delta+=event.relative
		else:return
		get_viewport().set_input_as_handled()

func _owns(id:int)->bool:
	return id==_stick_pointer or id==_throttle_pointer or id==_rudder_pointer or id==_look_pointer or id==_scroll_pointer or _button_pointers.has(id)
func _update_stick(p:Vector2)->void:
	var raw:=((p-stick_center())/(stick_radius()*.90)).limit_length(1.0)
	var magnitude:=clampf((raw.length()-.025)/.975,0,1)
	stick=(raw.normalized()*pow(magnitude,1.55)*clampf(sensitivity/.8,.5,1.75)).limit_length(1)
func _update_rudder(p:Vector2)->void:
	_rudder=clampf((p.x-rudder_rect().get_center().x)/(rudder_rect().size.x*.40),-1,1)

func _process(delta:float)->void:
	_clock+=delta
	if _seen_mode!=movement_mode or _seen_systems!=systems_open:
		release_pointers();_seen_mode=movement_mode;_seen_systems=systems_open
	super._process(delta)

func _update_buttons()->void:
	super._update_buttons()
	if not _buttons.has("trim_up"):return
	var pilot:=movement_mode=="pilot" and not systems_open
	var rotor:=str(metrics.get("family",""))=="helicopter"
	var tilt:=bool(metrics.get("is_vtol",false))
	_buttons.gear.visible=pilot and bool(metrics.get("retractable_gear",true))
	_buttons.flaps.visible=pilot and not rotor and bool(metrics.get("has_flaps",true))
	_buttons.vtol.visible=pilot and tilt
	# Exact trim controls remain in the cockpit systems category.
	_buttons.trim_up.visible=false
	_buttons.trim_down.visible=false
	_buttons.camera.visible=not systems_open
	_buttons.instruments.visible=pilot
	for key in ["camera","pause","operations","gear","flaps","context","look_center","vtol","trim_up","trim_down","instruments"]:
		_buttons[key].text=""

func _top_status_layout()->Dictionary:
	# One logical-coordinate occupancy contract for both status drawing and notices.
	var u:=_unit
	var layout:Dictionary={"kind":"","panel":Rect2(),"occupied":Rect2(),"text":"","anchor":Vector2.ZERO,"font_size":12}
	if metrics.is_empty() or _font==null:return layout
	if movement_mode=="pilot":
		if systems_open:return layout
		if auxiliary_instruments or not bool(metrics.get("cockpit",true)) or not bool(metrics.get("live_cockpit_instruments",true)):
			layout.kind="flight_strip"
			layout.panel=Rect2(size.x*.5-258*u,20*u,516*u,43*u)
			layout.text="燃油 %.0f%%  ·  %s"%[float(metrics.get("fuel",0))*100, "旋翼 %.0f RPM"%float(metrics.get("rotor_rpm",0)) if str(metrics.get("family",""))=="helicopter" else "发动机 %.0f%%"%(float(metrics.get("engine_spool",0))*100)]
			layout.anchor=Vector2(size.x*.5,83*u)
			layout.font_size=11
		elif bool(metrics.get("autopilot",false)):
			layout.kind="autopilot"
			layout.text="AP 保持"
			layout.anchor=Vector2(size.x*.5,40*u)
		else:return layout
	else:
		layout.kind="movement"
		layout.text="%s  ·  %.1f km/h  ·  %s %.0f m" % [{"cabin":"机舱","walk":"步行","vehicle":"地勤车辆"}.get(movement_mode,"地面"),float(metrics.get("speed",0)),str(metrics.get("local_target","")),float(metrics.get("local_distance",0))]
		layout.anchor=Vector2(size.x*.5,43*u)
		layout.font_size=14
	var actual:=roundi(int(layout.font_size)*u)
	var width:=_font.get_string_size(str(layout.text),HORIZONTAL_ALIGNMENT_LEFT,-1,actual).x
	var anchor:Vector2=layout.anchor
	# _symtext uses a fixed 3-unit outline, including around the strip footer.
	var text_rect:=Rect2(anchor-Vector2(width*.5,_font.get_ascent(actual)),Vector2(width,_font.get_height(actual))).grow(3.0)
	var panel:Rect2=layout.panel
	layout.occupied=panel.merge(text_rect) if panel.has_area() else text_rect
	return layout

func _draw()->void:
	if metrics.is_empty() or _font==null:return
	var top:Dictionary=_top_status_layout()
	if str(top.kind)=="flight_strip":
		_draw_flight_strip(top)
		if not bool(metrics.get("cockpit",true)):_draw_external_instruments()
	elif not str(top.text).is_empty():
		_symtext(str(top.text),top.anchor,int(top.font_size),_cyan if str(top.kind)=="autopilot" else _white,true)
	_draw_action_keys()
	if not systems_open:_draw_controls()
	_draw_notice(top)

func _draw_flight_strip(layout:Dictionary)->void:
	var u:=_unit
	var r:Rect2=layout.panel
	draw_style_box(_panel,r)
	var values:Array=["%03d kt"%roundi(metrics.get("speed",0)),"%s ft"%_thousands(roundi(metrics.get("alt",0))),"%03d°"%int(metrics.get("heading",0)),"%+d ft/min"%(roundi(float(metrics.get("vs",0))/10)*10)]
	for i in 4:
		centered(values[i],r.position+Vector2((float(i)+.5)*129*u,28*u),roundi(16*u),_white)
		if i>0:draw_line(r.position+Vector2(i*129*u,12*u),r.position+Vector2(i*129*u,31*u),Color(.8,.85,.9,.2),u)
	_symtext(str(layout.text),layout.anchor,int(layout.font_size),_muted,true)

func _draw_engine_strip()->void:
	var u:=_unit
	var r:=Rect2(14*u,12*u,178*u,86*u)
	draw_style_box(_panel,r)
	var family:=str(metrics.get("family",""))
	var spool:float=float(metrics.get("engine_spool",-1))
	var rpm:float=float(metrics.get("rotor_rpm",0))
	var primary:="NR %.0f RPM"%rpm if family=="helicopter" else ("ENG %.0f%%"%(spool*100) if spool>=0 else "ENG  --")
	txt(primary,Vector2(25*u,35*u),roundi(14*u),_white)
	var fuel:float=clampf(float(metrics.get("fuel",0)),0,1)
	txt("FUEL %02d%%"%roundi(fuel*100),Vector2(25*u,56*u),roundi(12*u),AMBER if fuel<.12 else _cyan)
	draw_rect(Rect2(106*u,47*u,72*u,5*u),Color(.15,.22,.24))
	draw_rect(Rect2(106*u,47*u,72*u*fuel,5*u),AMBER if fuel<.12 else _cyan)
	var status_text:=" · ".join(engine_annunciations())
	var status_font:=roundi(11*u)
	while status_font>roundi(8*u) and _font.get_string_size(status_text,HORIZONTAL_ALIGNMENT_LEFT,-1,status_font).x>156*u:status_font-=1
	txt(status_text,Vector2(25*u,81*u),status_font,AMBER if bool(metrics.get("brakes",false)) else _green)

func aoa_readout()->String:
	# Rotor/tandem producers expose a zero sentinel, not measured airframe AoA.
	if not metrics.has("aoa") or str(metrics.get("family",""))=="helicopter" or str(metrics.get("backend","")) in ["rotorcraft","tandem_rotor","tandem_rotorcraft"]:return ""
	return "AOA %+.1f°"%float(metrics.aoa)

func engine_annunciations()->Array[String]:
	# engine_running is the existing master-enable flag; fuel-starved engines
	# may have master enabled while actual spool/thrust are zero.
	var statuses:Array[String]=[]
	if metrics.has("engine_running"):statuses.append("MASTER ON" if bool(metrics.engine_running) else "MASTER OFF")
	if metrics.has("engine_enabled"):
		var enabled:Variant=metrics.engine_enabled
		var enabled_count:=0
		for on:bool in enabled:
			if on:enabled_count+=1
		if enabled_count<enabled.size():statuses.append("EN %d/%d"%[enabled_count,enabled.size()])
	if bool(metrics.get("brakes",false)):statuses.append("PARK BRK")
	if float(metrics.get("afterburner",0))>.01:statuses.append("AB")
	if statuses.is_empty():statuses.append("MASTER --")
	return statuses

func _draw_controls()->void:
	var u:=_unit
	if movement_mode in ["pilot","vehicle"]:
		var r:=throttle_rect();var top:=throttle_top();var x:=throttle_axis_x();var span:=throttle_length()
		# Narrow edge track. Touch ownership still uses the full 68 px column.
		centered("总距" if str(metrics.get("family",""))=="helicopter" else "动力" if movement_mode=="vehicle" else "油门",Vector2(x,r.position.y+15*u),roundi(12*u),_white)
		draw_style_box(_panel,Rect2(x-20*u,top-4*u,40*u,span+8*u))
		draw_line(Vector2(x,top),Vector2(x,top+span),Color(.86,.90,.91,.24),3*u)
		draw_line(Vector2(x,top+(1-throttle)*span),Vector2(x,top+span),Color(.35,.79,.88,.85),3*u)
		for i in 5:
			var y:=top+float(i)*span/4
			draw_line(Vector2(x-13*u,y),Vector2(x-7*u,y),Color(.85,.90,.93,.6),u)
		var handle_y:=top+(1-throttle)*span
		draw_style_box(_handle,Rect2(x-18*u,handle_y-7*u,36*u,14*u))
		draw_line(Vector2(x-11*u,handle_y),Vector2(x+11*u,handle_y),Color(.28,.34,.37),u)
		centered("%d%%"%roundi(throttle*100),Vector2(x,r.end.y-5*u),roundi(14*u),_white)
	var sc:=stick_center();var sr:=stick_radius();var boundary:=stick_hit_rect()
	var track:=StyleBoxFlat.new();track.bg_color=Color(.03,.05,.06,.12);track.set_corner_radius_all(12);track.border_color=Color(.86,.91,.92,.23);track.set_border_width_all(1)
	draw_style_box(track,boundary)
	draw_line(sc-Vector2(sr-8*u,0),sc+Vector2(sr-8*u,0),Color(.8,.87,.89,.2),u)
	draw_line(sc-Vector2(0,sr-8*u),sc+Vector2(0,sr-8*u),Color(.8,.87,.89,.2),u)
	var knob:=sc+stick*sr*.72
	draw_circle(knob,19*u,Color(.82,.90,.92,.17))
	draw_arc(knob,19*u,0,TAU,40,Color(.84,.92,.94,.6),u,true)
	# A small yoke glyph anchors a discoverable transparent touch zone.
	draw_line(knob+Vector2(-10,-5)*u,knob+Vector2(-10,3)*u,_white,2*u)
	draw_line(knob+Vector2(10,-5)*u,knob+Vector2(10,3)*u,_white,2*u)
	draw_line(knob+Vector2(-10,3)*u,knob+Vector2(10,3)*u,_white,2*u)
	draw_line(knob+Vector2(0,3)*u,knob+Vector2(0,11)*u,_white,2*u)
	var caption:="周期变距" if str(metrics.get("family",""))=="helicopter" else "操纵"
	if movement_mode!="pilot":caption="行走" if movement_mode in ["cabin","walk"] else "转向"
	centered(caption,boundary.position+Vector2(boundary.size.x*.5,16*u),roundi(11*u),_muted)
	var rr:=rudder_rect();draw_style_box(_panel,rr)
	var mid:=rr.get_center()
	draw_line(mid-Vector2(59*u,0),mid+Vector2(59*u,0),Color(.85,.91,.94,.35),u)
	draw_line(mid-Vector2(0,6*u),mid+Vector2(0,6*u),_muted,u)
	draw_rect(Rect2(mid+Vector2(_rudder*59*u-3*u,-8*u),Vector2(6*u,16*u)),_cyan)
	centered("‹",rr.position+Vector2(13*u,25*u),roundi(21*u),_white)
	centered("›",rr.position+Vector2(rr.size.x-13*u,25*u),roundi(21*u),_white)

func _draw_action_keys()->void:
	for key:String in ["camera","pause","operations","look_center","gear","flaps","context","vtol","instruments"]:
		if not _buttons.has(key) or not _buttons[key].visible:continue
		var r:Rect2=_buttons[key].get_rect()
		var label:="";var value:="";var color:=_white
		match key:
			"camera":label="视角";value="座舱" if bool(metrics.get("cockpit",true)) else "外部"
			"pause":label="Ⅱ"
			"operations":label="系统"
			"look_center":label="归中"
			"instruments":label="仪表";color=_cyan if auxiliary_instruments else _white
			"gear":
				label="起落架"
				var ext:float=float(metrics.get("gear_position",0))
				value="放下" if ext>.97 else "收起" if ext<.03 else "转换 %d%%"%roundi(ext*100)
				color=_green if ext>.97 else AMBER if ext>.03 else _white
			"flaps":label="襟翼";value=str(metrics.get("flap_label","0"));color=_cyan
			"context":label="刹车" if movement_mode=="pilot" else str(metrics.get("context_action","操作"));value="已锁定" if bool(metrics.get("brakes",false)) and movement_mode=="pilot" else "";color=AMBER if bool(metrics.get("brakes",false)) else _white
			"vtol":label="短舱";value="%.0f°"%(float(metrics.get("vtol",0))*90);color=_cyan
		_draw_key(r,label,value,color,_button_pointers.values().has(key))

func _draw_key(r:Rect2,label:String,value:String,color:Color,pressed:bool=false)->void:
	draw_style_box(_panel,r)
	if pressed:draw_rect(r.grow(-2*_unit),Color(.3,.78,.87,.23))
	if value.is_empty():
		centered(label,r.get_center()+Vector2(0,5*_unit),roundi(15*_unit),color)
	else:
		centered(label,r.position+Vector2(r.size.x*.5,18*_unit),roundi(11*_unit),_muted)
		centered(value,r.position+Vector2(r.size.x*.5,36*_unit),roundi(13*_unit),color)

func _draw_notice(top:Dictionary)->void:
	if systems_open:return
	var u:=_unit
	var notice:String=str(metrics.get("notice",""))
	if notice.is_empty():return
	var max_width:=maxf(180*u,size.x-310*u)
	var font_size:=roundi(13*u)
	while _font.get_string_size(notice,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size).x>max_width-24*u and notice.length()>4:notice=notice.left(notice.length()-2)
	var width:=minf(max_width,_font.get_string_size(notice,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size).x+24*u)
	var occupied:Rect2=top.occupied
	var base_y:=98*u if auxiliary_instruments or not bool(metrics.get("cockpit",true)) else 26*u
	var y:=maxf(base_y,occupied.end.y+12*u) if occupied.has_area() else base_y
	var r:=Rect2(size.x*.5-width*.5,y,width,32*u)
	draw_style_box(_panel,r)
	centered(notice,r.position+Vector2(width*.5,22*u),font_size,AMBER)

func telemetry_snapshot()->Dictionary:
	return {"ias_kt":float(metrics.get("speed",0)),"alt_ft":float(metrics.get("alt",0)),"vs_fpm":float(metrics.get("vs",0)),"heading_deg":float(metrics.get("heading",0)),"fuel_fraction":float(metrics.get("fuel",0)),"gear_extension":float(metrics.get("gear_position",0)),"flap_extension":float(metrics.get("flap_position",0)),"engine_spool":float(metrics.get("engine_spool",-1)),"trim":float(metrics.get("trim",0)),"nacelle_fraction":float(metrics.get("vtol",0)),"throttle_command":throttle,"stick_command":stick,"rudder_command":_rudder}

const SYM := Color("c1f8d4")

func _symline(a:Vector2,b:Vector2,color:Color=SYM,width:float=1.3)->void:
	draw_line(a,b,Color(0,.02,.015,.72),(width+2.3)*_unit,true)
	draw_line(a,b,color,width*_unit,true)
func _symtext(value:String,p:Vector2,fs:int=12,color:Color=SYM,align_center:bool=false)->void:
	var actual:=roundi(fs*_unit)
	if align_center:p.x-=_font.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,actual).x*.5
	draw_string_outline(_font,p,value,HORIZONTAL_ALIGNMENT_LEFT,-1,actual,3,Color(0,.015,.01,.9))
	draw_string(_font,p,value,HORIZONTAL_ALIGNMENT_LEFT,-1,actual,color)

func _draw_external_instruments()->void:
	# External views retain actual attitude in a small optional reference at the
	# lower edge. The primary airspeed/altitude/heading/VSI strip stays above.
	var u:=_unit
	var c:=Vector2(size.x*.5,size.y-72*u)
	var r:=Rect2(c-Vector2(80,47)*u,Vector2(160,94)*u)
	draw_style_box(_panel,r)
	var pitch:float=rad_to_deg(float(metrics.get("pitch",0)))
	var bank:float=float(metrics.get("bank",0))
	var dy:=clampf(pitch,-20,20)*.75*u
	var axis:=Vector2(42*u,0).rotated(-bank)
	var shift:=Vector2(0,dy).rotated(-bank)
	_symline(c+shift-axis,c+shift+axis,_muted,1)
	_symline(c+Vector2(-17,0)*u,c+Vector2(-5,0)*u,_white,2)
	_symline(c+Vector2(5,0)*u,c+Vector2(17,0)*u,_white,2)
	draw_circle(c,2*u,_cyan)
	centered("俯仰 %+.1f°  坡度 %+.1f°"%[pitch,rad_to_deg(bank)],c+Vector2(0,36*u),roundi(10*u),_muted)

func _draw_flight_tape(c:Vector2,value:float,step:float,pixels_per_unit:float,label:String,units:String,left:bool)->void:
	var u:=_unit
	var direction:float=1 if left else -1
	var edge:=c.x+direction*35*u
	# Thin translucent tape, shared ladder height; no added floating panel.
	draw_rect(Rect2(c.x-33*u,c.y-83*u,66*u,166*u),Color(.025,.055,.045,.25))
	_symline(Vector2(edge,c.y-83*u),Vector2(edge,c.y+83*u),SYM,1)
	for offset in range(-5,6):
		var mark:=floorf(value/step)*step+float(offset)*step
		if left and mark<0:continue
		var y:=c.y-(mark-value)*pixels_per_unit*u
		if absf(y-c.y)>81*u:continue
		_symline(Vector2(edge,y),Vector2(edge-direction*9*u,y),SYM,1)
		if absf(y-c.y)>16*u:_symtext(str(roundi(mark)),Vector2(c.x-direction*3*u,y+4*u),11,SYM,true)
	var value_box:=Rect2(c.x-34*u,c.y-16*u,68*u,32*u)
	draw_rect(value_box,Color(.015,.035,.025,.83))
	draw_rect(value_box,SYM,false,u)
	_symtext("%03d"%roundi(value) if left else _thousands(roundi(value)),c+Vector2(0,8*u),19,SYM,true)
	_symtext(label,c+Vector2(0,-112*u),11,SYM,true)
	_symtext(units,c+Vector2(0,-95*u),9,_muted,true)
	_symline(Vector2(edge+direction*7*u,c.y),Vector2(edge+direction*13*u,c.y-5*u),SYM,1.2)
	_symline(Vector2(edge+direction*7*u,c.y),Vector2(edge+direction*13*u,c.y+5*u),SYM,1.2)

func _draw_flap_detents(r:Rect2)->void:
	var count:=maxi(2,int(metrics.get("flap_detent_count",3)))
	var u:=_unit
	var y:=r.end.y-6*u
	var start:=r.position.x+17*u
	var length:=r.size.x-34*u
	draw_line(Vector2(start,y),Vector2(start+length,y),_muted,u)
	for i in count:
		var x:=start+float(i)/float(count-1)*length
		draw_line(Vector2(x,y-3*u),Vector2(x,y+2*u),_muted,u)
		if i==int(metrics.get("flaps",0)):draw_circle(Vector2(x,y),3*u,_cyan)
	var actual:=clampf(float(metrics.get("flap_position",0))/float(count-1),0,1)
	draw_line(Vector2(start+actual*length,y-5*u),Vector2(start+actual*length,y+3*u),_white,2*u)

func _draw_gear_lamps(r:Rect2)->void:
	var u:=_unit
	var actual:=float(metrics.get("gear_position",0))
	var color:=_green if actual>.97 else AMBER if actual>.03 else Color(.25,.3,.32)
	# Three lamps are a compact collective down-lock indication based on the
	# existing shared gear-extension variable, not per-wheel sensors.
	for i in 3:draw_circle(Vector2(r.get_center().x+float(i-1)*9*u,r.end.y-7*u),2.1*u,color)

func external_instrument_state()->Dictionary:
	# Shared geometry for rendering and deterministic convention tests.
	var u:=_unit
	var center:=Vector2(size.x*.5,clampf(size.y*.37,270*u,310*u))
	var pitch:=rad_to_deg(float(metrics.get("pitch",0)))
	var bank:float=float(metrics.get("bank",0))
	var heading:=fposmod(float(metrics.get("heading",0)),360)
	var heading_marks:Array=[]
	for step in range(-7,8):
		var mark:=floorf(heading/5)*5+float(step)*5
		var offset:=wrapf(mark-heading,-180,180)
		if absf(offset)<=32:heading_marks.append({"value":fposmod(mark,360),"offset_deg":offset})
	var pitch_marks:Array=[]
	for degrees in range(-90,91,5):
		var y:float=(pitch-float(degrees))*2.8*u
		if absf(y)<=83*u:pitch_marks.append({"degrees":degrees,"y":y})
	return {"center":center,"pitch_deg":pitch,"bank_rad":bank,"heading_deg":heading,"heading_marks":heading_marks,"pitch_marks":pitch_marks,"horizon_left":center+Vector2(-69*u,pitch*2.8*u).rotated(-bank),"horizon_right":center+Vector2(69*u,pitch*2.8*u).rotated(-bank),"vs_fraction":clampf(float(metrics.get("vs",0))/2000,-1,1)}
