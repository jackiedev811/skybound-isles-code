extends Node3D
class_name FlightWorld
## Original procedural scenery geometry with documented CC0 PBR materials.
## Distances and heights are metres.
## Aircraft use height_at() rather than engine physics for ground contact.

const Specs = preload("res://terrain_specs.gd")
const AirportDetail = preload("res://environment_v06/airport_detail.gd")
var airports: Array = []
var region_id: String = "pelican_archipelago"
var region_spec: Dictionary = {}
var mission_sites: Array = []
var _landing_surfaces: Array = []
var _remote_strips: Array = []
var _land_clearings: Array = []
var _ground_zones: Array = []
var _collision_obstacles: Array = []
var _obstacle_cells: Dictionary = {}
const OBSTACLE_CELL: float = 400.0
var region_index: int = 0
var region_name: String = "Pelican Archipelago"
var _noise: FastNoiseLite = FastNoiseLite.new()
var _detail: FastNoiseLite = FastNoiseLite.new()
var _rng: RandomNumberGenerator = RandomNumberGenerator.new()
var _materials: Dictionary = {}
var _box_batches: Dictionary = {}
var _height_grid: PackedFloat32Array = PackedFloat32Array()
var _grid_steps: int = 0
var _terrain_max_height: float = 0.0
var _ocean_material: ShaderMaterial
const TERRAIN_EXTENT: float = 7800.0
const GRID_STEP: float = 75.0
const REGION_NAMES: Array[String] = ["Pelican Archipelago", "Aster Alpine Valley", "Saffron Desert Basin", "Meridian Metropolitan Coast", "Evergreen Forest and Lakes"]

func build(map_index: int = 0) -> void:
	for child: Node in get_children():
		remove_child(child)
		child.queue_free()
	region_index = clampi(map_index, 0, 4)
	region_spec = Specs.region(region_index)
	region_id = str(region_spec.id)
	region_name = REGION_NAMES[region_index]
	_rng.seed = 75291 + region_index * 137
	_noise.seed = 9038 + region_index * 170
	_noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_noise.frequency = 0.00043
	_noise.fractal_octaves = 3
	_detail.seed = 286 + region_index * 370
	_detail.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_detail.frequency = 0.0025
	_detail.fractal_octaves = 2
	_materials.clear()
	_box_batches.clear()
	_height_grid.clear()
	_grid_steps = 0
	_terrain_max_height = 0.0
	mission_sites.clear()
	_landing_surfaces.clear()
	_remote_strips.clear()
	_land_clearings.clear()
	_ground_zones.clear()
	_collision_obstacles.clear()
	_obstacle_cells.clear()
	_configure_airports()
	_build_ocean()
	_build_terrain()
	for i: int in range(airports.size()):
		_build_airport(i)
	_build_mission_sites()
	_build_vegetation()
	_build_landmarks()
	_flush_boxes()
	AirportDetail.build(self,airports)
	_build_clouds()
	# Original authored tree family: reuse existing Pelican placements/collisions.
	# Other biomes retain their separately reviewed vegetation.
	if region_index==0 and is_inside_tree():
		var authored_trees=preload("res://environment_v07/vegetation/coastal_trees.gd").new()
		authored_trees.name="Authored coastal broadleaf family"
		add_child(authored_trees)
		authored_trees.configure(self)
		authored_trees.enable(true)
		authored_trees.camera=get_viewport().get_camera_3d()
		if is_instance_valid(authored_trees.camera):authored_trees.update_lod(authored_trees.camera.global_position)

func _configure_airports() -> void:
	airports = region_spec.airports.duplicate(true)
	for site: Dictionary in region_spec.mission_sites:
		if site.kind in ["supply_zone","search_area"]:
			var clearing:Dictionary=site.duplicate(true)
			var cp:Vector3=clearing.position
			cp.y=_raw_height(cp.x,cp.z)
			assert(cp.y>2.0,"Land-required mission site is configured over water: "+str(site.id))
			clearing.position=cp
			_land_clearings.append(clearing)
		if site.kind == "remote_strip":
			var strip: Dictionary = site.duplicate(true)
			var p: Vector3 = strip.position
			p.y = maxf(8.0,_raw_height(p.x,p.z))
			strip.position = p
			_remote_strips.append(strip)

func initial_spawn() -> Vector3:
	if airports.is_empty():
		return Vector3(0, 2.5, 0)
	var a: Dictionary = airports[0]
	return Vector3(a.position) + Vector3(0, 2.5, float(a.length) * (0.42 if region_index>=3 else 0.32))

func height_at(x: float, z: float) -> float:
	var result: float = maxf(0.0,_surface_height(x,z))
	for surface: Dictionary in _landing_surfaces:
		if _inside_surface(Vector3(x,0,z),surface): result = maxf(result,float(surface.top))
	return result

func terrain_height_at(x:float,z:float)->float:
	# Bare terrain/water contact, excluding elevated decks and overhangs.
	return maxf(0.0,_surface_height(x,z))

func support_height_at(pos:Vector3)->float:
	# Position-aware support avoids treating a platform above an aircraft as
	# ground underneath it. Solid underside/column impacts use obstacle OBBs.
	var result:float=terrain_height_at(pos.x,pos.z)
	for surface:Dictionary in _landing_surfaces:
		if float(surface.top)<=pos.y+0.75 and _inside_surface(pos,surface):result=maxf(result,float(surface.top))
	return result

func water_at(pos: Vector3) -> bool:
	for surface: Dictionary in _landing_surfaces:
		if float(surface.top)<=pos.y+0.75 and _inside_surface(pos,surface): return false
	return _surface_height(pos.x,pos.z)<=0.0

func _inside_surface(pos: Vector3, surface: Dictionary) -> bool:
	var local: Vector3 = Basis(Vector3.UP,float(surface.heading)).inverse()*(pos-Vector3(surface.position))
	return absf(local.x)<=float(surface.size.x)*0.5 and absf(local.z)<=float(surface.size.y)*0.5

func surface_at(pos: Vector3) -> Dictionary:
	var kind: String = str(region_spec.get("terrain_surface","grass"))
	var site_id: String = ""
	if region_index==3 and _urban_road_at(pos):kind="asphalt"
	for surface: Dictionary in _landing_surfaces:
		if float(surface.top)<=pos.y+0.75 and _inside_surface(pos,surface): kind=str(surface.surface);site_id=str(surface.id);break
	if site_id.is_empty():
		for zone:Dictionary in _ground_zones:
			if _inside_surface(pos,zone):kind=str(zone.surface);site_id=str(zone.id);break
	if site_id.is_empty():
		var runway: int = runway_at(pos)
		if runway>=0: kind=str(airports[runway].get("surface","asphalt"));site_id=str(airports[runway].id)
		elif water_at(pos):kind="water"
	var values: Dictionary = {"asphalt":Vector2(1.0,0.03),"concrete":Vector2(0.95,0.05),"gravel":Vector2(0.65,0.55),"grass":Vector2(0.60,0.45),"sand":Vector2(0.38,0.80),"snow":Vector2(0.40,0.35),"deck":Vector2(0.90,0.03),"water":Vector2(0.12,0.05)}
	var pair: Vector2 = values.get(kind,Vector2(0.6,0.4))
	return {"surface":kind,"friction":pair.x,"roughness":pair.y,"elevation_m":support_height_at(pos),"site_id":site_id,"temperature_c":float(region_spec.get("temperature_c",15.0))}

func get_mission_site(id: String) -> Dictionary:
	for site: Dictionary in mission_sites:
		if str(site.id)==id:return site.duplicate(true)
	return {}

func collision_terrain_grid() -> Dictionary:
	return {"cell_size":GRID_STEP,"origin":Vector2(-TERRAIN_EXTENT,-TERRAIN_EXTENT),"diagonal":"x_plus_z","terrain_height_method":"terrain_height_at","max_height":_terrain_max_height,"max_height_certified":true}

func get_collision_obstacles(query: AABB) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var seen: Dictionary = {}
	var low := Vector2i(floori(query.position.x/OBSTACLE_CELL),floori(query.position.z/OBSTACLE_CELL))
	var high := Vector2i(floori(query.end.x/OBSTACLE_CELL),floori(query.end.z/OBSTACLE_CELL))
	for x in range(low.x,high.x+1):
		for z in range(low.y,high.y+1):
			for index: int in _obstacle_cells.get(Vector2i(x,z),[]):
				if seen.has(index):continue
				seen[index]=true
				var obstacle: Dictionary = _collision_obstacles[index]
				if query.intersects(obstacle.aabb):result.append(obstacle)
	return result

func _register_obstacle(id: String, kind: String, size: Vector3, position: Vector3, heading: float, material: String) -> void:
	var transform := Transform3D(Basis(Vector3.UP,heading),position)
	var half: Vector3 = size.abs()*0.5
	var bounds: AABB = transform*AABB(-half,half*2.0)
	var record := {"id":region_id+"/"+id,"kind":kind,"shape":"obb","transform":transform,"center":position,"half_extents":half,"aabb":bounds,"material":material,"velocity":Vector3.ZERO}
	var index: int = _collision_obstacles.size()
	_collision_obstacles.append(record)
	var low := Vector2i(floori(bounds.position.x/OBSTACLE_CELL),floori(bounds.position.z/OBSTACLE_CELL))
	var high := Vector2i(floori(bounds.end.x/OBSTACLE_CELL),floori(bounds.end.z/OBSTACLE_CELL))
	for x in range(low.x,high.x+1):
		for z in range(low.y,high.y+1):
			var cell := Vector2i(x,z)
			if not _obstacle_cells.has(cell):_obstacle_cells[cell]=[]
			_obstacle_cells[cell].append(index)

