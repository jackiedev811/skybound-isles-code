extends RefCounted
## User-triggered display getters only. No polling, persistence, capture or upload.
## Screen metrics are OS reports, not a measurement of the physical LCD panel.

static func snapshot(window: Window, hud: Control, selected_quality: int) -> Dictionary:
	if not is_instance_valid(window) or not window.is_inside_tree():
		return {"available": false, "reason": "window_unavailable"}
	var headless: bool = DisplayServer.get_name() == "headless"
	var mobile_safe_area: bool = OS.has_feature("android") or OS.has_feature("ios")
	var result: Dictionary = {
		"available": not headless,
		"reason": "headless" if headless else "ok",
		"window_px": _integer_pair(window.size),
		"viewport_visible_size": _float_pair(window.get_visible_rect().size),
		"hud_logical_size": _float_pair(hud.size) if is_instance_valid(hud) else [],
		"design_size": _integer_pair(window.content_scale_size),
		"content_scale_mode": _scale_mode(window.content_scale_mode),
		"content_scale_aspect": _scale_aspect(window.content_scale_aspect),
		"content_scale_factor": window.content_scale_factor,
		"stretch_xy": _float_pair(window.get_stretch_transform().get_scale()),
		"selected_quality": selected_quality,
		"scale_3d_setting": window.scaling_3d_scale,
		"safe_area_mobile_api": mobile_safe_area,
	}
	# Headless DisplayServer getters return dummy values. Never label them as data.
	if headless:
		return result
	result["screen_reported_px"] = _integer_pair(DisplayServer.screen_get_size(DisplayServer.SCREEN_OF_MAIN_WINDOW))
	result["client_px"] = _integer_pair(DisplayServer.window_get_size(window.get_window_id()))
	var safe: Rect2i = DisplayServer.get_display_safe_area()
	result["safe_area_screen_rect"] = [safe.position.x, safe.position.y, safe.size.x, safe.size.y]
	return result

static func describe(data: Dictionary) -> String:
	if not bool(data.get("available", false)):
		return "当前没有可用显示窗口。无界面测试不能验证设备分辨率。"
	var quality: int = int(data.get("selected_quality", -1))
	var quality_name: String = ["流畅", "均衡", "高清"][quality] if quality >= 0 and quality < 3 else "未知"
	var lines: PackedStringArray = [
		"显示信息（只读，点击时读取）",
		"屏幕像素（系统报告）：" + _size_text(data.get("screen_reported_px", [])),
		"应用窗口像素：" + _size_text(data.get("window_px", [])),
		"窗口客户区像素：" + _size_text(data.get("client_px", [])),
		"视口可见尺寸：" + _size_text(data.get("viewport_visible_size", [])),
		"界面逻辑尺寸：" + _size_text(data.get("hud_logical_size", [])),
		"设计基准：" + _size_text(data.get("design_size", [])),
		"缩放模式：%s / %s" % [str(data.get("content_scale_mode", "未知")), str(data.get("content_scale_aspect", "未知"))],
		"界面附加缩放：%.3f" % float(data.get("content_scale_factor", 1.0)),
		"界面 X/Y 缩放：" + _size_text(data.get("stretch_xy", [])),
		"当前画质：" + quality_name,
		"3D 每轴比例（设置值）：%.1f%%" % (100.0 * float(data.get("scale_3d_setting", 1.0))),
	]
	var safe: Array = data.get("safe_area_screen_rect", [])
	if safe.size() == 4 and float(safe[2]) > 0 and float(safe[3]) > 0:
		lines.append("安全区域（屏幕像素）：X %d / Y %d / 宽 %d / 高 %d" % safe)
	else:
		lines.append("安全区域：系统未返回有效区域")
	if not bool(data.get("safe_area_mobile_api", false)):
		lines.append("当前安全区域来自桌面回退值，不能代表 Android。")
	lines.append("屏幕、窗口、逻辑尺寸可不同。此处未读取实际 3D 渲染缓冲，也未验证平板显示。")
	lines.append("仅在本页显示；窗口或画质变化后请点击刷新。")
	return "\n".join(lines)

static func _integer_pair(value: Vector2i) -> Array[int]:
	return [value.x, value.y]

static func _float_pair(value: Vector2) -> Array[float]:
	return [value.x, value.y]

static func _size_text(value: Array) -> String:
	if value.size() != 2 or float(value[0]) <= 0 or float(value[1]) <= 0:
		return "不可用"
	return "%.3f x %.3f" % [float(value[0]), float(value[1])]

static func _scale_mode(value: int) -> String:
	match value:
		Window.CONTENT_SCALE_MODE_DISABLED: return "disabled"
		Window.CONTENT_SCALE_MODE_CANVAS_ITEMS: return "canvas_items"
		Window.CONTENT_SCALE_MODE_VIEWPORT: return "viewport"
	return "unknown"

static func _scale_aspect(value: int) -> String:
	match value:
		Window.CONTENT_SCALE_ASPECT_IGNORE: return "ignore"
		Window.CONTENT_SCALE_ASPECT_KEEP: return "keep"
		Window.CONTENT_SCALE_ASPECT_KEEP_WIDTH: return "keep_width"
		Window.CONTENT_SCALE_ASPECT_KEEP_HEIGHT: return "keep_height"
		Window.CONTENT_SCALE_ASPECT_EXPAND: return "expand"
	return "unknown"