func _collidable_key(key: String) -> bool:
	if key in ["Solid river bridge deck","Solid lake service bridge"]:return false # registered as supporting decks below
	return key in ["Terminal warm walls","Terminal roof","Control tower","Tower glass","Tower roof","Hangar walls","Hangar metal roofs","Village plaster","Village foundation","Village roofs","Lighthouse stone base","Lighthouse coral","Lighthouse ivory","Lighthouse cap","Viaduct piers","Viaduct deck"] or key.begins_with("Solid ") or key in ["City pitched roof","Warehouse pitched roof"]

func _obstacle_key(key: String, position: Vector3) -> String:
	return "%s/%d_%d_%d" % [key.to_snake_case(),roundi(position.x*10),roundi(position.y*10),roundi(position.z*10)]

func in_bounds(pos: Vector3, margin: float = 0.0) -> bool:
	# The rendered terrain is a 15.6km square; beyond it is open ocean.
	var extent: float = maxf(0.0, TERRAIN_EXTENT - margin)
	return absf(pos.x) <= extent and absf(pos.z) <= extent

func _surface_height(x: float, z: float) -> float:
	# Mesh cells use triangles A-C-B and B-C-D, not bilinear quads.
	# Reusing the actual Float32 vertex heights keeps contact on those planes.
	if absf(x) > TERRAIN_EXTENT or absf(z) > TERRAIN_EXTENT:
		return -65.0
	if _height_grid.is_empty() or _grid_steps == 0:
		return _terrain_height(x, z)
	var grid_x: float = (x + TERRAIN_EXTENT) / GRID_STEP
	var grid_z: float = (z + TERRAIN_EXTENT) / GRID_STEP
	var xi: int = clampi(int(floor(grid_x)), 0, _grid_steps - 1)
	var zi: int = clampi(int(floor(grid_z)), 0, _grid_steps - 1)
	var u: float = grid_x - xi
	var v: float = grid_z - zi
	var stride: int = _grid_steps + 1
	var idx: int = zi * stride + xi
	var a: float = _height_grid[idx]
	var b: float = _height_grid[idx + 1]
	var c: float = _height_grid[idx + stride]
	var d: float = _height_grid[idx + stride + 1]
	if u + v <= 1.0:
		return a + (b - a) * u + (c - a) * v
	return b * (1.0 - v) + c * (1.0 - u) + d * (u + v - 1.0)

func runway_at(pos: Vector3) -> int:
	for i: int in range(airports.size()):
		var a: Dictionary = airports[i]
		var local: Vector3 = _airport_local(pos, a)
		if absf(local.x) <= float(a.width) * 0.5 + 2.0 and absf(local.z) <= float(a.length) * 0.5 + 3.0:
			return i
	return -1

func _airport_local(pos: Vector3, a: Dictionary) -> Vector3:
	return Basis(Vector3.UP, float(a.heading)).inverse() * (pos - Vector3(a.position))

func _airport_point(a: Dictionary, local: Vector3) -> Vector3:
	return Vector3(a.position) + Basis(Vector3.UP, float(a.heading)) * local

func _raw_height(x: float, z: float) -> float:
	var n: float = _noise.get_noise_2d(x, z)
	var d: float = _detail.get_noise_2d(x, z)
	match region_index:
		0:
			var islands: Array[Vector4] = [
				Vector4(-1700, 1500, 1950, 2200), Vector4(1900, -1450, 1920, 1870),
				Vector4(-2300, -2600, 1900, 1950), Vector4(2300, 2900, 900, 1180),
				Vector4(4700, -3900, 1300, 1250), Vector4(-5100, 300, 1100, 1800),
				Vector4(400, -5300, 1800, 980), Vector4(5300, 1300, 1300, 1550)
			]
			var island: float = 0.0
			for shape: Vector4 in islands:
				var q: float = pow((x - shape.x) / shape.z, 2.0) + pow((z - shape.y) / shape.w, 2.0)
				island = maxf(island, maxf(0.0, 1.0 - q))
			return -65.0 + pow(island, 1.35) * (300.0 + n * 330.0 + d * 32.0)
		1:
			# A broad north/south flying valley, with an irregular mountain wall on each side.
			var valley: float = pow(clampf(absf(x + sin(z * 0.00062) * 550.0) / 3800.0, 0.0, 1.4), 1.45)
			var ridges: float = absf(n) * 600.0 + maxf(n, 0.0) * 1200.0
			return 165.0 + valley * 1180.0 + ridges * (0.28 + valley) + d * (20.0 + valley * 90.0)
		2:
			var mesa: float = smoothstep(0.1,0.37,n)*530.0
			var dunes: float = sin(x*0.0017+z*0.0006)*18.0+d*28.0
			var ground: float = 65.0+mesa+dunes+maxf(absf(x)-4400.0,0.0)*0.07
			var gorge_x: float = 4000.0+sin(z*0.0005)*300.0
			var gorge_d: float = absf(x-gorge_x)
			var along: float = 1.0-smoothstep(1800.0,2900.0,absf(z+200.0))
			ground+=along*(1.0-smoothstep(350.0,1050.0,gorge_d))*180.0
			return lerpf(ground,minf(ground,48.0+d*10.0),along*(1.0-smoothstep(110.0,300.0,gorge_d)))
		3:
			var ground: float = 18.0+n*8.0+d*2.0+maxf(x-3600.0,0.0)*0.055
			var river_x: float = sin(z*0.00038)*340.0+cos(z*0.00011)*130.0
			ground=lerpf(-14.0,ground,smoothstep(145.0,310.0,absf(x-river_x)))
			var road_bank:float=1.0-smoothstep(16.0,70.0,absf(z+550.0))
			if x>=-1000 and x<=-310:ground=lerpf(ground,lerpf(18.0,44.0,smoothstep(-1000.0,-310.0,x)),road_bank)
			if x>=510 and x<=1170:ground=lerpf(ground,lerpf(44.0,18.0,smoothstep(510.0,1170.0,x)),road_bank)
			return lerpf(ground,-65.0,smoothstep(4650.0,6300.0,z))
		_:
			var ground: float = 105.0+n*135.0+d*22.0+maxf(absf(x)-3200.0,0.0)*0.10
			for lake: Vector4 in [Vector4(250,850,1450,1700),Vector4(1750,-1400,1450,1400)]:
				var q: float = pow((x-lake.x)/lake.z,2)+pow((z-lake.y)/lake.w,2)
				ground=lerpf(ground,-20.0+q*31.0,1.0-smoothstep(0.65,1.20,q))
			# A narrow channel joins the actual zero-elevation lake basins.
			var channel: float = absf(x-(750.0-z*0.36))
			if z>-1250 and z<800:ground=lerpf(ground,-8.0,1.0-smoothstep(70.0,145.0,channel))
			return ground

func _terrain_height(x: float, z: float) -> float:
	var h: float = _raw_height(x, z)
	for clearing:Dictionary in _land_clearings:
		var local:Vector3=Vector3(x,0,z)-Vector3(clearing.position)
		var distance:float=Vector2(maxf(absf(local.x)-float(clearing.size.x)*0.5-45.0,0),maxf(absf(local.z)-float(clearing.size.y)*0.5-45.0,0)).length()
		h=lerpf(h,float(clearing.position.y),1.0-smoothstep(0,140,distance))
	for a: Dictionary in airports:
		var local: Vector3 = _airport_local(Vector3(x, 0, z), a)
		var half_length: float = float(a.length) * 0.5
		var edge_x: float = maxf(absf(local.x) - (float(a.width) * 0.5 + 175.0), 0.0)
		var edge_z: float = maxf(absf(local.z) - (half_length + 160.0), 0.0)
		var blend: float = 1.0 - smoothstep(0.0, 560.0, Vector2(edge_x, edge_z).length())
		h = lerpf(h, float(a.position.y), blend)
		# Protect a 3.5% terrain envelope below normal 6% final approaches.
		# Full-width and longitudinal padding protect every 75 m mesh vertex
		# crossing a rotated final, including the 2250 m test endpoint.
		var approach_z: float = maxf(absf(local.z) - half_length, 0.0)
		if approach_z < 3000.0 and absf(local.x) < 500.0:
			var corridor: float = (1.0 - smoothstep(220.0, 500.0, absf(local.x))) * (1.0 - smoothstep(2400.0, 3000.0, approach_z))
			var ceiling: float = float(a.position.y) + maxf(approach_z - 200.0, 0.0) * 0.035
			h = lerpf(h, minf(h, ceiling), corridor)
	for strip: Dictionary in _remote_strips:
		var local: Vector3 = Basis(Vector3.UP,float(strip.heading)).inverse()*(Vector3(x,0,z)-Vector3(strip.position))
		var distance: float = Vector2(maxf(absf(local.x)-float(strip.size.x)*0.5-110,0),maxf(absf(local.z)-float(strip.size.y)*0.5-110,0)).length()
		h=lerpf(h,float(strip.position.y),1.0-smoothstep(0,210,distance))
	return h

func _build_ocean() -> void:
	var ocean := MeshInstance3D.new()
	ocean.name = "Quiet turquoise ocean"
	var plane := PlaneMesh.new()
	plane.size = Vector2(60000, 60000)
	ocean.mesh = plane
	ocean.position.y = 0.0
	var shader: Shader = load("res://assets/shaders/coastal_water.gdshader")
	var water_material := ShaderMaterial.new()
	water_material.shader = shader
	water_material.set_shader_parameter("inland_lake",region_index==4)
	water_material.set_shader_parameter("reflection_sky",load("res://assets/cc0/polyhaven/sunflowers_puresky_2k.hdr"))
	_ocean_material = water_material
	ocean.material_override = water_material
	add_child(ocean)

# Water-only light inputs follow the same selected time as Main's sky.
func set_water_environment(time_index:int) -> void:
	if _ocean_material==null:return
	_ocean_material.set_shader_parameter("daylight_reflection",time_index==0)
	_ocean_material.set_shader_parameter("reflection_horizon",Vector3(0.36,0.24,0.16) if time_index==1 else Vector3(0.025,0.05,0.075))
	_ocean_material.set_shader_parameter("reflection_zenith",Vector3(0.10,0.18,0.25) if time_index==1 else Vector3(0.003,0.009,0.018))

func _build_terrain() -> void:
	var steps: int = int(TERRAIN_EXTENT * 2.0 / GRID_STEP)
	var heights := PackedFloat32Array()
	heights.resize((steps + 1) * (steps + 1))
	for zi: int in range(steps + 1):
		for xi: int in range(steps + 1):
			heights[zi * (steps + 1) + xi] = _terrain_height(-TERRAIN_EXTENT + xi * GRID_STEP, -TERRAIN_EXTENT + zi * GRID_STEP)
	_height_grid = heights
	_terrain_max_height=0.0
	for actual_height:float in _height_grid:_terrain_max_height=maxf(_terrain_max_height,actual_height)
	_grid_steps = steps
	var coast_image := Image.create(steps+1,steps+1,false,Image.FORMAT_RF)
	for zi in range(steps+1):
		for xi in range(steps+1): coast_image.set_pixel(xi,zi,Color(heights[zi*(steps+1)+xi],0,0,1))
	if is_instance_valid(_ocean_material): _ocean_material.set_shader_parameter("coastline_height",ImageTexture.create_from_image(coast_image))
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	for zi: int in range(steps):
		for xi: int in range(steps):
			var x: float = -TERRAIN_EXTENT + xi * GRID_STEP
			var z: float = -TERRAIN_EXTENT + zi * GRID_STEP
			var idx: int = zi * (steps + 1) + xi
			var a := Vector3(x, heights[idx], z)
			var b := Vector3(x + GRID_STEP, heights[idx + 1], z)
			var c := Vector3(x, heights[idx + steps + 1], z + GRID_STEP)
			var d := Vector3(x + GRID_STEP, heights[idx + steps + 2], z + GRID_STEP)
			_terrain_triangle(a, c, b, vertices, normals, colors)
			_terrain_triangle(b, c, d, vertices, normals, colors)
	var arrays: Array = []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_COLOR] = colors
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var instance := MeshInstance3D.new()
	instance.name = region_name + " · smooth coastal terrain (low-poly land topology)"
	instance.mesh = mesh
	var material := ShaderMaterial.new()
	material.shader = load("res://assets/shaders/coastal_terrain.gdshader")
	material.set_shader_parameter("biome", region_index)
	var airport_frames:=PackedVector4Array()
	var airport_sizes:=PackedVector2Array()
	for a:Dictionary in airports:
		var ap:Vector3=a.position
		airport_frames.append(Vector4(ap.x,ap.y,ap.z,float(a.heading)))
		airport_sizes.append(Vector2(float(a.width),float(a.length)))
	material.set_shader_parameter("airport_frames",airport_frames)
	material.set_shader_parameter("airport_sizes",airport_sizes)
	if region_index in [0,3,4]:
		for channel in ["albedo","normal","roughness"]:
			var suffix: String = {"albedo":"diff","normal":"nor_gl","roughness":"rough"}[channel]
			material.set_shader_parameter("grass_"+channel,load("res://assets/cc0/polyhaven/leafy_grass_"+suffix+"_1k.jpg"))
			material.set_shader_parameter("rock_"+channel,load("res://assets/cc0/polyhaven/aerial_rocks_04_"+suffix+"_1k.jpg"))
	instance.material_override = material
	add_child(instance)

func _terrain_triangle(a: Vector3, b: Vector3, c: Vector3, vertices: PackedVector3Array, normals: PackedVector3Array, colors: PackedColorArray) -> void:
	# Area remains the exact collision triangle; only shared vertex normals/color are smoothed.
	for point: Vector3 in [a, c, b]:
		var normal := Vector3(_surface_height(point.x-GRID_STEP,point.z)-_surface_height(point.x+GRID_STEP,point.z),GRID_STEP*2.0,_surface_height(point.x,point.z-GRID_STEP)-_surface_height(point.x,point.z+GRID_STEP)).normalized()
		var face := (b-a).cross(c-a).normalized()
		if normal.dot(face) < 0.02: normal = face
		vertices.append(point)
		normals.append(normal)
		colors.append(_land_color(point,normal))

func _land_color(p: Vector3, normal: Vector3) -> Color:
	var variation: float = _detail.get_noise_2d(p.x * 1.6, p.z * 1.6) * 0.08
	var col: Color
	match region_index:
		0:
			if p.y < 9.0:
				col = Color("b9b094")
			elif p.y > 205.0 or normal.y < 0.79:
				col = Color("697063")
			else:
				col = Color("516b48").lerp(Color("7c8260"), clampf(p.y / 250.0, 0.0, 1.0))
		1:
			if p.y > 700.0:
				col = Color("e6edf1")
			elif normal.y < 0.76:
				col = Color("849099")
			elif p.y > 380.0:
				col = Color("b5c2bd")
			else:
				col = Color("688f65")
		3:
			col=Color("586a49") if p.y>2 else Color("94876c")
		4:
			col=Color("344e38").lerp(Color("6d7656"),clampf(p.y/600.0,0,1))
			if p.y<7:col=Color("8a8570")
		_:
			if p.y > 415.0:
				col = Color("b9764c")
			elif normal.y < 0.9:
				col = Color("b7845b")
			else:
				col = Color("d5b57c")
	return Color(clampf(col.r + variation, 0, 1), clampf(col.g + variation, 0, 1), clampf(col.b + variation, 0, 1))

func _material(key: String, color: Color, emission: float = 0.0) -> StandardMaterial3D:
	if _materials.has(key):
		return _materials[key]
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	# Keep the same encoded color convention as aircraft and imported albedo.
	# Actual-Main swatches verify these paths agree without manual conversion.
	material.roughness = 0.9
	material.metallic_specular = 0.2
	if key in ["Runway asphalt","Runway shoulders","Apron","Taxiway","Gravel runway","Gravel shoulders"]:
		material.albedo_texture = load("res://assets/materials/asphalt.png" if key == "Runway asphalt" else "res://assets/materials/concrete.png")
		material.uv1_triplanar = true
		material.uv1_world_triplanar = true
		material.uv1_scale = Vector3.ONE * (0.15 if key == "Runway asphalt" else 0.09)
		if key == "Runway asphalt":
			material.albedo_texture = load("res://assets/cc0/polyhaven/asphalt_02_diff_1k.jpg")
			material.normal_enabled = true
			material.normal_texture = load("res://assets/cc0/polyhaven/asphalt_02_nor_gl_1k.jpg")
			material.normal_scale = 0.28
			material.roughness_texture = load("res://assets/cc0/polyhaven/asphalt_02_rough_1k.jpg")
			material.roughness = 0.95
			material.albedo_color = Color(0.62,0.62,0.62)
			material.uv1_scale = Vector3.ONE/3.0
	elif key in ["Hangar metal roofs","Hangar doors","Terminal roof","Village roofs"]:
		material.albedo_texture = load("res://assets/materials/powder_coat.png")
		material.uv1_triplanar = true
		material.uv1_world_triplanar = true
		material.uv1_scale = Vector3.ONE*0.8
		material.metallic = 0.24
		material.roughness = 0.66
	elif key in ["Terminal warm walls","Control tower","Hangar walls","Village plaster","Village foundation"]:
		material.albedo_texture = load("res://assets/materials/concrete.png")
		material.uv1_triplanar = true
		material.uv1_world_triplanar = true
		material.uv1_scale = Vector3.ONE * 0.24
		material.roughness = 0.98
	elif key in ["Tower glass","Terminal glazing","Village windows","City glazed floors","City ring glazing","Hospital glazing"]:
		material.metallic = 0.22
		material.roughness = 0.29
	if emission > 0:
		material.emission_enabled = true
		material.emission = color
		material.emission_energy_multiplier = emission
	_materials[key] = material
	return material

# All box-shaped airport details share a handful of MultiMesh batches.
func _box(key: String, size: Vector3, position: Vector3, color: Color, rotation_y: float = 0.0, emission: float = 0.0) -> void:
	if key in ["Runway edge stripes","Threshold bars","Touchdown bars","Centerline dashes"]:return # Exact paint now shares runway depth.
	if not _box_batches.has(key):
		_box_batches[key] = {"material": _material(key, color, emission), "transforms": []}
	var transform := Transform3D((Basis(Vector3.UP, rotation_y) * Basis.from_scale(size)), position)
	_box_batches[key].transforms.append(transform)
	if _collidable_key(key):_register_obstacle(_obstacle_key(key,position),"structure",size,position,rotation_y,"concrete")

func _airport_box(a: Dictionary, key: String, size: Vector3, local: Vector3, color: Color, emission: float = 0.0) -> void:
	# Rendered pavement follows the existing physics support datum. Tiny offsets avoid z-fighting.
	if key in ["Runway asphalt","Gravel runway","Apron","Taxiway"]:local.y=.012-size.y*.5
	elif key in ["Runway shoulders","Gravel shoulders"]:local.y=.008-size.y*.5
	elif key in ["Runway edge stripes","Threshold bars","Touchdown bars","Centerline dashes","Apron yellow lines","Hold short amber","Taxi centerline amber","Apron expansion joints","Rubber deposits"]:size.y=.002;local.y=.016
	_box(key, size, _airport_point(a, local), color, float(a.heading), emission)

func _shape(key: String, mesh: Mesh, size: Vector3, position: Vector3, color: Color, heading: float = 0.0) -> void:
	if not _box_batches.has(key):
		_box_batches[key] = {"material": _material(key, color), "mesh": mesh, "transforms": []}
	_box_batches[key].transforms.append(Transform3D(Basis(Vector3.UP, heading) * Basis.from_scale(size), position))
	if _collidable_key(key):_register_obstacle(_obstacle_key(key,position),"structure",mesh.get_aabb().size*size,position,heading,"concrete")

func _pitched_roof(key: String, size: Vector3, position: Vector3, color: Color, heading: float) -> void:
	var mesh: Mesh
	if _box_batches.has(key):
		mesh = _box_batches[key].mesh
	else:
		# A closed triangular prism, with the ridge along X and real overhanging
		# eaves. Shared by all roofs in this material batch, not per-house nodes.
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		st.set_smooth_group(-1)
		var a := Vector3(-0.5,-0.5,-0.5)
		var b := Vector3(0.5,-0.5,-0.5)
		var c := Vector3(-0.5,-0.5,0.5)
		var d := Vector3(0.5,-0.5,0.5)
		var e := Vector3(-0.5,0.5,0)
		var f := Vector3(0.5,0.5,0)
		# Godot front faces use clockwise winding, consistent with PlaneMesh.
		for face in [[a,b,e],[e,b,f],[e,f,c],[c,f,d],[a,e,c],[b,d,f],[a,c,b],[b,c,d]]:
			for vertex in face: st.add_vertex(vertex)
		st.generate_normals()
		mesh = st.commit()
	_shape(key,mesh,size,position,color,heading)

func _airport_column(a: Dictionary, key: String, radius: float, height: float, local: Vector3, color: Color, taper: float = 1.0, segments: int = 8) -> void:
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.5 * taper
	mesh.bottom_radius = 0.5
	mesh.height = 1.0
	mesh.radial_segments = segments
	_shape(key,mesh,Vector3(radius*2.0,height,radius*2.0),_airport_point(a,local),color,float(a.heading))

func _flush_boxes() -> void:
	for key: String in _box_batches:
		var batch: Dictionary = _box_batches[key]
		var mesh: Mesh
		if batch.has("mesh"):
			mesh = batch.mesh
		else:
			var box_mesh := BoxMesh.new()
			box_mesh.size = Vector3.ONE
			mesh = box_mesh
		if key in ["Runway asphalt","Taxiway","Apron"]:
			batch.material=AirportDetail.pavement(key=="Apron")
		mesh.surface_set_material(0, batch.material)
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = mesh
		mm.use_custom_data = key=="Runway asphalt"
		mm.instance_count = batch.transforms.size()
		for i: int in range(mm.instance_count):
			mm.set_instance_transform(i, batch.transforms[i])
			if key=="Runway asphalt":mm.set_instance_custom_data(i,Color(batch.transforms[i].basis.x.length(),batch.transforms[i].basis.z.length(),1,0))
		var instance := MultiMeshInstance3D.new()
		instance.name = key
		instance.multimesh = mm
		add_child(instance)
	_box_batches.clear()

func _build_airport(index: int) -> void:
	var a: Dictionary = airports[index]
	var length: float = a.length
	var width: float = a.width
	var dark := Color("303438")
	var white := Color("dbdedb")
	var asphalt := Color("777975")
	var sealed:bool=str(a.get("surface","asphalt"))!="gravel"
	# Non-overlapping pavement topology avoids depth fighting at distance.
	for side:float in [-1.0,1.0]:
		_airport_box(a,"Runway shoulders" if sealed else "Gravel shoulders",Vector3(7,.16,length+14),Vector3(side*(width*.5+3.5),.08,0),asphalt if sealed else Color("837455"))
		_airport_box(a,"Runway shoulders" if sealed else "Gravel shoulders",Vector3(width,.16,7),Vector3(0,.08,side*(length*.5+3.5)),asphalt if sealed else Color("837455"))
	_airport_box(a, "Runway asphalt" if sealed else "Gravel runway", Vector3(width, 0.18, length), Vector3(0, 0.17, 0), dark if sealed else Color("8d7d60"))
	_airport_box(a, "Apron", Vector3(150, 0.2, 320), Vector3(120, 0.13, 30), asphalt)
	_airport_box(a, "Taxiway", Vector3(45-width*.5, 0.2, 21), Vector3((45+width*.5)*.5, 0.15, 120), asphalt)
	_airport_box(a, "Taxiway", Vector3(45-width*.5, 0.2, 21), Vector3((45+width*.5)*.5, 0.15, -120), asphalt)
	if sealed:
		for side: float in [-1.0, 1.0]:
			_airport_box(a, "Runway edge stripes", Vector3(0.8, 0.035, length - 22.0), Vector3(side * (width * 0.5 - 2.0), 0.282, 0), white)
			for j: int in range(6):
				_airport_box(a, "Threshold bars", Vector3(3.0, 0.04, 26.0), Vector3((j - 2.5) * 6.0, 0.29, side * (length * 0.5 - 33.0)), white)
			for z: float in [-length * 0.5 + 145.0, length * 0.5 - 145.0]:
				_airport_box(a, "Touchdown bars", Vector3(5.0, 0.04, 36.0), Vector3(side * 13.0, 0.295, z), white)
		for j: int in range(int(length / 56.0) - 2):
			_airport_box(a, "Centerline dashes", Vector3(1.1, 0.04, 25), Vector3(0, 0.29, -length * 0.5 + 84.0 + j * 56.0), white)
	else:
		for side in [-1.0,1.0]:
			for j in range(int(length/80)+1):
				_airport_box(a,"Gravel runway marker boards",Vector3(0.35,0.65,1.4),Vector3(side*(width*0.5+1.5),0.5,-length*0.5+j*80),Color("d5cdb2"))
	for j: int in range(int(length / 65.0) + 1):
		for side: float in [-1.0, 1.0]:
			_airport_box(a, "Runway edge lamps", Vector3(0.42, 0.30, 0.42), Vector3(side * (width * 0.5 + 3.0), 0.45, -length * 0.5 + j * 65.0), Color("fff6bf"), 1.6)
	for j: int in range(8):
		_airport_box(a, "Threshold green lamps", Vector3(0.42, 0.30, 0.42), Vector3((j - 3.5) * 6.0, 0.8, length * 0.5 + 4), Color("69edaa"), 1.4)
	for j: int in range(6):
		_airport_box(a, "Apron yellow lines", Vector3(60, 0.03, 0.6), Vector3(118, 0.27, -100 + j * 47), Color("ebc35e"))
	# Compact terminal, glazed control tower, and three curved-looking hangars.
	_airport_box(a, "Terminal warm walls", Vector3(70, 12, 32), Vector3(178, 6.15, 35), Color("b3ab91"))
	_pitched_roof("Terminal roof", Vector3(77, 5.0, 39), _airport_point(a,Vector3(178,14.5,35)), Color("765647"), float(a.heading))
	_airport_box(a, "Terminal glazing", Vector3(0.5, 6, 26), Vector3(142.6, 7.6, 35), Color("354f59"))
	_airport_column(a, "Control tower", 6.4, 27, Vector3(172,13.5,88), Color("aaa897"), 0.79)
	_airport_column(a, "Tower glass", 11.4, 7.5, Vector3(172,29.0,88), Color("304e58"), 1.08)
	_airport_column(a, "Tower roof", 13.2, 1.0, Vector3(172,33.3,88), Color("485253"), 0.95)
	_airport_column(a, "Tower cab sill", 12.2, 0.8, Vector3(172,25.5,88), Color("666e68"))
	_airport_box(a, "Tower beacon", Vector3(1.5, 2.5, 1.5), Vector3(172, 35.5, 88), Color("f08d65"), 1.0)
	for j: int in range(3):
		var zz: float = -95.0 - j * 59.0
		_airport_box(a, "Hangar walls", Vector3(46, 14, 39), Vector3(172, 7.0, zz), Color("939b95"))
		_pitched_roof("Hangar metal roofs", Vector3(50,5.5,43), _airport_point(a,Vector3(172,16.75,zz)), Color("596971"), float(a.heading))
		# Door leaves, gable louvres and roof seams are Blender-authored shared detail.
	# A ground-level runway number; floating label remains legible on approach.
	var number := Label3D.new()
	number.name = "Runway number"
	number.visible = sealed
	number.text = "%02d" % (36 if index == 0 else (4 if float(a.heading) > 0 else 32))
	number.font_size = 96
	number.pixel_size = 0.19
	number.modulate = white
	number.outline_size = 0
	number.shaded = true
	number.position = _airport_point(a, Vector3(0, 0.020, length * 0.5 - 90))
	number.rotation = Vector3(-PI * 0.5, float(a.heading), 0)
	add_child(number)
	var label := Label3D.new()
	label.name = str(a.name) + " approach label"
	label.text = str(a.code) + "  ·  " + str(a.name)
	label.font_size = 48
	label.pixel_size = 0.44
	label.modulate = Color("e5fcf4")
	label.outline_modulate = Color("20323f")
	label.outline_size = 8
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.position = _airport_point(a, Vector3(0, 98, -length * 0.5 - 85))
	label.visible = false # Navigation uses the actual cockpit course display; keep scenery free of floating titles.
	label.visibility_range_end = 7600.0
	add_child(label)
	if region_index == 0 and index == 0: _build_pelican_details(a)
	_build_windsock(a)
	# Approach path is read through runway lights and actual instruments.
	# A few low houses beyond the apron make the airport read as a destination.
	for j: int in range(15):
		var lx: float = 270.0 + _rng.randf_range(0, 160)
		var lz: float = _rng.randf_range(-300, 300)
		var p: Vector3 = _airport_point(a, Vector3(lx, 0, lz))
		p.y = height_at(p.x, p.z)
		var s: Vector3 = Vector3(_rng.randf_range(11, 23), _rng.randf_range(6, 13), _rng.randf_range(13, 28))
		# Foundations bury into the hillside instead of hovering on its centre
		# sample. The scenery is decorative; terrain/contact heights are untouched.
		var foundation_low: float = p.y
		var foundation_high: float = p.y
		for dx in [-s.x*0.5,s.x*0.5]:
			for dz in [-s.z*0.5,s.z*0.5]:
				var corner: Vector3 = p + Basis(Vector3.UP,float(a.heading))*Vector3(dx,0,dz)
				foundation_low = minf(foundation_low,height_at(corner.x,corner.z))
				foundation_high = maxf(foundation_high,height_at(corner.x,corner.z))
		p.y = foundation_high
		var foundation_height: float = maxf(0.6,foundation_high-foundation_low+0.5)
		_box("Village foundation",Vector3(s.x+0.6,foundation_height,s.z+0.6),p+Vector3(0,-foundation_height*0.5,0),Color("74766a"),float(a.heading))
		_box("Village plaster", s, p + Vector3(0, s.y / 2, 0), Color("aaa38e"), float(a.heading))
		_pitched_roof("Village roofs", Vector3(s.x+2.0,3.5,s.z+2.0),p+Vector3(0,s.y+1.7,0),Color("785b4b"),float(a.heading))
		for offset in [-s.z*0.26,s.z*0.02,s.z*0.29]:
			var window: Vector3 = p+Basis(Vector3.UP,float(a.heading))*Vector3(-s.x*0.5-0.035,s.y*0.55,offset)
			_box("Village windows",Vector3(0.10,2.0,1.7),window,Color("364c51"),float(a.heading))

func _build_windsock(a: Dictionary) -> void:
	_airport_box(a, "Windsock poles", Vector3(0.5, 14, 0.5), Vector3(-52, 7, 210), Color("e6e0ce"))
	for j: int in range(5):
		_airport_box(a, "Windsock orange" if j % 2 == 0 else "Windsock cream", Vector3(2.4, 2.0 - j * 0.2, 2.0 - j * 0.2), Vector3(-51.0 + j * 2.2, 13.8 - j * 0.3, 210), Color("e97b42") if j % 2 == 0 else Color("f5e6bf"))

func _build_approach(a: Dictionary) -> void:
	var ring_material := StandardMaterial3D.new()
	ring_material.albedo_color = Color(0.4, 0.94, 0.82, 0.27)
	ring_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ring_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ring_material.no_depth_test = false
	for j: int in range(3):
		var gate := MeshInstance3D.new()
		gate.name = "Approach guide %d" % (j + 1)
		var ring := TorusMesh.new()
		ring.inner_radius = 52.0 + j * 12
		ring.outer_radius = 55.0 + j * 12
		ring.rings = 32
		ring.ring_segments = 4
		gate.mesh = ring
		gate.material_override = ring_material
		gate.position = _airport_point(a, Vector3(0, 102.0 + j * 100.0, float(a.length) * 0.5 + 500.0 + j * 530.0))
		gate.rotation = Vector3(PI * 0.5, float(a.heading), 0)
		gate.visibility_range_end = 6000.0
		add_child(gate)

func _away_from_airport(p: Vector3, margin: float = 110.0) -> bool:
	if region_index==3:
		if p.z>=-580 and p.z<=1120 and absf(p.x+1500)<35:return false
		if p.x>=-1530 and p.x<=1200 and absf(p.z+550)<35:return false
		if p.z>=970 and p.z<=2490 and absf(p.x-700)<35:return false
	for site: Dictionary in mission_sites:
		if Vector2(p.x-site.position.x,p.z-site.position.z).length()<float(site.clearance_radius_m):return false
	for a: Dictionary in airports:
		var local: Vector3 = _airport_local(p, a)
		if absf(local.x) < float(a.width) * 0.5 + margin and absf(local.z) < float(a.length) * 0.5 + 1900.0:
			return false
		if local.x > 40.0 and local.x < 470.0 and absf(local.z) < 420.0:
			return false
	return true

func _build_vegetation() -> void:
	var trunks: Array[Transform3D] = []
	var crowns: Array[Transform3D] = []
	var crown_colors: Array[Color] = []
	var rocks: Array[Transform3D] = []
	var rock_colors: Array[Color] = []
	var shrubs: Array[Transform3D] = []
	var shrub_colors: Array[Color] = []
	var forest_cells:Dictionary={}
	for i: int in range(54000 if region_index==4 else 4600):
		var near: Vector3 = airports[0].position
		var x: float = _rng.randf_range(-6500,6500) if i<2200 or region_index==4 else near.x+_rng.randf_range(-1600,1600)
		var z: float = _rng.randf_range(-6500,6500) if i<2200 or region_index==4 else near.z+_rng.randf_range(-1550,1350)
		if region_index==4:
			# Dense, coherent woodland belts follow both actual lake basins. A
			# 25 m occupancy grid bounds density; open areas remain at facilities.
			x=_rng.randf_range(-3900,4450);z=_rng.randf_range(-4300,3600)
			if i<40000:
				var lake:Vector4=Vector4(250,850,1450,1700) if i%2==0 else Vector4(1750,-1400,1450,1400)
				var angle:float=_rng.randf_range(0,TAU);var radius:float=sqrt(_rng.randf_range(1.13,2.0))
				x=lake.x+cos(angle)*lake.z*radius;z=lake.y+sin(angle)*lake.w*radius
			var shore_q:float=INF
			for lake:Vector4 in [Vector4(250,850,1450,1700),Vector4(1750,-1400,1450,1400)]:
				shore_q=minf(shore_q,pow((x-lake.x)/lake.z,2)+pow((z-lake.y)/lake.w,2))
			var woodland:float=_detail.get_noise_2d(x*0.37,z*0.37)
			if shore_q>3.6 and woodland<0.10:continue
			if shore_q>1.2 and shore_q<2.8 and woodland> -0.38:
				pass # near-shore canopy belt, except true water and safety clearings
			elif woodland< -0.08:continue
			var forest_cell:=Vector2i(floori(x/25.0),floori(z/25.0))
			if forest_cells.has(forest_cell):continue
			x=(forest_cell.x+0.5)*25.0+_rng.randf_range(-1.5,1.5)
			z=(forest_cell.y+0.5)*25.0+_rng.randf_range(-1.5,1.5)
			forest_cells[forest_cell]=true
		var h: float = _surface_height(x, z)
		var p := Vector3(x, h, z)
		if h < 9 or not _away_from_airport(p):
			continue
		if region_index == 2 or (h>1300 and region_index==1) or _rng.randf()<0.09:
			if rocks.size() < 170:
				var size: float = _rng.randf_range(7, 24)
				rocks.append(Transform3D((Basis(Vector3.UP, _rng.randf_range(0, TAU)) * Basis.from_scale(Vector3(size, size * _rng.randf_range(0.5, 1.7), size * 0.8))), p + Vector3(0, size * 0.3, 0)))
				rock_colors.append(Color("b58358") if region_index == 2 else Color("818c80"))
			continue
		if region_index == 0:
			var grove: float = _detail.get_noise_2d(x*0.70,z*0.70)
			var slope: float = Vector2(_surface_height(x+20,z)-_surface_height(x-20,z),_surface_height(x,z+20)-_surface_height(x,z-20)).length()/40.0
			if h > 220 or slope > 0.52: continue
			# Open meadow between irregular groves, with lower scrub at edges.
			# Re-use the same cutout canopy mesh; no transparent blended billboards.
			if grove < -0.035 or h > 165:
				if shrubs.size()<420 and _rng.randf()<0.65:
					var shrub_size: float = _rng.randf_range(2.8,6.3)
					shrubs.append(Transform3D(Basis(Vector3.UP,_rng.randf_range(0,TAU)).scaled(Vector3(shrub_size,shrub_size*0.7,shrub_size)),p+Vector3(0,shrub_size*0.3,0)))
					shrub_colors.append(Color("91a278").lerp(Color("b5b18b"),_rng.randf()))
				continue
			if crowns.size()>=1050: continue
		if region_index==3 and (x>400 and x<3400 and z>-1000 and z<3000):continue
		if region_index==4 and crowns.size()>=8000:continue
		var size: float = _rng.randf_range(1.15,1.85) if region_index==4 else _rng.randf_range(0.72, 1.65)
		trunks.append(Transform3D(Basis.IDENTITY.scaled(Vector3(1.0, 7, 1.0) * size), p + Vector3(0, 3.5 * size, 0)))
		var tree_size: Vector3 = Vector3(11, 22, 11) if region_index in [1,4] else Vector3(14, 12, 14)
		crowns.append(Transform3D((Basis(Vector3.UP, _rng.randf_range(0, TAU)) * Basis.from_scale(tree_size * size)), p + Vector3(0, (16.0 if region_index in [1,4] else 9.0) * size, 0)))
		crown_colors.append(Color("668069").lerp(Color("87956b"),_rng.randf()) if region_index in [1,4] else Color("8caa85").lerp(Color("c8c494"),_rng.randf()))
	var trunk_mesh := CylinderMesh.new()
	trunk_mesh.top_radius = 0.6
	trunk_mesh.bottom_radius = 0.7
	trunk_mesh.height = 1.0
	trunk_mesh.radial_segments = 5
	_instance_scenery("Tree trunks", trunk_mesh, trunks, [], Color("796c4b"))
	if region_index in [1,4]:
		var pine_builder:=SurfaceTool.new()
		pine_builder.begin(Mesh.PRIMITIVE_TRIANGLES)
		for layer in [[0.68,0.58,-0.21],[0.51,0.56,0.0],[0.32,0.50,0.25]]:
			var cone:=CylinderMesh.new();cone.top_radius=0;cone.bottom_radius=float(layer[0]);cone.height=float(layer[1]);cone.radial_segments=7
			pine_builder.append_from(cone,0,Transform3D(Basis.IDENTITY,Vector3(0,float(layer[2]),0)))
		_instance_scenery("Alpine pine canopies",pine_builder.commit(),crowns,crown_colors,Color.WHITE)
		if region_index==4:
			var far_pine:=CylinderMesh.new();far_pine.top_radius=0;far_pine.bottom_radius=0.59;far_pine.height=1.0;far_pine.radial_segments=5
			_instance_scenery("Distant pine canopies",far_pine,crowns,crown_colors,Color.WHITE)
	else:
		var crown := SurfaceTool.new()
		crown.begin(Mesh.PRIMITIVE_TRIANGLES)
		var card := QuadMesh.new()
		card.size = Vector2(1.3,1.15)
		for angle in [0.0,PI/3.0,PI*2.0/3.0]:
			crown.append_from(card,0,Transform3D(Basis(Vector3.UP,angle),Vector3.ZERO))
		var canopy_mesh: Mesh = crown.commit()
		_instance_scenery("Island broadleaf canopies",canopy_mesh,crowns,crown_colors,Color.WHITE)
		_instance_scenery("Coastal scrub",canopy_mesh.duplicate(),shrubs,shrub_colors,Color.WHITE)
	var rock := SphereMesh.new()
	rock.radius = 0.65
	rock.height = 1.0
	rock.radial_segments = 5
	rock.rings = 2
	_instance_scenery("Weathered boulders", rock, rocks, rock_colors, Color.WHITE)

func _instance_scenery(label: String, mesh: Mesh, transforms: Array[Transform3D], colors: Array[Color], base_color: Color) -> void:
	if transforms.is_empty():
		return
	var material := StandardMaterial3D.new()
	material.albedo_color = base_color
	material.vertex_color_use_as_albedo = not colors.is_empty()
	material.roughness = 1.0
	if label in ["Alpine pine canopies","Distant pine canopies"]:
		material.vertex_color_is_srgb=true
		material.albedo_color=Color(0.25,0.34,0.23)
		material.metallic_specular=0.0
	if label in ["Island broadleaf canopies","Coastal scrub"]:
		material.albedo_texture = load("res://assets/materials/broadleaf.png")
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		material.alpha_scissor_threshold = 0.45
		material.cull_mode = BaseMaterial3D.CULL_DISABLED
		material.backlight_enabled = false
		material.albedo_color = Color(0.68,0.72,0.60)
		material.metallic_specular = 0.0
	mesh.surface_set_material(0, material)
	if label == "Weathered boulders":
		material.albedo_color = Color(0.32,0.31,0.28)
		material.metallic_specular = 0.12
	if label == "High drifting cloud banks":
		var cloud_material := ShaderMaterial.new()
		cloud_material.shader = load("res://assets/shaders/cloud_volume.gdshader")
		mesh.surface_set_material(0,cloud_material)
	var chunks: Dictionary = {}
	var partition: bool = label in ["Island broadleaf canopies","Alpine pine canopies","Distant pine canopies","Tree trunks","Coastal scrub"]
	for i: int in range(transforms.size()):
		if label in ["Tree trunks","Weathered boulders"]:
			var tr: Transform3D = transforms[i]
			_register_obstacle(_obstacle_key(label,tr.origin),"tree" if label=="Tree trunks" else "rock",mesh.get_aabb().size*tr.basis.get_scale(),tr.origin,tr.basis.get_euler().y,"wood" if label=="Tree trunks" else "rock")
		if label=="Alpine pine canopies":
			var tr:Transform3D=transforms[i]
			_register_obstacle(_obstacle_key(label,tr.origin),"tree",mesh.get_aabb().size*tr.basis.get_scale(),tr.origin,tr.basis.orthonormalized().get_euler().y,"foliage")
		var cell: Vector2i = Vector2i(floori(transforms[i].origin.x/1200.0),floori(transforms[i].origin.z/1200.0)) if partition else Vector2i.ZERO
		if not chunks.has(cell): chunks[cell] = []
		chunks[cell].append(i)
	for cell in chunks:
		var indices: Array = chunks[cell]
		var chunk_origin:Vector3=Vector3(cell.x*1200.0+600.0,0,cell.y*1200.0+600.0) if partition else Vector3.ZERO
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = not colors.is_empty()
		mm.mesh = mesh
		mm.instance_count = indices.size()
		for j: int in range(indices.size()):
			var i: int = indices[j]
			var local_transform:Transform3D=transforms[i]
			local_transform.origin-=chunk_origin
			mm.set_instance_transform(j,local_transform)
			if not colors.is_empty(): mm.set_instance_color(j, colors[i])
		var instance := MultiMeshInstance3D.new()
		instance.name = label + (" %d,%d" % [cell.x,cell.y] if partition else "")
		instance.multimesh = mm
		instance.position=chunk_origin
		instance.visibility_range_end = 5500.0 if label=="Alpine pine canopies" else 3600.0 if partition else 7000.0
		if region_index==4:
			if label in ["Tree trunks","Alpine pine canopies"]:instance.visibility_range_end=2400.0
			if label=="Distant pine canopies":
				instance.visibility_range_begin=2400.0;instance.visibility_range_end=6900.0
				instance.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if label == "Coastal scrub": instance.visibility_range_end = 1900.0
		if label == "High drifting cloud banks":
			instance.visibility_range_end = 22000.0
			instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(instance)

func _build_landmarks() -> void:
	if region_index==3:
		_build_city()
		return
	if region_index==4:
		_build_forest_landmarks()
		return
	if region_index == 0:
		# Original little lighthouse at the northern end of the home island.
		var p := Vector3(-2660, 0, 380)
		p.y = height_at(p.x, p.z)
		_box("Lighthouse stone base", Vector3(23, 6, 23), p + Vector3(0, 3, 0), Color("b5b49a"))
		for j: int in range(5):
			_box("Lighthouse coral" if j % 2 else "Lighthouse ivory", Vector3(10, 6, 10), p + Vector3(0, 9 + j * 6, 0), Color("c87556") if j % 2 else Color("ede6c9"))
		_box("Lighthouse lantern", Vector3(12, 6, 12), p + Vector3(0, 39, 0), Color("fff1b6"), 0.0, 1.2)
		_box("Lighthouse cap", Vector3(15, 2, 15), p + Vector3(0, 43, 0), Color("435966"))
	elif region_index == 1:
		# Thin elevated viaduct glimpsed crossing the western valley.
		for j: int in range(15):
			var x: float = -3700 + j * 75
			var z: float = 250
			var ground: float = height_at(x, z)
			var top: float = maxf(580.0, ground + 36.0)
			_box("Viaduct piers", Vector3(11, top - ground, 15), Vector3(x, (ground + top) * 0.5, z), Color("acb7b2"))
			_box("Viaduct deck", Vector3(77, 5, 22), Vector3(x, top, z), Color("7e8c89"))
	else:
		# Solar farm panels on the quiet plateau adjacent to the home field.
		for x: int in range(8):
			for z: int in range(6):
				var p := Vector3(150 + x * 32, 0, 1550 + z * 24)
				p.y = height_at(p.x, p.z) + 4.0
				_box("Solar array supports", Vector3(1, 8, 1), p, Color("827d6a"))
				_box("Solar array blue glass", Vector3(23, 1.0, 15), p + Vector3(0, 4, 0), Color("426576"), -0.18)

func _build_clouds() -> void:
	# Morning sky texture is supplied by main's licensed HDR environment.
	# No duplicate ellipsoid cloud meshes or alpha overdraw are added here.
	pass

func _build_pelican_details(a: Dictionary) -> void:
	# Close-range authored airport forms, all cheap shared batches.
	for side in [-1.0,1.0]:
		# Actual touchdown rubber traces, deliberately subtle and irregular.
		for j in range(22):
			_airport_box(a,"Rubber deposits",Vector3(_rng.randf_range(0.12,0.33),0.009,_rng.randf_range(8,38)),Vector3(side*_rng.randf_range(2.2,5.2),0.312,float(a.length)*0.5-155-j*5.4),Color("24272a"))
		for j in range(8):
			_airport_box(a,"Approach light poles",Vector3(0.18,2.2,0.18),Vector3(side*7,1.1,float(a.length)*0.5+25+j*31),Color("84897e"))
			_airport_box(a,"Approach light heads",Vector3(0.7,0.18,0.36),Vector3(side*7,2.28,float(a.length)*0.5+25+j*31),Color("fff2cd"),0.9)
	# Poured concrete slab joints are world-metre shader detail.
	# Prior box door ribs and roof strips replaced by Blender-authored module.
	for j in range(8):
		_airport_box(a,"Terminal window mullions",Vector3(0.6,6.1,0.14),Vector3(142.28,7.6,22+j*3.7),Color("253e48"))
	_airport_box(a,"Terminal canopy",Vector3(8,0.5,35),Vector3(138.5,10.6,35),Color("aaa99d"))
	for j in range(5):
		_airport_box(a,"Terminal canopy supports",Vector3(0.35,10.5,0.35),Vector3(135,5.25,20+j*7.5),Color("7c8583"))
	for k in range(8):
		var angle: float = k*TAU/8.0
		_airport_box(a,"Tower mullions",Vector3(0.20,7.6,0.20),Vector3(172+sin(angle)*11.7,29,88+cos(angle)*11.7),Color("66716d"))
	_airport_column(a,"Tower catwalk",13.1,0.5,Vector3(172,24.9,88),Color("65716e"))
	# Taxiway hold-short bars, stop signs, and apron's thin parking guide.
	for z in [-120.0,120.0]:
		for offset in [-1.2,-0.6]:
			_airport_box(a,"Hold short amber",Vector3(0.20,0.002,17.5),Vector3(42+offset,0.016,z),Color("d7b35e"))
		for offset in [0.6,1.2]:
			for dash in 9:
				_airport_box(a,"Hold short amber",Vector3(0.20,0.002,1.0),Vector3(42+offset,0.016,z-8+dash*2),Color("d7b35e"))
		_airport_box(a,"Taxi centerline amber",Vector3(52,0.002,0.22),Vector3(73,0.016,z),Color("c7a448"))
	for j in range(12):
		_airport_box(a,"Fence posts",Vector3(0.16,2.0,0.16),Vector3(234,1.0,-235+j*36),Color("5b6868"))
		if j<11:
			for y in [0.6,1.7]: _airport_box(a,"Fence rails",Vector3(0.07,0.06,36),Vector3(234,y,-217+j*36),Color("718083"))

func _build_mission_sites() -> void:
	for original: Dictionary in region_spec.mission_sites:
		var site: Dictionary = original.duplicate(true)
		var p: Vector3 = site.position
		var size: Vector2 = site.size
		var mode: String = str(site.elevation_mode)
		var ground: float = _surface_height(p.x,p.z)
		if mode == "terrain":
			p.y=maxf(0.0,ground)
			if bool(site.landing_surface):
				for dx in [-size.x*0.5,0.0,size.x*0.5]:
					for dz in [-size.y*0.5,0.0,size.y*0.5]:
						var offset: Vector3=Basis(Vector3.UP,float(site.heading))*Vector3(dx,0,dz)
						p.y=maxf(p.y,_surface_height(p.x+offset.x,p.z+offset.z))
				p.y+=0.24 if site.kind=="remote_strip" else 2.0
		elif mode == "above_terrain":p.y=maxf(0.0,ground)+p.y
		site.position=p
		site.elevation_m=p.y
		mission_sites.append(site)
		if site.kind in ["supply_zone","search_area"]:_ground_zones.append(site)
		if bool(site.landing_surface):
			var surface: Dictionary=site.duplicate(true);surface["top"]=p.y
			_landing_surfaces.append(surface)
			var thickness: float=2.0 if site.kind=="remote_strip" else 1.2
			var deck_color:=Color("9b9b8d") if site.surface=="snow" else Color("515d5f")
			if site.kind=="remote_strip":deck_color=Color("927b55")
			_box("Landing decks "+str(site.surface),Vector3(size.x,thickness,size.y),p-Vector3(0,thickness*0.5,0),deck_color,float(site.heading))
			_register_obstacle(str(site.id)+"/deck","landing_surface",Vector3(size.x,thickness,size.y),p-Vector3(0,thickness*0.5,0),float(site.heading),"deck")
			if site.kind!="remote_strip":
				for dx in [-size.x*0.36,size.x*0.36]:
					for dz in [-size.y*0.36,size.y*0.36]:
						var foot:=p+Vector3(dx,0,dz)
						var bottom:float=maxf(-48.0,_surface_height(foot.x,foot.z))
						var leg:float=maxf(0.1,p.y-thickness-bottom)
						_box("Solid platform columns",Vector3(1.8,leg,1.8),Vector3(foot.x,bottom+leg*0.5,foot.z),Color("515d5b"))
				_paint_helipad(p,size,float(site.heading))
			else:
				for side in [-1.0,1.0]:
					var offset:Vector3=Basis(Vector3.UP,float(site.heading))*Vector3(0,0,side*(size.y*0.5-18))
					_box("Remote strip thresholds",Vector3(size.x-4,0.04,3.0),p+offset+Vector3(0,0.03,0),Color("d4d3ba"),float(site.heading))
				for j in range(9):
					var offset:Vector3=Basis(Vector3.UP,float(site.heading))*Vector3(0,0,-size.y*0.40+j*size.y*0.10)
					_box("Remote strip center marks",Vector3(0.65,0.04,12),p+offset+Vector3(0,0.035,0),Color("d4d3ba"),float(site.heading))
		match str(site.kind):
			"offshore_platform":
				var annex:Vector3=p+Vector3(size.x*0.42+6,0,-size.y*0.25)
				_box("Solid platform annex deck",Vector3(14,1,12),annex-Vector3(0,0.5,0),Color("626f70"))
				_box("Solid platform utility cabin",Vector3(8,5,7),annex+Vector3(0,2.0,0),Color("809090"))
				_box("Solid platform annex column",Vector3(2,p.y+40,2),Vector3(annex.x,(p.y-40)*0.5,annex.z),Color("515d5b"))
				_box("Solid platform mast",Vector3(0.65,16,0.65),p+Vector3(-size.x*0.48,8,-size.y*0.48),Color("c0a779"))
				_box("Platform mast beacon",Vector3(0.5,0.5,0.5),p+Vector3(-size.x*0.48,16.4,-size.y*0.48),Color("e99a69"),0,1.0)
			"hospital_roof":
				var h:float=p.y-maxf(0,ground)-1.2
				_box("Solid hospital block",Vector3(62,h,54),Vector3(p.x,p.y-h*0.5-1.2,p.z),Color("858f8d"))
				for floor_index in range(int(h/4.2)):
					_box("Hospital glazing",Vector3(62.2,1.7,54.2),Vector3(p.x,ground+3+floor_index*4.2,p.z),Color("355461"))
			"mountain_pad","ranger_pad":
				var hut:=p+Vector3(size.x*0.5+12,0,0);hut.y=height_at(hut.x,hut.z)
				_box("Solid mountain refuge",Vector3(15,8,12),hut+Vector3(0,4,0),Color("77776d") if region_index==1 else Color("665a43"))
				_pitched_roof("Refuge pitched roof",Vector3(17,4,14),hut+Vector3(0,9.8,0),Color("4d5f66"),0)
			"supply_zone":
				var clearing_builder:=SurfaceTool.new();clearing_builder.begin(Mesh.PRIMITIVE_TRIANGLES)
				clearing_builder.set_material(_material("Supply clearing surface",Color("797761")))
				_append_road(clearing_builder,p,size)
				var clearing_mesh:=MeshInstance3D.new();clearing_mesh.name=str(site.id)+" ground clearing";clearing_mesh.mesh=clearing_builder.commit();add_child(clearing_mesh)
				for j in range(4):
					_box("Solid supply crates",Vector3(2.5,2.0,2.4),p+Vector3(-size.x*0.3+j*4,1,size.y*0.3),Color("807451"))
			"search_area":
				_box("Rescue shelter walls",Vector3(6,2,4),p+Vector3(0,1,0),Color("8c664d"))
				_pitched_roof("Rescue shelter roof",Vector3(7,2.8,5),p+Vector3(0,3.3,0),Color("ae6940"),0)
				_box("Survivor torso",Vector3(0.5,1.1,0.3),p+Vector3(8,0.85,0),Color("b85838"))
				_box("Survivor head",Vector3(0.30,0.34,0.30),p+Vector3(8,1.60,0),Color("bd9e79"))
			"water_berth":
				for side in [-1.0,1.0]:
					for j in range(4):
						_box("Lake berth buoys",Vector3(0.9,1.3,0.9),p+Vector3(side*size.x*0.5,0.30,-size.y*0.4+j*size.y*0.27),Color("cc9861"))
				_box("Solid floating service dock",Vector3(9,1.2,24),p+Vector3(size.x*0.5+16,0.6,0),Color("726953"))
			"inspection":
				if site.id=="met_river_bridge":continue
				var base:=Vector3(p.x,maxf(0,ground),p.z)
				_box("Solid observation mast",Vector3(1.3,26,1.3),base+Vector3(0,13,0),Color("737e7b"))
				_box("Solid observation platform",Vector3(9,1.1,9),base+Vector3(0,22,0),Color("646e6b"))
				_box("Solid observation cabin",Vector3(6,4.0,6),base+Vector3(0,24,0),Color("909384"))
				site.position=base+Vector3(0,26,0)
				site.elevation_m=site.position.y
			"route_gate":
				# Physical survey posts sit on terrain; the flight route is metadata,
				# not a floating hoop or a fabricated successful mission event.
				for side in [-1.0,1.0]:
					var post:=Vector3(p.x+side*size.x*0.5,0,p.z);post.y=height_at(post.x,post.z)
					_box("Solid canyon survey posts",Vector3(0.6,9,0.6),post+Vector3(0,4.5,0),Color("b69b62"))

func _register_bridge_deck(id:String,size:Vector3,center:Vector3)->void:
	var top:float=center.y+size.y*0.5
	_landing_surfaces.append({"id":id,"position":Vector3(center.x,top,center.z),"size":Vector2(size.x,size.z),"heading":0.0,"top":top,"surface":"deck"})
	_register_obstacle(id,"landing_surface",size,center,0.0,"deck")

func _paint_helipad(p:Vector3,size:Vector2,heading:float)->void:
	var span:float=minf(size.x,size.y)*0.52
	for side in [-1.0,1.0]:
		var offset:=Basis(Vector3.UP,heading)*Vector3(side*span*0.26,0,0)
		_box("Helipad paint",Vector3(1.15,0.025,span),p+offset+Vector3(0,0.025,0),Color("d5ceaa"),heading)
	_box("Helipad paint",Vector3(span*0.58,0.025,1.15),p+Vector3(0,0.025,0),Color("d5ceaa"),heading)
	for side in [-1.0,1.0]:
		for dx in [-size.x*0.43,size.x*0.43]:
			_box("Pad edge lamps",Vector3(0.32,0.16,0.32),p+Vector3(dx,0.12,side*size.y*0.43),Color("a7d6b1"),0,0.5)

func _urban_road_at(p:Vector3)->bool:
	if p.z>=-1150 and p.z<=1100:
		for ix in range(12):
			if absf(p.x-(595+ix*170))<=12.5:return true
	if p.x>=580 and p.x<=2540:
		for iz in range(13):
			if absf(p.z-(-1132.5+iz*185))<=12.5:return true
	if p.z>=-580 and p.z<=1100 and absf(p.x+1500)<=14:return true
	if p.x>=-1500 and p.x<=1200 and absf(p.z+550)<=14:return true
	if p.z>=1000 and p.z<=2490 and absf(p.x-700)<=14:return true
	return false

func _append_road(builder:SurfaceTool,center:Vector3,size:Vector2)->void:
	var a:=center+Vector3(-size.x*0.5,0,-size.y*0.5)
	var b:=center+Vector3(size.x*0.5,0,-size.y*0.5)
	var c:=center+Vector3(-size.x*0.5,0,size.y*0.5)
	var d:=center+Vector3(size.x*0.5,0,size.y*0.5)
	for vertex in [a,b,c,b,d,c]:
		vertex.y=terrain_height_at(vertex.x,vertex.z)+0.15
		builder.set_normal(Vector3.UP);builder.add_vertex(vertex)

func _build_city() -> void:
	# A deliberately authored compact plan: mixed street blocks, a slender core,
	# industrial riverfront and a continuous airport/bridge/port road connection.
	for ix in range(11):
		for iz in range(12):
			var p:=Vector3(680+ix*170,0,-1040+iz*185)
			p.y=height_at(p.x,p.z)
			if water_at(p) or not _away_from_airport(p,260):continue
			var near_facility:=false
			for site:Dictionary in mission_sites:
				if site.landing_surface and Vector2(p.x-site.position.x,p.z-site.position.z).length()<float(site.clearance_radius_m)+95:near_facility=true
			if near_facility:continue
			var core:float=1.0-clampf(Vector2(p.x-1580,p.z-280).length()/1350.0,0,1)
			var h:float=18.0+_rng.randf_range(10,35)+core*core*_rng.randf_range(70,180)
			var sx:float=_rng.randf_range(90,130);var sz:float=_rng.randf_range(90,135)
			var style:int=(ix*3+iz)%5
			var stone:Color=[Color("727e80"),Color("8d8a78"),Color("697b83")][(ix+iz)%3]
			if style==0:
				# Lower commercial buildings with service roofs and loading court.
				h=minf(h,32.0)
				_box("Solid city commercial",Vector3(sx,h,sz),p+Vector3(0,h*0.5,0),stone)
				for j in range(3):_box("Solid rooftop services",Vector3(11,3.0,8),p+Vector3(-sx*0.27+j*sx*0.25,h+1.5,0),Color("53636a"))
			elif style==1:
				# An L-shaped slab: lower courtyard wing and taller narrow block.
				_box("Solid city slab towers",Vector3(sx*0.45,h,sz),p+Vector3(-sx*0.27,h*0.5,0),stone)
				_box("Solid city courtyard wings",Vector3(sx,h*0.42,sz*0.36),p+Vector3(0,h*0.21,sz*0.31),Color("8c8e81"))
				for j in range(2,int(h/5),2):_box("City glazed floors",Vector3(sx*0.45+0.12,1.6,sz+0.12),p+Vector3(-sx*0.27,j*5,0),Color("3f5860"))
			elif style==2:
				# Podium, three setback levels and a narrow roof plant room.
				_box("Solid city tower podium",Vector3(sx,13,sz),p+Vector3(0,6.5,0),stone)
				for tier in range(3):
					var width:float=(0.70-tier*0.12)
					_box("Solid city stepped towers",Vector3(sx*width,h*0.34,sz*width),p+Vector3(0,13+h*(tier*0.34+0.17),0),Color("6c8189"))
				_box("Solid rooftop service cores",Vector3(13,7,13),p+Vector3(0,17+h*1.02,0),Color("485c65"))
			elif style==3:
				# Faceted cylindrical office tower, sharing one scaled mesh batch.
				var cylinder:=CylinderMesh.new();cylinder.top_radius=0.46;cylinder.bottom_radius=0.5;cylinder.height=1.0;cylinder.radial_segments=12
				_shape("Solid city round towers",cylinder,Vector3(sx*0.75,h,sz*0.75),p+Vector3(0,h*0.5,0),Color("617b85"))
				var ring:=CylinderMesh.new();ring.top_radius=0.5;ring.bottom_radius=0.5;ring.height=1;ring.radial_segments=12
				for j in range(2,int(h/6),2):
					var taper:float=1.0-float(j*6)/h*0.08
					_shape("City ring glazing",ring,Vector3(sx*0.75*taper+0.14,1.1,sz*0.75*taper+0.14),p+Vector3(0,j*6,0),Color("345462"))
			else:
				# Brick courtyard block with two unequal pitched roof wings.
				h=minf(h,48.0)
				_box("Solid city brick blocks",Vector3(sx,h,sz*0.62),p+Vector3(0,h*0.5,-sz*0.18),Color("8c7968"))
				_box("Solid city brick annex",Vector3(sx*0.4,h*0.65,sz),p+Vector3(sx*0.30,h*0.325,0),Color("897a65"))
				_pitched_roof("City pitched roof",Vector3(sx+2,4,sz*0.62+2),p+Vector3(0,h+2,-sz*0.18),Color("4b5e65"),0)
	# Actual-width, terrain-following asphalt quads with joined intersections.
	var roads:=SurfaceTool.new();roads.begin(Mesh.PRIMITIVE_TRIANGLES)
	roads.set_material(_material("Metropolitan roads",Color("414b4d")))
	for ix in range(12):
		for iz in range(41):
			var p:=Vector3(595+ix*170,0,-1132.5+iz*55)
			if not water_at(p) and _away_from_airport(p,70):_append_road(roads,p,Vector2(25,56))
	for iz in range(13):
		for ix in range(36):
			var p:=Vector3(595+ix*55,0,-1132.5+iz*185)
			if not water_at(p) and _away_from_airport(p,70):_append_road(roads,p,Vector2(56,25))
	for z in range(-550,1101,50):_append_road(roads,Vector3(-1500,0,z),Vector2(28,51))
	for x in range(-1500,1201,50):
		if x< -310 or x>510:_append_road(roads,Vector3(x,0,-550),Vector2(51,28))
	for z in range(1000,2451,50):_append_road(roads,Vector3(700,0,z),Vector2(28,51))
	var road_instance:=MeshInstance3D.new();road_instance.name="Metropolitan asphalt road network";road_instance.mesh=roads.commit();road_instance.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF;add_child(road_instance)
	# Bridge piers, coherent graded banks, barriers and harbour industry.
	var bridge_z:float=-550
	_box("Solid river bridge deck",Vector3(820,4,28),Vector3(100,42,bridge_z),Color("7c8582"))
	_register_bridge_deck("met_bridge_deck",Vector3(820,4,28),Vector3(100,42,bridge_z))
	for j in range(9):
		var x:float=-260+j*90;var ground:float=_surface_height(x,bridge_z);var h:float=maxf(0.1,40-ground)
		_box("Solid river bridge piers",Vector3(7,h,10),Vector3(x,ground+h*0.5,bridge_z),Color("878f86"))
	for side in [-1.0,1.0]:_box("Bridge side rails",Vector3(820,1.1,0.25),Vector3(100,44.4,bridge_z+side*13.5),Color("566664"))
	for j in range(5):
		var p:=Vector3(1020+j%2*220,0,1360+j*175);p.y=height_at(p.x,p.z)
		_box("Solid riverside warehouses",Vector3(130,18,85),p+Vector3(0,9,0),Color("7a827d"))
		_pitched_roof("Warehouse pitched roof",Vector3(136,7,91),p+Vector3(0,21.5,0),Color("51666e"),0)
	var port:Dictionary=get_mission_site("met_port_apron")
	if not port.is_empty():
		var p:Vector3=port.position
		for j in range(3):
			var c:=p+Vector3(-70,0,-60+j*65)
			_box("Solid port crane legs",Vector3(3,38,3),c+Vector3(0,19,0),Color("9d8f56"))
			_box("Solid port crane beams",Vector3(90,3,3),c+Vector3(-25,38,0),Color("9d8f56"))
			_box("Port crane cables",Vector3(0.2,25,0.2),c+Vector3(-60,24,0),Color("394a50"))
		for x in range(4):
			for z in range(5):_box("Solid cargo containers",Vector3(11.8,2.6,2.5),p+Vector3(25+x*14,1.3,-38+z*8),Color("677f7d"))

func _build_forest_landmarks() -> void:
	# Timber service bridge across the lake channel; actual supports and deck.
	var z:float=-300
	var x:float=750-z*0.36
	_box("Solid lake service bridge",Vector3(410,1.8,12),Vector3(x,7,z),Color("6c6751"))
	_register_bridge_deck("evg_bridge_deck",Vector3(410,1.8,12),Vector3(x,7,z))
	for j in range(9):
		var xx:float=x-180+j*45
		var bottom:float=_surface_height(xx,z)
		var h:float=maxf(0.5,6.1-bottom)
		_box("Solid timber bridge piles",Vector3(1.2,h,1.2),Vector3(xx,bottom+h*0.5,z),Color("5d6049"))
	# Clearly identifiable lumber yard near Pine Reach, with a true gravel strip.
	var a:Dictionary=airports[2]
	for j in range(8):
		var p:Vector3=_airport_point(a,Vector3(210,0,-120+j*25));p.y=height_at(p.x,p.z)
		_box("Solid lumber stacks",Vector3(17,2.3,6),p+Vector3(0,1.15,0),Color("816c45"),float(a.heading))
