extends Node3D

const PlayerControllerScript: GDScript = preload("res://Gameplay/Player/PlayerController.gd")
const DEM_MAP_PATH: String = "res://City/Hybrid_DEM_Mesh.glb"
const DEM_MAP_SCALE: float = 0.1
const DEM_MAP_MIN_ELEVATION: float = 361.9153747558594
const PREFERRED_MAP_PATHS: Array[String] = [
	"res://City/Exports/bokhtar_full_osm_visual_complete_v6_godot48.glb",
	DEM_MAP_PATH,
	"res://City/Buildings/BokhtarMap.tscn",
	"res://City/BokhtarMap.tscn",
	"res://Models/BokhtarMap.glb",
	"res://Models/BokhtarMap.gltf",
]
const VehicleControllerScript: GDScript = preload("res://Gameplay/Vehicles/VehicleController.gd")
const PoliceCarScript: GDScript = preload("res://Gameplay/Police/PoliceCar.gd")
const MissionManagerScript: GDScript = preload("res://Gameplay/Missions/MissionManager.gd")
const DayNightCycleScript: GDScript = preload("res://City/DayNightCycle.gd")
const ShopManagerScript: GDScript = preload("res://Gameplay/Economy/ShopManager.gd")
const PedestrianScript: GDScript = preload("res://Gameplay/Pedestrians/Pedestrian.gd")
const EnemyScript: GDScript = preload("res://Gameplay/Enemies/Enemy.gd")
const TrafficLightScript: GDScript = preload("res://Gameplay/Traffic/TrafficLight.gd")
const OnlineManagerScript: GDScript = preload("res://Gameplay/Online/OnlineManager.gd")
const DushanbeBuildingScript: GDScript = preload("res://City/Buildings/DushanbeBuilding.gd")
const RoadDecoratorScript: GDScript = preload("res://City/Roads/RoadDecorator.gd")
const DiscoClubScript: GDScript = preload("res://City/DiscoClub.gd")
const TravelCountryScript: GDScript = preload("res://City/TravelCountry.gd")
const PassportSystemScript: GDScript = preload("res://City/PassportSystem.gd")
const LivingCityScript: GDScript = preload("res://City/LivingCity.gd")
const RealGlbScript: GDScript = preload("res://City/RealGlb.gd")
const BrickellCityScript: GDScript = preload("res://City/BrickellCity.gd")
const TowersStreetScript: GDScript = preload("res://City/TowersStreet.gd")
const ApartmentDistrictScript: GDScript = preload("res://City/ApartmentDistrict.gd")
const CameraRigScript: GDScript = preload("res://Gameplay/Camera/CameraRig.gd")
const VEHICLE_MODELS: Array[String] = [
	"res://Gameplay/Vehicles/realistic-modern-car.glb",
	"res://Gameplay/Vehicles/red-sports-car.glb",
	"res://Gameplay/Vehicles/black-sports-car.glb",
	"res://Gameplay/Vehicles/gullwing-door-supercar.glb",
	"res://Gameplay/Vehicles/gt-race-car.glb",
	"res://Gameplay/Vehicles/2025_kuhl_racing_a90_gr_supra_spec-d.glb",
]

@export var player_spawn: Vector3 = Vector3(0.0, 1.0, 8.0)
@export var map_scene_path: String = ""
@export var test_floor_enabled: bool = true
@export var test_floor_size: float = 40.0

# Ячейкаҳои роҳи ҳақиқӣ (8 м) барои миникарта: дар сканкунии чароғҳо пур мешавад
var minimap_roads: Array[Vector2] = []
var glb_building_positions: Array[Vector3] = [] # GLB ҷойи қуттиҳоро мегирад
var _ref_mat_cache: Dictionary = {}

# МУСТАҚИМ КОПӢ аз ref_city.glb-и Geniye: материали худи mesh-и GLB
# (Road=Asphalt, Sidewalks=Paving, Lane_lines=Road paint, Curbs=Details)
# бо текстура ва ранги аслиаш — аз нав сохта намешавад, ранг иваз не.
func _ref_material(node_name: String, tile_m: float) -> Material:
	if _ref_mat_cache.has(node_name):
		return _ref_mat_cache[node_name]
	var result: Material = null
	if ResourceLoader.exists("res://City/ref_city.glb"):
		var packed: PackedScene = load("res://City/ref_city.glb")
		if packed != null:
			var template: Node = packed.instantiate()
			var src: MeshInstance3D = template.find_child(node_name, true, false) as MeshInstance3D
			if src != null and src.mesh != null and src.mesh.get_surface_count() > 0:
				var mat: Material = src.mesh.surface_get_material(0)
				if mat is BaseMaterial3D:
					var copy := (mat as BaseMaterial3D).duplicate() as BaseMaterial3D
					copy.uv1_triplanar = true
					copy.uv1_world_triplanar = true
					copy.uv1_scale = Vector3.ONE / tile_m
					copy.texture_repeat = 1
					copy.metallic = 0.0
					copy.metallic_specular = 0.25
					result = copy
			template.free()
	if result == null:
		result = _ground_material(_asphalt_texture(), 6.0, 0.92, 0.0, 0.25)
	_ref_mat_cache[node_name] = result
	print("REF_MATERIAL_COPY ", node_name)
	return result

func _ref_material_named(mat_name: String, tile_m: float) -> Material:
	var key: String = "mat:" + mat_name
	if _ref_mat_cache.has(key):
		return _ref_mat_cache[key]
	var result: Material = null
	if ResourceLoader.exists("res://City/ref_city.glb"):
		var packed: PackedScene = load("res://City/ref_city.glb")
		if packed != null:
			var template: Node = packed.instantiate()
			for node in template.find_children("*", "MeshInstance3D", true, false):
				var mi := node as MeshInstance3D
				if mi.mesh == null:
					continue
				for si in range(mi.mesh.get_surface_count()):
					var mat: Material = mi.mesh.surface_get_material(si)
					if mat is BaseMaterial3D and mat.resource_name == mat_name:
						var copy := (mat as BaseMaterial3D).duplicate() as BaseMaterial3D
						copy.uv1_triplanar = true
						copy.uv1_world_triplanar = true
						copy.uv1_scale = Vector3.ONE / tile_m
						copy.texture_repeat = 1
						copy.metallic = 0.0
						copy.metallic_specular = 0.3
						result = copy
						break
				if result != null:
					break
			template.free()
	if result == null:
		result = _ref_material("Road", 8.0)
	_ref_mat_cache[key] = result
	print("REF_MATERIAL_COPY ", mat_name)
	return result

func _ready() -> void:
	add_to_group("city_world")
	_create_lighting()
	var map_loaded: bool = _load_bokhtar_map()
	if map_loaded:
		await get_tree().physics_frame

	var spawn_position: Vector3 = player_spawn
	if map_loaded:
		spawn_position.y = _get_ground_height(spawn_position, spawn_position.y) + 1.0
	_create_player(spawn_position)
	_create_plaza(map_loaded)
	_create_ref_road_grid(map_loaded)
	# Дарахт танҳо GLB-и ref_city (_create_ref_street_copy), процедуралӣ не
	_create_traffic_lights(map_loaded)
	_create_ref_street_copy(map_loaded) # дарахт/чароғ/светофори худи GLB
	_create_street_lamps_and_markings(map_loaded)
	if map_loaded:
		var decor: Node3D = RoadDecoratorScript.new()
		add_child(decor)
		decor.call("decorate")
	_create_towers(map_loaded)
	_create_city_blocks_paving(map_loaded)
	_create_glb_buildings(map_loaded)
	_create_ref_downtown(map_loaded)
	# DISCO CLUB (фармони Geniye): дар қатори хиёбон, ҷойи як GLB
	var disco: Node3D = DiscoClubScript.new()
	add_child(disco)
	# Сафар ба дигар давлат: аэропорт Бохтар <-> Дубай (билет 500)
	var travel: Node3D = TravelCountryScript.new()
	add_child(travel)
	# Паспорт/ҳуҷҷат: идора, милитсия дар роҳ, ҳабсхона
	var passport: Node3D = PassportSystemScript.new()
	add_child(passport)
	# Шаҳри зинда: паррандаҳо, кабӯтарҳо, парчамҳо
	var living: Node3D = LivingCityScript.new()
	add_child(living)
	# GLB-ҳои реалии Geniye: палма, бинои сталинӣ, краб (айнан копӣ)
	var real_glb: Node3D = RealGlbScript.new()
	add_child(real_glb)
	# Brickell Miami-и Geniye: манораҳои GLB дар марказ ва Дубай
	var brickell: Node3D = BrickellCityScript.new()
	add_child(brickell)
	# 5 манораи GLB-и Geniye: як кӯчаи пурра подряд + Дубай
	var towers: Node3D = TowersStreetScript.new()
	add_child(towers)
	# 5 бинои истиқоматии GLB бо андозаи ҳақиқӣ, берун аз марказ дар канори роҳҳо
	if map_loaded:
		var apartments: Node3D = ApartmentDistrictScript.new()
		apartments.name = "ApartmentDistrict"
		add_child(apartments)
	# Биноҳои кӯҳна нобуд шуданд (фармони Geniye 2026-12-31):
	# қуттиҳои процедуралӣ (BoxCity) ва DushanbeBuilding дигар сохта
	# намешаванд — ҷойи онҳоро қаторҳои GLB-и Geniye мегиранд.
	_create_vehicles(map_loaded)
	_create_pedestrians(map_loaded)
	_create_enemies(map_loaded)
	var mission_manager: Node = MissionManagerScript.new()
	mission_manager.name = "MissionManager"
	add_child(mission_manager)
	var traffic_manager: TrafficManager = TrafficManager.new()
	traffic_manager.name = "TrafficManager"
	add_child(traffic_manager)
	var shop_manager: Node = ShopManagerScript.new()
	shop_manager.name = "ShopManager"
	add_child(shop_manager)
	# Онлайн бо ID / офлайн танҳо (фармони Geniye 2026-12-31)
	if OnlineManagerScript.my_id.is_empty():
		OnlineManagerScript.ensure_id(SaveManager.current_account)
	var online_manager: Node = OnlineManagerScript.new()
	add_child(online_manager)

	var player_node: PlayerController = get_node_or_null("Player") as PlayerController
	if player_node != null and SaveManager.has_save_file():
		SaveManager.load_game(player_node, mission_manager)
	if player_node != null:
		shop_manager.call("restore_owned_vehicles")

	if test_floor_enabled and not map_loaded:
		_create_test_floor()
	_scan_minimap_roads(map_loaded)
	call_deferred("_apply_pbr_materials")

# Миникарта: роҳҳоро баъди сохта шудани ҳама чиз (хиёбони марказӣ ҳам)
# скан мекунем, вагарна хиёбон дар харита дида намешавад.
func _scan_minimap_roads(map_loaded: bool) -> void:
	if not map_loaded:
		return
	for i in range(4):
		await get_tree().physics_frame
	var world: World3D = get_world_3d()
	minimap_roads.clear()
	for gx in range(-240, 241, 8):
		for gz in range(-240, 241, 8):
			if WorldUtil.is_road(world, Vector3(float(gx), 2.0, float(gz))):
				minimap_roads.append(Vector2(float(gx), float(gz)))
	print("MINIMAP_ROADS ", minimap_roads.size())

func _load_bokhtar_map() -> bool:
	var map_path: String = map_scene_path
	if map_path.is_empty():
		for candidate in PREFERRED_MAP_PATHS:
			if ResourceLoader.exists(candidate):
				map_path = candidate
				break

	if map_path.is_empty():
		return false

	var resource: Resource = load(map_path)
	if resource is PackedScene:
		var map_instance: Node = (resource as PackedScene).instantiate()
		map_instance.name = "BokhtarMap"
		if map_path == DEM_MAP_PATH:
			var terrain_root: Node3D = map_instance as Node3D
			if terrain_root == null:
				push_error("Bokhtar terrain scene root must be Node3D")
				map_instance.queue_free()
				return false
			terrain_root.rotation_degrees.x = -90.0
			terrain_root.scale = Vector3.ONE * DEM_MAP_SCALE
			terrain_root.position.y = -DEM_MAP_MIN_ELEVATION * DEM_MAP_SCALE
		# Коллизия барои ҳамаи харитаҳо, на танҳо DEM:
		# бе он бозигар ва мошин аз замин меафтанд.
		_add_terrain_collision(map_instance)
		_beautify_map(map_instance)
		add_child(map_instance)
		return true
	else:
		push_error("Unsupported Bokhtar map resource: " + map_path)
		return false

# Ранги роҳ/заминро ториктар мекунем, то сафед нашавад
func _is_old_map_building(mi: MeshInstance3D) -> bool:
	# Биноҳои кӯҳнаи харитаи OSM: девор, бом ва деталҳои онҳо.
	# Роҳ/тротуар/замин/дарахт/лавҳа ба ин гурӯҳ намедарояд.
	var n: Node = mi
	while n != null:
		if n.name in ["Buildings", "Roofs", "Buildings_LOD_Details"]:
			return true
		n = n.get_parent()
	return mi.name.begins_with("Buildings_") or mi.name.begins_with("Roofs_")

func _beautify_map(map_root: Node) -> void:
	var facade_cache: Dictionary = {}
	var grass_tex: Texture2D = null
	var old_removed: int = 0
	for node in map_root.find_children("*", "MeshInstance3D", true, false):
		var mi := node as MeshInstance3D
		if mi == null or mi.mesh == null:
			continue
		# «Биноҳои кӯҳнаро нобуд кун!» (Geniye 2026-12-31): биноҳои
		# пажмурдаи харита пинҳон + коллизияашон хомӯш, то ҷойи онҳоро
		# қаторҳои GLB гиранд ва девори ноаён дар роҳ намонад.
		if _is_old_map_building(mi):
			mi.visible = false
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			for body_node in mi.find_children("*", "StaticBody3D", true, false):
				var body := body_node as StaticBody3D
				body.collision_layer = 0
				body.collision_mask = 0
			old_removed += 1
			continue
		# Дарахтҳои чоркунҷаи харитаро пинҳон мекунем, ба ҷояшон дарахти реалистӣ мегузорем
		if mi.name.begins_with("Trees_") or mi.name.contains("Tree_Conifer") or mi.name.contains("Tree_Chinar"): # ҳама дарахти харита нест, танҳо палма
			mi.visible = false
			continue
		# Балкон ва соябони якҷояшудаи харита вайрон аст: плитаҳои дароз
		# мисли чӯб аз болои роҳ мегузаранд. Биноҳои худамон балкон ва
		# соябони худро доранд, инҳоро пинҳон мекунем.
		if mi.name.contains("Arch_Balcony") or mi.name.contains("Arch_Awning"):
			mi.visible = false
			continue
		var tint := Color.WHITE
		var glow: float = 0.0
		if mi.name.contains("Road_Asphalt"):
			tint = Color(0.15, 0.16, 0.18)
		elif mi.name.contains("Road_Gravel"):
			tint = Color(0.55, 0.48, 0.38)
		elif mi.name.contains("Sidewalk"):
			tint = Color(0.72, 0.72, 0.70)
		elif mi.name.contains("Plaza") or mi.name.contains("Square"):
			tint = Color(0.45, 0.42, 0.37)
		elif mi.name.contains("Pedestrian"):
			# Пиёдароҳ сабз нест — сангфарши хокистарӣ
			tint = Color(0.58, 0.57, 0.54)
		elif mi.name.contains("Ground") or mi.name.contains("Terrain") or mi.name.contains("Landuse") or mi.name.contains("Trees") or mi.name.contains("Park"):
			# Замин сабз (амри Geniye): алафи ҳақиқӣ, на қум
			tint = Color(0.99, 0.99, 0.99)
		elif mi.name.to_lower().begins_with("buildings_wall_glass"):
			# Номҳо хурданд (glass, на Glass) — пеш шиша ҳам ранги девор мегирифт
			tint = Color(0.42, 0.62, 0.80)
		elif mi.name.to_lower().begins_with("roofs_roof"):
			# Бом сафеди ҳамвор набошад: текстураашро торик мекунем
			tint = Color(0.46, 0.43, 0.41)
		elif mi.name.to_lower().begins_with("buildings_wall_plaster"):
			# Биноҳои марказии OSM: фасади ҳақиқӣ бо тиреза (triplanar, поён)
			tint = Color(0.99, 0.99, 0.99)
		elif mi.name.contains("Building"):
			var walls: Array[Color] = [Color(0.92, 0.85, 0.72), Color(0.88, 0.75, 0.62),
				Color(0.80, 0.82, 0.85), Color(0.90, 0.80, 0.78), Color(0.85, 0.88, 0.78)]
			tint = walls[abs(hash(mi.name)) % walls.size()]
		if tint == Color.WHITE:
			continue
		for s in range(mi.mesh.get_surface_count()):
			var mat := mi.get_surface_override_material(s)
			if mat == null:
				mat = mi.mesh.surface_get_material(s)
			if mat is BaseMaterial3D:
				var copy := (mat as BaseMaterial3D).duplicate() as BaseMaterial3D
				copy.albedo_color = tint
				if mi.name.contains("Ground") or mi.name.contains("Terrain") or mi.name.contains("Landuse") or mi.name.contains("Trees") or mi.name.contains("Park"):
					if grass_tex == null:
						grass_tex = _grass_texture()
					copy.albedo_texture = grass_tex
					copy.albedo_color = Color(0.72, 0.84, 0.68)
					copy.uv1_triplanar = true
					copy.uv1_world_triplanar = true
					copy.uv1_scale = Vector3(1.0 / 3.5, 1.0 / 3.5, 1.0 / 3.5)
					copy.texture_repeat = 1
					copy.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
					copy.roughness = 1.0
					copy.metallic = 0.0
					copy.metallic_specular = 0.2
				elif mi.name.contains("Road_Asphalt"):
					# Асфалти ҳақиқӣ: текстура + дурахши тар мисли акси намуна
					var am := _ref_material("Road", 8.0)
					copy = am
				elif mi.name.contains("Sidewalk") or mi.name.contains("Pedestrian"):
					# Тротуари плиткадор, сафеди ҳамвор не
					var sm := _ref_material("Sidewalks", 4.0)
					copy = sm
				elif mi.name.to_lower().begins_with("buildings_wall_plaster"):
					# Ҳамон фасади BoxCity, вале triplanar: тиреза ҳар 3 м, ошёна
					# ҳар 3 м, дар ҳама деворҳои марказ — бино дигар қуттии
					# ҳамвори сафед нест. Ранг аз худи бино гирифта мешавад.
					if not facade_cache.has(mi.name):
						var base: Color = (mat as BaseMaterial3D).albedo_color.lerp(Color(0.92, 0.88, 0.80), 0.48)
						var tex: Dictionary = _facade_textures(base, 4000 + abs(hash(mi.name)) % 9000)
						facade_cache[mi.name] = ImageTexture.create_from_image(tex["albedo"])
					copy.albedo_texture = facade_cache[mi.name]
					copy.albedo_color = Color.WHITE
					copy.uv1_triplanar = true
					copy.uv1_world_triplanar = true
					# Диагонал деворда triplanar чўзади — горизонтал зичроқ, ошёна 3.3 м
					copy.uv1_scale = Vector3(1.0 / 8.5, 1.0 / 13.2, 1.0 / 8.5)
					copy.texture_repeat = 1
					copy.roughness = 0.90
					copy.metallic = 0.0
				elif mi.name.to_lower().begins_with("buildings_wall_glass"):
					copy.metallic = 0.65
					copy.roughness = 0.16
				elif mi.name.to_lower().begins_with("roofs_roof"):
					# Металл осмонни акс этиб, бомни оқ қиларди
					copy.metallic = 0.05
					copy.roughness = 0.92
				if glow > 0.0:
					copy.emission_enabled = true
					copy.emission = tint
					copy.emission_energy_multiplier = glow
				mi.set_surface_override_material(s, copy)
	print("OLD_MAP_BUILDINGS_REMOVED meshes=", old_removed)

func _add_terrain_collision(map_root: Node) -> void:
	var mesh_nodes: Array[Node] = map_root.find_children("*", "MeshInstance3D", true, false)
	for node in mesh_nodes:
		var mesh_instance: MeshInstance3D = node as MeshInstance3D
		if mesh_instance == null or mesh_instance.mesh == null:
			continue
		if mesh_instance.get_parent() == null:
			continue
		# Об, шиша ва парчам коллизия надоранд
		var mesh_name: String = mesh_instance.name
		if mesh_name.contains("_Water") or mesh_name.contains("_Glass") or mesh_name.contains("Flag_"):
			continue
		# Mesh-и "-col" аз импорти glTF аллакай коллизия дорад — дубораи вазнин насоз
		if mesh_name.ends_with("-col") or mesh_name.contains("-col_") or mesh_name.contains("_col"):
			continue
		if mesh_instance.get_parent().get_node_or_null(mesh_name + "Collision") != null:
			continue

		var collision_body: StaticBody3D = StaticBody3D.new()
		collision_body.name = mesh_instance.name + "Collision"
		collision_body.transform = mesh_instance.transform
		mesh_instance.get_parent().add_child(collision_body)

		var collision: CollisionShape3D = CollisionShape3D.new()
		collision.shape = mesh_instance.mesh.create_trimesh_shape()
		if collision.shape == null:
			push_error("Could not create terrain collision for " + mesh_instance.name)
			collision_body.queue_free()
			continue
		collision_body.add_child(collision)

func _get_ground_height(position: Vector3, fallback_height: float) -> float:
	var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(
		Vector3(position.x, 6.0, position.z),
		Vector3(position.x, -10.0, position.z)
	)
	var hit: Dictionary = get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		return fallback_height
	var hit_position: Vector3 = hit.get("position", Vector3.ZERO)
	return hit_position.y

func _create_lighting() -> void:
	var world_environment: WorldEnvironment = WorldEnvironment.new()
	world_environment.name = "WorldEnvironment"
	var environment: Environment = Environment.new()
	# Осмони градиентӣ мисли GTA: кабуд дар боло, гарм дар уфуқ
	var sky_material := ProceduralSkyMaterial.new()
	sky_material.sky_top_color = Color(0.36, 0.63, 0.93) # мисли рендери GLB
	sky_material.sky_horizon_color = Color(0.58, 0.78, 0.95)
	sky_material.ground_bottom_color = Color(0.16, 0.30, 0.12)
	sky_material.ground_horizon_color = Color(0.58, 0.78, 0.95)
	sky_material.sun_angle_max = 22.0 # офтоби калонтар
	sky_material.sun_curve = 0.06
	sky_material.sky_curve = 0.12
	sky_material.ground_curve = 0.08
	var sky := Sky.new()
	sky.sky_material = sky_material
	environment.background_mode = Environment.BG_SKY
	environment.sky = sky
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color(0.78, 0.84, 0.90)
	environment.ambient_light_energy = 0.48
	# Акси осмон барои фасади шишагии оинагии манораҳо (мисли GTA V);
	# reflection probe нест — барои телефон сабук мемонад
	environment.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	environment.fog_enabled = true
	environment.fog_mode = Environment.FOG_MODE_DEPTH
	environment.fog_light_color = Color(0.62, 0.78, 0.93)
	environment.fog_depth_begin = 260.0
	environment.fog_depth_end = 850.0
	# Қадами 1-и рӯйхати Geniye (2027-01-01): рӯшноӣ/атмосфера мисли акси реали
	var ultra: bool = bool(MainMenu.get_setting("graphics_ultra", true))
	environment.tonemap_mode = Environment.TONE_MAPPER_ACES if ultra else Environment.TONE_MAPPER_LINEAR
	environment.tonemap_exposure = 0.72 if ultra else 1.0
	environment.tonemap_white = 1.0
	environment.adjustment_enabled = true
	environment.adjustment_brightness = 1.01 if ultra else 1.0
	environment.adjustment_contrast = 1.05 if ultra else 1.0
	environment.adjustment_saturation = 1.08 if ultra else 1.0
	environment.fog_sun_scatter = 0.25
	environment.fog_density = 0.0012
	# SSAO/SSR дар Mobile renderer дастгирӣ намешавад (танҳо Forward+);
	# дар ултра фаъол мемонад, дар телефон худкор гузашта мешавад — лаг нест
	environment.ssao_enabled = ultra
	environment.ssao_radius = 1.4
	environment.ssao_intensity = 1.3
	environment.ssao_power = 1.4
	environment.ssr_enabled = ultra
	environment.ssr_max_steps = 48
	environment.ssr_fade_in = 0.15
	environment.ssr_fade_out = 2.0
	environment.glow_enabled = ultra # bloom (амри Geniye)
	environment.glow_intensity = 0.35
	environment.glow_strength = 0.9
	environment.glow_bloom = 0.08
	environment.glow_hdr_threshold = 0.9
	world_environment.environment = environment
	add_child(world_environment)

	var sun: DirectionalLight3D = DirectionalLight3D.new()
	sun.name = "Sun"
	sun.rotation_degrees = Vector3(-42.0, -35.0, 0.0)
	sun.light_energy = 1.12
	sun.light_color = Color(1.0, 0.99, 0.96)
	sun.shadow_enabled = bool(MainMenu.get_setting("shadows", true))
	sun.directional_shadow_max_distance = 170.0
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	sun.shadow_blur = 1.3
	sun.light_angular_distance = 0.6
	sun.light_specular = 0.65
	add_child(sun)

	var day_night: DayNightCycle = DayNightCycleScript.new()
	day_night.name = "DayNightCycle"
	add_child(day_night)


# PBR: roughness/metalness/specular барои роҳ, бино, шиша, металл.
# Ранги GLB бетағйир мемонад — танҳо акси рӯшноӣ реали мешавад.
func _apply_pbr_materials() -> void:
	var seen: Dictionary = {}
	var count: int = 0
	for node in find_children("*", "MeshInstance3D", true, false):
		var mi := node as MeshInstance3D
		if mi.mesh == null:
			continue
		for i in range(mi.mesh.get_surface_count()):
			var mat: Material = mi.get_surface_override_material(i)
			if mat == null:
				mat = mi.mesh.surface_get_material(i)
			var sm := mat as StandardMaterial3D
			if sm == null or seen.has(sm.get_instance_id()):
				continue
			seen[sm.get_instance_id()] = true
			if sm.shading_mode == BaseMaterial3D.SHADING_MODE_UNSHADED:
				continue
			if sm.transparency != BaseMaterial3D.TRANSPARENCY_DISABLED:
				continue
			var n: String = sm.resource_name.to_lower()
			if n.contains("glass") or n.contains("window") or n.contains("facade"):
				sm.metallic = 0.85
				sm.roughness = 0.12
				sm.metallic_specular = 1.0
			elif n.contains("asphalt") or n.contains("road"):
				sm.metallic = 0.0
				sm.roughness = 0.92
				sm.metallic_specular = 0.15
			elif n.contains("paving") or n.contains("sidewalk") or n.contains("concrete") or n.contains("curb"):
				sm.metallic = 0.0
				sm.roughness = 0.88
				sm.metallic_specular = 0.18
			elif n.contains("metal") or n.contains("chrome") or n.contains("steel"):
				sm.metallic = 0.9
				sm.roughness = 0.28
				sm.metallic_specular = 0.9
			elif sm.metallic < 0.1 and sm.roughness > 0.85:
				sm.roughness = 0.78
				sm.metallic_specular = 0.35
			count += 1
	print("PBR_MATERIALS ", count)

func _create_test_floor() -> void:
	var floor_body: StaticBody3D = StaticBody3D.new()
	floor_body.name = "CharacterTestFloor"
	add_child(floor_body)

	var floor_collision: CollisionShape3D = CollisionShape3D.new()
	var floor_shape: BoxShape3D = BoxShape3D.new()
	floor_shape.size = Vector3(test_floor_size, 0.2, test_floor_size)
	floor_collision.shape = floor_shape
	floor_body.add_child(floor_collision)

	var floor_mesh: MeshInstance3D = MeshInstance3D.new()
	var floor_box: BoxMesh = BoxMesh.new()
	floor_box.size = Vector3(test_floor_size, 0.2, test_floor_size)
	floor_mesh.mesh = floor_box
	floor_mesh.position.y = -0.1
	floor_mesh.material_override = _standard_material(Color(0.22, 0.27, 0.25), 0.9, 0.0)
	floor_body.add_child(floor_mesh)

func _create_player(spawn_position: Vector3) -> void:
	var player: CharacterBody3D = CharacterBody3D.new()
	player.name = "Player"
	player.set_script(PlayerControllerScript)
	player.position = spawn_position
	player.set("respawn_position", spawn_position)

	# Қисмҳои бозигарро ПЕШ аз add_child месозем, то @onready (CameraPivot, Model) дуруст пайдо шаванд
	var body_collision: CollisionShape3D = CollisionShape3D.new()
	var capsule: CapsuleShape3D = CapsuleShape3D.new()
	capsule.radius = 0.35
	capsule.height = 1.8
	body_collision.shape = capsule
	body_collision.position.y = 0.9
	player.add_child(body_collision)

	# Модели мукаммали 3D инсон бо дасту по, сар, либоси шаҳрӣ ва пистолет
	var model: Node3D = HumanoidModel.create_humanoid(
		true,
		Color(0.12, 0.28, 0.52), # Jacket-и кабуди зебо
		Color(0.14, 0.16, 0.20), # Ҷинси сиёҳтоб
		Color(0.85, 0.65, 0.50), # Ранги пӯсти табиӣ
		Color(0.08, 0.06, 0.05), # Мӯи сиёҳ
		true # Пистолет дар дасти рост
	)
	player.add_child(model)

	var camera_pivot: Node3D = Node3D.new()
	camera_pivot.name = "CameraPivot"
	player.add_child(camera_pivot)

	var camera: Camera3D = Camera3D.new()
	camera.name = "Camera3D"
	camera.position = Vector3(0.0, 0.0, 5.2)
	camera.far = 700.0
	camera.current = true
	camera_pivot.add_child(camera)
	camera_pivot.position.y = 1.7

	add_child(player)
	player.add_child(CameraRigScript.new())

func _standard_material(color: Color, roughness: float, metallic: float) -> StandardMaterial3D:
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness
	material.metallic = metallic
	return material

func _create_vehicles(map_loaded: bool) -> void:
	var spawn_positions: Array[Vector3] = [
		Vector3(4.5, 0.5, 4.0),
		Vector3(-4.5, 0.5, 14.0),
		Vector3(4.5, 0.5, 24.0),
		Vector3(-4.5, 0.5, -10.0),
		Vector3(4.5, 0.5, -24.0),
		Vector3(-4.5, 0.5, -2.0),
	]

	for i in range(spawn_positions.size()):
		var vehicle: VehicleController = VehicleControllerScript.new()
		vehicle.name = "DrivableCar%d" % i
		vehicle.model_resource_path = VEHICLE_MODELS[i % VEHICLE_MODELS.size()]
		vehicle.model_scale = 1.0
		if i < 2:
			vehicle.start_sound_path = "res://Audio/Vehicles/car-starting-and-accelerating.mp3"
			vehicle.acceleration_sound_path = "res://Audio/Vehicles/car-acceleration.mp3"
		vehicle.position = spawn_positions[i]
		if map_loaded:
			vehicle.position.y = _get_ground_height(vehicle.position, vehicle.position.y) + 0.6
		vehicle.rotation.y = PI if i % 2 == 0 else 0.0
		add_child(vehicle)

	# Милитсия дар роҳҳо: 2 мошини патрул дар хиёбони марказӣ (x=26),
	# ҳар кадом дар хати рости худ, самтҳо муқобил, паҳн (тӯда не).
	# Ситора бошад таъқиб мекунанд, набошад мисли трафик дар сурх меистанд.
	var patrol_specs: Array = [
		[Vector3(24.25, 0.5, -38.0), 0.0], # ба ҷануб (+Z), хати рост x=26-1.75
		[Vector3(27.75, 0.5, 70.0), PI], # ба шимол (-Z), хати рост x=26+1.75
	]
	for i in range(patrol_specs.size()):
		var police: PoliceCar = PoliceCarScript.new()
		police.name = "PolicePatrol%d" % i
		police.model_resource_path = "res://Gameplay/Vehicles/black-car.glb"
		police.position = patrol_specs[i][0]
		police.rotation.y = patrol_specs[i][1]
		police.traffic_speed_target = 11.0
		police.patrol_lane_x = (patrol_specs[i][0] as Vector3).x
		if map_loaded:
			police.position.y = _get_ground_height(police.position, police.position.y) + 0.6
		add_child(police)
		police.set_npc_driver(true)
	# 2 афсари милитсия дар тротуари хиёбон (x=21/31 — берун аз асфалт),
	# дар пости худ патрул мекунанд, ба роҳ намебароянд.
	var officer_posts: Array[Vector3] = [
		Vector3(31.0, 0.5, -2.0),
		Vector3(21.0, 0.5, 30.0),
	]
	for i in range(officer_posts.size()):
		var officer: CharacterBody3D = EnemyScript.new()
		officer.name = "PoliceOfficerPost%d" % i
		officer.set("is_police", true)
		officer.set("duty_post", officer_posts[i])
		officer.position = officer_posts[i]
		if map_loaded:
			officer.position.y = _get_ground_height(officer.position, officer.position.y) + 0.9
		add_child(officer)
	print("POLICE_PATROL cars=", patrol_specs.size(), " officers=", officer_posts.size())

func _clear_of_roads(world: World3D, centre: Vector3, half: float) -> bool:
	# Ҳамаи майдонро месанҷем, на танҳо кунҷҳо: роҳ аз миёна гузарад ҳам
	# бино/дарахт дар рӯи асфалт намонад. half = нимандоза + ҳошия.
	var steps: int = maxi(2, int(ceil(half / 3.0)))
	for ix in range(-steps, steps + 1):
		for iz in range(-steps, steps + 1):
			var p := Vector3(centre.x + float(ix) * 3.0, 2.0, centre.z + float(iz) * 3.0)
			if WorldUtil.is_road(world, p):
				return false
	return true

func _create_trees(map_loaded: bool) -> void:
	var tree_path: String = "res://Models/Low_Poly_Tree_One.glb"
	if not ResourceLoader.exists(tree_path):
		return
	var resource: Resource = load(tree_path)
	if not (resource is PackedScene):
		return
	# Танҳо дар сабза/майдон, на дар хиёбон (x 20..32) ва на дар роҳ
	var tree_positions: Array[Vector3] = [
		Vector3(10.0, 0.0, -6.0),
		Vector3(-10.0, 0.0, 2.0),
		Vector3(14.0, 0.0, 16.0),
		Vector3(-14.0, 0.0, -12.0),
		Vector3(36.0, 0.0, -16.0),
		Vector3(-18.0, 0.0, 18.0),
		Vector3(37.0, 0.0, 6.0),
		Vector3(-22.0, 0.0, -4.0),
	]
	if map_loaded:
		await get_tree().physics_frame
		var check_world: World3D = get_world_3d()
		tree_positions = tree_positions.filter(func(tp: Vector3) -> bool:
			return _clear_of_roads(check_world, tp, 3.0))
	for i in range(tree_positions.size()):
		var tree: Node = (resource as PackedScene).instantiate()
		tree.name = "Tree%d" % i
		if tree is Node3D:
			var tree_3d: Node3D = tree as Node3D
			tree_3d.position = tree_positions[i]
			if map_loaded:
				tree_3d.position.y = _get_ground_height(tree_3d.position, 0.0)
			tree_3d.scale = Vector3.ONE * (0.46 + 0.06 * float(i % 3))
			tree_3d.rotation.y = float(i) * 1.13
		# Барг сабз, тана қаҳваранг — дарахт сафед нашавад
		for node in tree.find_children("*", "MeshInstance3D", true, false):
			var mi := node as MeshInstance3D
			if mi == null or mi.mesh == null:
				continue
			for s in range(mi.mesh.get_surface_count()):
				var mat: Material = mi.mesh.surface_get_material(s)
				if mat is BaseMaterial3D:
					var copy := (mat as BaseMaterial3D).duplicate() as BaseMaterial3D
					if copy.resource_name.to_lower().contains("leav"):
						copy.albedo_color = Color(0.20, 0.46, 0.18) # сабзи табиӣ, на мультӣ
						copy.albedo_texture = null
					elif copy.resource_name.to_lower().contains("bark"):
						copy.albedo_color = Color(0.42, 0.28, 0.16)
					copy.roughness = 0.9
					mi.set_surface_override_material(s, copy)
		add_child(tree)

	# Дарахтҳо дар канори роҳҳо дар тамоми маркази шаҳр, на танҳо майдон
	if map_loaded:
		await get_tree().physics_frame
		var world: World3D = get_world_3d()
		var placed: int = 0
		for gx in range(-160, 161, 32):
			for gz in range(-160, 161, 32):
				if placed >= 36:
					break
				var probe := Vector3(float(gx), 2.0, float(gz))
				if not WorldUtil.is_road(world, probe):
					continue
				var spot := Vector3.ZERO
				var found: bool = false
				for off in [Vector3(7, 0, 7), Vector3(-7, 0, 7), Vector3(7, 0, -7), Vector3(-7, 0, -7)]:
					if _clear_of_roads(world, probe + off, 3.0):
						spot = probe + off
						found = true
						break
				if not found:
					continue
				var road_tree: Node = (resource as PackedScene).instantiate()
				road_tree.name = "RoadTree%d" % placed
				if road_tree is Node3D:
					var rt := road_tree as Node3D
					rt.position = Vector3(spot.x, _get_ground_height(spot, 0.0), spot.z)
					rt.scale = Vector3.ONE * (0.44 + 0.05 * float(placed % 3))
					rt.rotation.y = float(placed) * 0.77
				_tint_tree(road_tree)
				add_child(road_tree)
				placed += 1

	# Дарахтҳо дар тротуари хиёбони марказӣ (мисли Душанбе): дар канори
	# берунӣ, дар гулдон, на дар асфалт ва на дар зебра. + боллардҳо
	# дар канори роҳ мисли акси намуна.
	var planter_mat := _standard_material(Color(0.55, 0.53, 0.50), 0.9, 0.0)
	var soil_mat := _standard_material(Color(0.16, 0.42, 0.16), 1.0, 0.0)
	var bollard_mat := _standard_material(Color(0.35, 0.36, 0.38), 0.6, 0.3)
	var avenue_i: int = 0
	for tx in [20.0, 32.0]:
		var tz: float = -122.0
		while tz <= 104.0:
			var near_zebra: bool = false
			for zz in [-88.0, -52.0, -16.0, 12.0, 48.0, 84.0]:
				if absf(tz - zz) < 5.0:
					near_zebra = true
			# Дарахт пеши дари DISCO CLUB (37.5,-33.6) набошад
			if tx > 26.0 and absf(tz + 33.6) < 7.0:
				near_zebra = true
			if not near_zebra:
				var planter := MeshInstance3D.new()
				planter.name = "AvenuePlanter"
				var pm := BoxMesh.new()
				pm.size = Vector3(1.5, 0.36, 1.5)
				planter.mesh = pm
				planter.material_override = planter_mat
				planter.position = Vector3(tx, 0.32, tz)
				add_child(planter)
				var soil := MeshInstance3D.new()
				soil.name = "AvenuePlanterGrass"
				var sm := BoxMesh.new()
				sm.size = Vector3(1.34, 0.06, 1.34)
				soil.mesh = sm
				soil.material_override = soil_mat
				soil.position = Vector3(tx, 0.51, tz)
				add_child(soil)
				var atree: Node = (resource as PackedScene).instantiate()
				atree.name = "AvenueTree%d" % avenue_i
				if atree is Node3D:
					var at := atree as Node3D
					at.position = Vector3(tx, 0.45, tz)
					at.scale = Vector3.ONE * (0.38 + 0.04 * float(avenue_i % 3))
					at.rotation.y = float(avenue_i) * 0.93
				_tint_tree(atree)
				add_child(atree)
				avenue_i += 1
			tz += 13.0
	for bx in [22.25, 29.75]:
		var bz: float = -124.0
		while bz <= 106.0:
			var near_zebra2: bool = false
			for zz2 in [-88.0, -52.0, -16.0, 12.0, 48.0, 84.0]:
				if absf(bz - zz2) < 3.4:
					near_zebra2 = true
			if not near_zebra2:
				var bol := MeshInstance3D.new()
				bol.name = "AvenueBollard"
				var bm := CylinderMesh.new()
				bm.top_radius = 0.09
				bm.bottom_radius = 0.11
				bm.height = 0.75
				bol.mesh = bm
				bol.material_override = bollard_mat
				bol.position = Vector3(bx, 0.51, bz)
				add_child(bol)
			bz += 6.5


func _tint_tree(tree: Node) -> void:
	for node in tree.find_children("*", "MeshInstance3D", true, false):
		var mi := node as MeshInstance3D
		if mi == null or mi.mesh == null:
			continue
		for s in range(mi.mesh.get_surface_count()):
			var mat: Material = mi.mesh.surface_get_material(s)
			if mat is BaseMaterial3D:
				var copy := (mat as BaseMaterial3D).duplicate() as BaseMaterial3D
				if copy.resource_name.to_lower().contains("leav"):
					copy.albedo_color = Color(0.20, 0.46, 0.18) # сабзи табиӣ, на мультӣ
					copy.albedo_texture = null
				elif copy.resource_name.to_lower().contains("bark"):
					copy.albedo_color = Color(0.42, 0.28, 0.16)
				copy.roughness = 0.9
				mi.set_surface_override_material(s, copy)

func _create_plaza(map_loaded: bool) -> void:
	# Майдони марказӣ: сангфарши шаҳрӣ мисли GTA, на қуми якранг.
	# Танҳо намоишӣ (коллизия надорад), 4 см болои замини ҳамвор (y=0.01).
	if not map_loaded:
		return
	var img := Image.create(512, 512, false, Image.FORMAT_RGB8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var tile: int = 32
	for ty in range(16):
		for tx in range(16):
			var warm: float = rng.randf_range(-0.03, 0.03)
			var base := Color(0.54 + warm, 0.51 + warm, 0.45 + warm)
			if (tx + ty) % 2 == 0:
				base = base.darkened(0.07)
			img.fill_rect(Rect2i(tx * tile, ty * tile, tile, tile), base)
			# Дарзи торик байни сангҳо
			img.fill_rect(Rect2i(tx * tile, ty * tile, tile, 2), Color(0.34, 0.32, 0.29))
			img.fill_rect(Rect2i(tx * tile, ty * tile, 2, tile), Color(0.34, 0.32, 0.29))
	# Ҳалқаи марказӣ ва канори майдон
	for y in range(512):
		for x in range(512):
			var d: float = Vector2(x - 256, y - 256).length()
			if d > 96.0 and d < 102.0:
				img.set_pixel(x, y, Color(0.42, 0.32, 0.26))
	img.fill_rect(Rect2i(0, 0, 512, 10), Color(0.40, 0.38, 0.34))
	img.fill_rect(Rect2i(0, 502, 512, 10), Color(0.40, 0.38, 0.34))
	img.fill_rect(Rect2i(0, 0, 10, 512), Color(0.40, 0.38, 0.34))
	img.fill_rect(Rect2i(502, 0, 10, 512), Color(0.40, 0.38, 0.34))
	var plaza := MeshInstance3D.new()
	plaza.name = "CentralPlaza"
	var plane := PlaneMesh.new()
	plane.size = Vector2(46.0, 46.0)
	plaza.mesh = plane
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = ImageTexture.create_from_image(img)
	mat.roughness = 0.95
	plaza.material_override = mat
	plaza.position = Vector3(0.0, 0.05, 2.0)
	add_child(plaza)

func _create_towers(map_loaded: bool) -> void:
	# «Towers turns into mirrors»: манораҳои шишагии оинагӣ мисли GTA V —
	# фасади шишаи кабуд бо металлики баланд ва roughness паст, осмонро
	# акс мекунад; баъзе панелҳо ҳуҷраи равшан (emission), бом, мағоза, лавҳа
	var glass_tints: Array[Color] = [Color(0.34, 0.52, 0.72), Color(0.30, 0.58, 0.66), Color(0.42, 0.54, 0.76)]
	var sign_texts: Array[String] = ["БОХТАР", "МАҒОЗА", "КАФЕ", "МЕҲМОНХОНА", "БОЗОР", "КИНО"]
	var sign_colors: Array[Color] = [Color(1.0, 0.35, 0.25), Color(0.25, 0.85, 0.45), Color(1.0, 0.75, 0.25), Color(0.35, 0.65, 1.0), Color(1.0, 0.5, 0.9), Color(0.4, 0.95, 0.95)]
	var spots: Array = [
		[Vector3(-58.0, 0.0, -34.0), 48.0], [Vector3(-58.0, 0.0, 30.0), 60.0],
		[Vector3(54.0, 0.0, -106.0), 42.0], [Vector3(54.0, 0.0, 66.0), 54.0],
		[Vector3(-2.0, 0.0, -106.0), 66.0], [Vector3(-2.0, 0.0, 66.0), 45.0],
	]
	var roof_mat := _standard_material(Color(0.30, 0.27, 0.25), 0.95, 0.0)
	# Витринаи ошёнаи якум ҳам шишаи кабуд аст, на тахтаи зарди равшан:
	# рӯзона мағоза аз шиша дида мешавад, мисли биноҳои Душанбе
	var shop_mat := StandardMaterial3D.new()
	shop_mat.albedo_color = Color(0.30, 0.48, 0.64)
	shop_mat.metallic = 0.65
	shop_mat.metallic_specular = 1.0
	shop_mat.roughness = 0.14
	for i in range(spots.size()):
		var pos: Vector3 = spots[i][0]
		var height: float = spots[i][1]
		# Фасади шишагӣ: панелҳои шиша бо чорчӯбаи металлӣ; ҳар панел
		# каме дигарранг аст, то акс зинда шавад. Emission — ҳуҷраҳои равшан
		var img := Image.create(128, 256, false, Image.FORMAT_RGBA8)
		var tint: Color = glass_tints[i % glass_tints.size()]
		img.fill(Color(0.20, 0.26, 0.33)) # чорчӯбаи торики металлӣ байни панелҳо
		var rng := RandomNumberGenerator.new()
		rng.seed = 42 + i * 17
		for floor_i in range(24):
			for col in range(8):
				# Рӯзона тирезаи зард нест: баъзе панелҳо танҳо каме
				# равшантар — парда/ҳуҷраи паси шиша, бе emission-и зард
				var curtained: bool = rng.randf() < 0.10
				var rect := Rect2i(1 + col * 16, 1 + floor_i * 10, 14, 8)
				var pane: Color = tint.lightened(rng.randf_range(-0.10, 0.14))
				# Панелҳои боло равшантар — акси осмони кабуд, поён ториктар
				pane = pane.lerp(Color(0.75, 0.85, 0.95), 0.35 * (1.0 - float(floor_i) / 24.0))
				if curtained:
					pane = pane.lerp(Color(0.78, 0.84, 0.88), 0.45)
				img.fill_rect(rect, pane)
				# Дурахши диагоналӣ дар ҳар панел — акси офтоб дар шиша
				var sheen := Rect2i(rect.position.x + 2, rect.position.y + 1, 5, 2)
				img.fill_rect(sheen, pane.lerp(Color.WHITE, 0.35))
		var gy: float = _get_ground_height(pos, 0.0) if map_loaded else 0.0
		var tower := MeshInstance3D.new()
		tower.name = "Tower%d" % i
		var box := BoxMesh.new()
		box.size = Vector3(16.0, height, 16.0)
		# Подиуми васеъи 2-ошёна + қисми болои танг (setback) — силуэт чоркунҷаи одӣ нест
		var podium := MeshInstance3D.new()
		var podium_mesh := BoxMesh.new()
		podium_mesh.size = Vector3(20.0, 6.5, 20.0)
		podium.mesh = podium_mesh
		podium.material_override = shop_mat
		podium.position = Vector3(pos.x, gy + 3.25, pos.z)
		podium.rotation.y = atan2(pos.x, pos.z)
		add_child(podium)
		var setback := MeshInstance3D.new()
		var setback_mesh := BoxMesh.new()
		setback_mesh.size = Vector3(12.0, 9.0, 12.0)
		setback.mesh = setback_mesh
		setback.position = Vector3(pos.x, gy + height + 4.5, pos.z)
		setback.rotation.y = atan2(pos.x, pos.z)
		add_child(setback)
		tower.mesh = box
		var mat := StandardMaterial3D.new()
		mat.albedo_texture = ImageTexture.create_from_image(img)
		# Emission нест: рӯзона фасад танҳо шишаи кабуди оинагӣ аст
		mat.emission_enabled = false
		# Оина: металлики баланд + roughness паст = акси осмон ва офтоб
		mat.metallic = 0.90
		mat.metallic_specular = 1.0
		mat.roughness = 0.08
		# BoxMesh UV ҳар рӯйро 1/3x1/2-и текстура медиҳад — пурра такрор мекунем
		mat.texture_repeat = 1 # TEXTURE_REPEAT_ENABLED
		mat.uv1_scale = Vector3(3.0, height / 76.8, 1.0) # ҳар ошёна ~3.2 м, мисли намуна
		var facade_mat: Material = _ref_material_named(["Glass facade 1", "Glass facade 2", "Glass facade 3"][i % 3], 18.0)
		tower.material_override = facade_mat
		setback.material_override = facade_mat
		tower.position = Vector3(pos.x, gy + height * 0.5, pos.z)
		# Фасади пеш (-Z) ба маркази шаҳр нигоҳ кунад, то лавҳа дида шавад
		tower.rotation.y = atan2(pos.x, pos.z)
		add_child(tower)
		var body := StaticBody3D.new()
		var shape := CollisionShape3D.new()
		var col := BoxShape3D.new()
		col.size = box.size
		shape.shape = col
		body.add_child(shape)
		for extra in [[Vector3(20.0, 6.5, 20.0), -height * 0.5 + 3.25],
				[Vector3(12.0, 9.0, 12.0), height * 0.5 + 4.5]]:
			var es := CollisionShape3D.new()
			var ec := BoxShape3D.new()
			ec.size = extra[0]
			es.shape = ec
			es.position.y = extra[1]
			body.add_child(es)
		tower.add_child(body)
		# Бом: плитаи торик + қуттии лифт (тиреза дар бом безеб буд)
		var roof := MeshInstance3D.new()
		var roof_mesh := BoxMesh.new()
		roof_mesh.size = Vector3(13.0, 0.7, 13.0)
		roof.mesh = roof_mesh
		roof.material_override = roof_mat
		roof.position.y = height * 0.5 + 9.35
		tower.add_child(roof)
		var lift := MeshInstance3D.new()
		var lift_mesh := BoxMesh.new()
		lift_mesh.size = Vector3(5.0, 2.6, 5.0)
		lift.mesh = lift_mesh
		lift.material_override = roof_mat
		lift.position = Vector3(3.0, height * 0.5 + 10.6, 2.0)
		tower.add_child(lift)
		# Ҳалқаи равшан дар тоҷи манора, мисли манораҳои GTA V
		var crown := MeshInstance3D.new()
		var crown_mesh := BoxMesh.new()
		crown_mesh.size = Vector3(12.6, 0.45, 12.6)
		crown.mesh = crown_mesh
		var crown_mat := StandardMaterial3D.new()
		crown_mat.albedo_color = sign_colors[i % sign_colors.size()]
		crown_mat.emission_enabled = true
		crown_mat.emission = sign_colors[i % sign_colors.size()]
		crown_mat.emission_energy_multiplier = 2.2
		crown_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		crown.material_override = crown_mat
		crown.position.y = height * 0.5 + 8.6
		tower.add_child(crown)
		# Мағоза дар ошёнаи якум: шишаи равшан + соябон
		var shop := MeshInstance3D.new()
		var shop_mesh := BoxMesh.new()
		shop_mesh.size = Vector3(16.0, 3.2, 0.3)
		shop.mesh = shop_mesh
		shop.material_override = shop_mat
		shop.position = Vector3(0.0, -height * 0.5 + 1.7, -10.1)
		tower.add_child(shop)
		var awning := MeshInstance3D.new()
		var awning_mesh := BoxMesh.new()
		awning_mesh.size = Vector3(17.0, 0.25, 2.2)
		awning.mesh = awning_mesh
		awning.material_override = _standard_material(sign_colors[i % sign_colors.size()].darkened(0.25), 0.8, 0.0)
		awning.position = Vector3(0.0, -height * 0.5 + 3.6, -10.9)
		tower.add_child(awning)
		# Лавҳаи равшан дар фасад
		var sign := Label3D.new()
		sign.name = "Sign%d" % i
		sign.text = sign_texts[i % sign_texts.size()]
		sign.font_size = 160
		sign.pixel_size = 0.02
		sign.modulate = sign_colors[i % sign_colors.size()]
		sign.outline_size = 24
		sign.outline_modulate = Color(0.05, 0.05, 0.08)
		sign.shaded = false
		sign.no_depth_test = false
		sign.position = Vector3(0.0, height * 0.28, -8.3)
		sign.billboard = BaseMaterial3D.BILLBOARD_ENABLED # ҳамеша рӯ ба камера, чаппа не
		tower.add_child(sign)


# Шабакаи роҳ мисли шаҳри намунаи Geniye (ref_city.glb: Streets /
# Road / Lane_lines / Crossings / Sidewalks / Curbs — лицензия озод):
# кӯчаҳои ростшабака, асфалт, тротуар+бордюр, хати дугона, канори
# зард, зебра дар ҳар чорроҳа. Роҳҳо ба ҳам пайваст — ба алаф
# тамом намешаванд. Коллизия Road_Asphalt_* — трафик/одам онро
# роҳи ҳақиқӣ мебинанд.
const GRID_VERTICAL_X: Array[float] = [-86.0, -30.0, 26.0, 82.0]
const GRID_HORIZONTAL_Z: Array[float] = [-124.0, -88.0, -52.0, -16.0, 12.0, 48.0, 84.0, 108.0]

func _grid_street(centre: Vector3, size: Vector3, asphalt_mat: Material,
		walk_mat: Material, vertical: bool, idx: int) -> void:
	var road := MeshInstance3D.new()
	road.name = "RefGridRoad%d" % idx
	var rm := BoxMesh.new()
	rm.size = size
	road.mesh = rm
	road.material_override = asphalt_mat
	road.position = centre
	road.visibility_range_end = 520.0
	add_child(road)
	var body := StaticBody3D.new()
	body.name = "Road_Asphalt_Grid%d" % idx
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	col.shape = shape
	body.add_child(col)
	body.position = centre
	add_child(body)
	# Тротуар + бордюр дар ҳар ду канор, мисли Sidewalks/Curbs-и намуна
	for side in [-1.0, 1.0]:
		var walk := MeshInstance3D.new()
		walk.name = "RefGridSidewalk%d" % idx
		var wm := BoxMesh.new()
		wm.size = Vector3(3.0, 0.16, size.z) if vertical else Vector3(size.x, 0.16, 3.0)
		walk.mesh = wm
		walk.material_override = walk_mat
		walk.position = centre + (Vector3(side * 5.0, 0.04, 0.0) if vertical else Vector3(0.0, 0.04, side * 5.0))
		walk.visibility_range_end = 520.0
		add_child(walk)
		var wbody := StaticBody3D.new()
		wbody.name = "Sidewalk_Grid%d" % idx
		var wcol := CollisionShape3D.new()
		var wshape := BoxShape3D.new()
		wshape.size = wm.size
		wcol.shape = wshape
		wbody.add_child(wcol)
		wbody.position = walk.position
		add_child(wbody)

func _create_ref_road_grid(map_loaded: bool) -> void:
	if not map_loaded:
		return
	var asphalt_mat := _ref_material("Road", 8.0)
	var walk_mat := _ref_material("Sidewalks", 4.0)
	var idx: int = 0
	# Амудӣ (x=26 хиёбони марказӣ аллакай ҳаст)
	for vx in GRID_VERTICAL_X:
		if vx == 26.0:
			continue
		_grid_street(Vector3(vx, 0.06, -8.0), Vector3(7.0, 0.08, 232.0), # аниқ -124..108, ба алаф не
			asphalt_mat, walk_mat, true, idx)
		idx += 1
	# Кундаланг: аз x=-86 то 82 — ҳалқаи пӯшида, бе роҳи ба алаф
	for hz in GRID_HORIZONTAL_Z:
		_grid_street(Vector3(-2.0, 0.055, hz), Vector3(168.0, 0.08, 7.0), # аниқ -86..82, ҳалқа пӯшида
			asphalt_mat, walk_mat, false, idx)
		idx += 1
	# Хатҳо + зебраҳо: MultiMesh (як draw call), мисли Lane_lines/
	# Crossings-и намуна. Хат дар чорроҳа қатъ мешавад.
	var white_xf: Array[Transform3D] = []
	var yellow_xf: Array[Transform3D] = []
	# Сегментҳои байни чорроҳаҳо барои ҳар кӯча
	for vx in GRID_VERTICAL_X:
		for si in range(GRID_HORIZONTAL_Z.size() - 1):
			var z0: float = GRID_HORIZONTAL_Z[si] + 5.5
			var z1: float = GRID_HORIZONTAL_Z[si + 1] - 5.5
			if z1 - z0 < 4.0:
				continue
			var mid: float = (z0 + z1) * 0.5
			var seg_len: float = z1 - z0
			for off in [-0.24, 0.24]:
				white_xf.append(Transform3D(Basis.IDENTITY.scaled(Vector3(0.18, 0.03, seg_len)),
					Vector3(vx + off, 0.12, mid)))
			for off in [-3.0, 3.0]:
				yellow_xf.append(Transform3D(Basis.IDENTITY.scaled(Vector3(0.18, 0.03, seg_len)),
					Vector3(vx + off, 0.12, mid)))
	for hz in GRID_HORIZONTAL_Z:
		for si in range(GRID_VERTICAL_X.size() - 1):
			var x0: float = GRID_VERTICAL_X[si] + 5.5
			var x1: float = GRID_VERTICAL_X[si + 1] - 5.5
			if x1 - x0 < 4.0:
				continue
			var mid: float = (x0 + x1) * 0.5
			var seg_len: float = x1 - x0
			for off in [-0.24, 0.24]:
				white_xf.append(Transform3D(Basis.IDENTITY.scaled(Vector3(seg_len, 0.03, 0.18)),
					Vector3(mid, 0.115, hz + off)))
			for off in [-3.0, 3.0]:
				yellow_xf.append(Transform3D(Basis.IDENTITY.scaled(Vector3(seg_len, 0.03, 0.18)),
					Vector3(mid, 0.115, hz + off)))
	# Зебра дар ҳар чорроҳа, ҳар чор тараф
	for vx in GRID_VERTICAL_X:
		for hz in GRID_HORIZONTAL_Z:
			for dir_i in range(4):
				var dir := Vector3(0, 0, -1) if dir_i == 0 else (Vector3(0, 0, 1) if dir_i == 1 else (Vector3(-1, 0, 0) if dir_i == 2 else Vector3(1, 0, 0)))
				var side := Vector3(-dir.z, 0, dir.x)
				var base := Vector3(vx, 0.13, hz) + dir * 5.2
				for k in range(-2, 3):
					var p: Vector3 = base + side * (float(k) * 1.25)
					var sz := Vector3(0.7, 0.03, 2.6) if dir.x == 0.0 else Vector3(2.6, 0.03, 0.7)
					white_xf.append(Transform3D(Basis.IDENTITY.scaled(sz), p))
	_make_multimesh_boxes(white_xf, _ref_material("Lane_lines", 1.0), "RefLaneLines")
	_make_multimesh_boxes(yellow_xf, _ref_material("Lane_lines", 1.0), "RefEdgeLines")
	print("REF_ROAD_GRID streets ", idx, " lines ", white_xf.size() + yellow_xf.size())

func _make_multimesh_boxes(xforms: Array[Transform3D], mat: Material, node_name: String) -> void:
	if xforms.is_empty():
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var box := BoxMesh.new()
	box.size = Vector3.ONE
	box.material = mat
	mm.mesh = box
	mm.instance_count = xforms.size()
	for i in range(xforms.size()):
		mm.set_instance_transform(i, xforms[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.name = node_name
	mmi.multimesh = mm
	mmi.visibility_range_end = 520.0
	add_child(mmi)

func _create_city_blocks_paving(map_loaded: bool) -> void:
	# Мисли шаҳри намуна: кварталҳои марказ пур аз сангфарш — байни
	# биноҳо холигии алаф нест. Танҳо блокҳои байни кӯчаҳо.
	if not map_loaded:
		return
	var mat := _ref_material("Sidewalks", 4.0)
	var x_blocks: Array = [[-56.0, -38.0], [-22.0, 18.0], [34.0, 74.0], [90.0, 112.0]]
	var z_blocks: Array = [[-132.0, -60.0], [-44.0, -24.0], [-8.0, 4.0], [20.0, 40.0], [56.0, 112.0]]
	var n: int = 0
	for xb in x_blocks:
		for zb in z_blocks:
			var x0: float = float(xb[0]); var x1: float = float(xb[1])
			var z0: float = float(zb[0]); var z1: float = float(zb[1])
			var slab := MeshInstance3D.new()
			slab.name = "CityBlockPaving%d" % n
			var m := BoxMesh.new()
			m.size = Vector3(x1 - x0, 0.07, z1 - z0)
			slab.mesh = m
			slab.material_override = mat
			slab.position = Vector3((x0 + x1) * 0.5, 0.035, (z0 + z1) * 0.5)
			add_child(slab)
			n += 1
	print("CITY_BLOCK_PAVING ", n)

func _create_glb_buildings(map_loaded: bool) -> void:
	# Бинои GLB-и Geniye (City/Buildings/building_H.glb) мисли шаҳри реали:
	# ПОДРЯД дар қатор дар ҳар ду канори хиёбон ва кӯчаҳои кундаланг,
	# фасад ба кӯча, як хати фасад, фосилаи баробар, дар роҳ/тротуар не,
	# каҷ не, пароканда дар алаф не. Коллизия ҳаст.
	if not map_loaded:
		return
	await get_tree().physics_frame
	var world: World3D = get_world_3d()
	# Ҳамаи намудҳои Geniye C–H (бо/бе base) омехта дар қатор, мисли
	# шаҳри реали ҳар бино гуногун. Навъи набуда гузаронда мешавад.
	var scenes: Array[PackedScene] = []
	for kind in ["C", "D", "E", "F", "G", "H", "D_base", "E_base", "F_base", "G_base", "H_base"]:
		var path: String = "res://City/Buildings/building_%s.glb" % kind
		if ResourceLoader.exists(path):
			var packed: PackedScene = load(path)
			if packed != null:
				scenes.append(packed)
	if scenes.is_empty():
		return
	var tints: Array[Color] = [Color(1,1,1), Color(1.0,0.92,0.82), Color(0.92,0.96,1.0),
		Color(1.0,0.88,0.86), Color(0.94,1.0,0.90), Color(1.0,0.96,0.80)]
	var rng := RandomNumberGenerator.new()
	rng.seed = 777
	# Қаторҳо: [марказ, гардиш] — аввал хиёбони марказӣ (x=26, роҳ
	# 22.5..29.5, тротуар то 19.5/32.5), баъд кӯчаҳои кундаланг.
	# Марказ 11.5 м аз меҳвари роҳ: фасад ~1 м паси тротуар, як хат.
	var rows: Array = []
	# Хиёбонҳои амудӣ: марказӣ + параллелҳо (кварталҳои шаҳр)
	for street_x in GRID_VERTICAL_X:
		for side in [-1.0, 1.0]:
			var bx: float = street_x + side * 11.5
			var bz: float = -126.0
			while bz <= 110.0:
				var near_cross: bool = false
				for cz in GRID_HORIZONTAL_Z:
					if absf(bz - cz) < 10.0:
						near_cross = true
				if not near_cross:
					rows.append([Vector3(bx, 0.0, bz), -side * PI * 0.5, street_x == 26.0 and bz > -72.0 and bz < 32.0])
				bz += 13.2
	# Кӯчаҳои кундаланг
	for cz2 in [-88.0, -52.0, -16.0, 12.0, 48.0, 84.0]:
		for side2 in [-1.0, 1.0]:
			var bz2: float = cz2 + side2 * 11.5
			var bx2: float = -126.0
			while bx2 <= 140.0:
				var near_vert: bool = false
				for vx in GRID_VERTICAL_X:
					if absf(bx2 - vx) < 15.0:
						near_vert = true
				if not near_vert:
					rows.append([Vector3(bx2, 0.0, bz2), 0.0 if side2 < 0.0 else PI, false])
				bx2 += 13.2
	var placed: int = 0
	for spec in rows:
		if placed >= 130: # биноҳои кӯҳна нест — қаторҳои GLB ҷойи онҳоро мегиранд
			break
		var centre: Vector3 = spec[0]
		# Ҷойи DISCO CLUB холӣ монад (37.5, -33.6)
		if Vector2(centre.x - 37.5, centre.z + 33.6).length() < 8.0:
			continue
		# Ҷойи ИДОРАИ ҲУҶҶАТ холӣ монад (14.5, 34)
		if Vector2(centre.x - 14.5, centre.z - 34.0).length() < 10.0:
			continue
		# Майдони МОШИНБОЗОР (x 43..69, z 18..42) холӣ монад:
		# бинои GLB дохили майдон наафтад
		if centre.x > 38.0 and centre.x < 74.0 and centre.z > 13.0 and centre.z < 47.0:
			continue
		if not _clear_of_roads(world, centre, 4.0):
			continue
		# Ҷой холӣ бошад: болои бинои кӯҳна/манора GLB наафтад
		var occupied: bool = false
		for off in [Vector3.ZERO, Vector3(5, 0, 0), Vector3(-5, 0, 0), Vector3(0, 0, 5), Vector3(0, 0, -5)]:
			var q := PhysicsRayQueryParameters3D.create(
				centre + off + Vector3(0, 80, 0), centre + off + Vector3(0, -5, 0))
			var hit: Dictionary = world.direct_space_state.intersect_ray(q)
			if not hit.is_empty() and float((hit.position as Vector3).y) > 2.5:
				occupied = true
		if occupied and not bool(spec[2]):
			continue
		var gy: float = _get_ground_height(centre, 99.0)
		if gy > 1.6 or gy < -1.0:
			continue
		var too_close: bool = false
		for other in glb_building_positions:
			if Vector2(centre.x - other.x, centre.z - other.z).length() < 12.6:
				too_close = true
		if too_close:
			continue
		if true:
			var holder := Node3D.new()
			holder.name = "GlbBuilding%d" % placed
			var inst: Node = scenes[placed % scenes.size()].instantiate()
			holder.add_child(inst)
			add_child(holder)
			# Поёни ҳақиқии ҳар модел аз AABB: навъҳои бе base поёнашон
			# +0.1 болотар аст, бо base — 0. Як offset барои ҳама
			# биноҳоро дар ҳаво мемонд (Geniye: «дар ҳаво мондаӣ»).
			var local_aabb := AABB()
			var have_aabb: bool = false
			for node in inst.find_children("*", "MeshInstance3D", true, false):
				var mi0 := node as MeshInstance3D
				if mi0 != null and mi0.mesh != null:
					var rel: Transform3D = holder.global_transform.affine_inverse() * mi0.global_transform
					var box: AABB = rel * mi0.get_aabb()
					local_aabb = box if not have_aabb else local_aabb.merge(box)
					have_aabb = true
			var sc: float = 6.0 # 12 м бар, 7.8 м чуқурӣ — қатор як хат монад
			# Мисли шаҳри намуна: баландӣ гуногун, назди марказ баландтар
			# Ошёнаҳо мисли намуна: баландӣ қадамҳои пурраи ошёна аст,
			# на кашидани тасодуфӣ — ҳар ошёна ~3.2 м мемонад
			var centre_boost: float = clampf(1.35 - centre.length() / 220.0, 0.0, 0.45)
			var storey_steps: Array[float] = [0.90, 1.00, 1.10, 1.20, 1.32, 1.45]
			var step_i: int = clampi(int(rng.randf_range(0.0, 3.0) + centre_boost * 4.0), 0, storey_steps.size() - 1)
			var sc_y: float = sc * storey_steps[step_i]
			holder.scale = Vector3(sc, sc_y, sc)
			# Поёни AABB аниқ ба болои сангфарш (gy+0.10): на ҳаво, на зери замин
			holder.position = Vector3(centre.x, gy + 0.10 - local_aabb.position.y * sc_y, centre.z)
			holder.rotation.y = float(spec[1]) # фасад аниқ ба кӯча, каҷ не
			# Ранг каме гуногун
			for node in inst.find_children("*", "MeshInstance3D", true, false):
				var mi := node as MeshInstance3D
				if mi != null and mi.mesh != null:
					for surf in range(mi.mesh.get_surface_count()):
						var mat: Material = mi.mesh.surface_get_material(surf)
						if mat is BaseMaterial3D:
							var copy := (mat as BaseMaterial3D).duplicate() as BaseMaterial3D
							copy.albedo_color = tints[placed % tints.size()]
							mi.set_surface_override_material(surf, copy)
			var body := StaticBody3D.new()
			var shape := CollisionShape3D.new()
			var col := BoxShape3D.new()
			col.size = local_aabb.size # коллизия айнан андозаи модел
			shape.shape = col
			shape.position = local_aabb.get_center()
			body.add_child(shape)
			holder.add_child(body)
			_add_glb_side_windows(holder, local_aabb)
			# Сангфарш дар атрофи бино ва пеши фасад: алаф байни қаторҳо
			# намонад, мисли кӯчаи реали тротуар то фасад мерасад.
			# Канораш аз меҳвари роҳ 5.2 м дур — дар асфалт нест.
			var apron := MeshInstance3D.new()
			apron.name = "GlbApron%d" % placed
			var apron_mesh := BoxMesh.new()
			apron_mesh.size = Vector3(14.0, 0.10, 15.0)
			apron.mesh = apron_mesh
			apron.material_override = _ground_material(_sidewalk_texture(), 3.0, 0.92, 0.0, 0.35)
			apron.position = Vector3(centre.x, gy + 0.05, centre.z)
			apron.rotation.y = float(spec[1])
			add_child(apron)
			glb_building_positions.append(centre)
			placed += 1
	# Сангфарши пайваста дар пеши қаторҳои хиёбони марказӣ:
	# байни тротуар ва фасад алаф намонад, мисли акси намуна.
	for strip_x in [18.8, 33.2]:
		var strip := MeshInstance3D.new()
		strip.name = "AvenueFacadePaving"
		var strip_mesh := BoxMesh.new()
		strip_mesh.size = Vector3(6.4, 0.09, 244.0)
		strip.mesh = strip_mesh
		strip.material_override = _ground_material(_sidewalk_texture(), 3.0, 0.92, 0.0, 0.35)
		strip.position = Vector3(strip_x, 0.045, -10.0)
		add_child(strip)
	print("GLB_BUILDINGS total ", placed)

var _side_window_mat: StandardMaterial3D = null

func _add_glb_side_windows(holder: Node3D, aabb: AABB) -> void:
	# Паҳлӯҳои холии GLB (сурх/сабзи бе тиреза) мисли бинои реали
	# тиреза мегиранд: чорчӯбаи сафед + шишаи кабуд, ҳар ошёна.
	# Танҳо паҳлӯҳо (±X), фасад ва мағоза даст нахӯрад.
	if _side_window_mat == null:
		_side_window_mat = StandardMaterial3D.new()
		_side_window_mat.vertex_color_use_as_albedo = true
		_side_window_mat.roughness = 0.35
		_side_window_mat.metallic = 0.15
	var transforms: Array = []
	var colors: Array = []
	var floors: int = maxi(1, int((aabb.size.y - 0.55) / 0.53))
	for side_sign in [-1.0, 1.0]:
		var face_x: float = aabb.position.x if side_sign < 0.0 else aabb.position.x + aabb.size.x
		for f in range(floors):
			var wy: float = aabb.position.y + 0.62 + float(f) * 0.53
			if wy > aabb.position.y + aabb.size.y - 0.28:
				continue
			for c in range(3):
				var wz: float = aabb.get_center().z + (float(c) - 1.0) * aabb.size.z * 0.30
				_detail_add(transforms, colors, Transform3D.IDENTITY,
					Vector3(face_x + side_sign * 0.006, wy, wz),
					Vector3(0.012, 0.34, 0.24), Color(0.94, 0.95, 0.96))
				_detail_add(transforms, colors, Transform3D.IDENTITY,
					Vector3(face_x + side_sign * 0.014, wy, wz),
					Vector3(0.012, 0.28, 0.18), Color(0.16, 0.34, 0.52))
	# Пушти бино (-Z, фасад +Z ба кӯча аст) ҳам холӣ намонад
	for f in range(floors):
		var wy2: float = aabb.position.y + 0.62 + float(f) * 0.53
		if wy2 > aabb.position.y + aabb.size.y - 0.28:
			continue
		for c in range(5):
			var wx: float = aabb.get_center().x + (float(c) - 2.0) * aabb.size.x * 0.18
			_detail_add(transforms, colors, Transform3D.IDENTITY,
				Vector3(wx, wy2, aabb.position.z - 0.006),
				Vector3(0.24, 0.34, 0.012), Color(0.94, 0.95, 0.96))
			_detail_add(transforms, colors, Transform3D.IDENTITY,
				Vector3(wx, wy2, aabb.position.z - 0.014),
				Vector3(0.18, 0.28, 0.012), Color(0.16, 0.34, 0.52))
	if transforms.is_empty():
		return
	var mmi := _make_detail_multimesh("SideWindows", transforms, colors, _side_window_mat)
	holder.add_child(mmi)

func _create_ref_downtown(map_loaded: bool) -> void:
	# Шаҳри намунаи Geniye (City/ref_city.glb, Mint 3D City Generator,
	# лицензия дар худи файл: free to use/change/sell, no credit):
	# downtown-и зич — манораҳои гуногунбаланд, кварталҳои пур, бе
	# холигии алаф. Манора/блокҳои онро паси қаторҳои GLB мемонем,
	# то шаҳри мо ҳам мисли он зич ва баланд шавад.
	if not map_loaded:
		return
	var path: String = "res://City/ref_city.glb"
	if not ResourceLoader.exists(path):
		return
	await get_tree().physics_frame
	await get_tree().physics_frame
	var packed: PackedScene = load(path)
	if packed == null:
		return
	var template: Node = packed.instantiate()
	var towers: Array = []
	var blocks: Array = []
	for node in template.find_children("*", "MeshInstance3D", true, false):
		var mi := node as MeshInstance3D
		if mi == null or mi.mesh == null:
			continue
		if mi.name.begins_with("Tower_"):
			towers.append(mi)
		elif mi.name.begins_with("Block_") or mi.name.begins_with("Town_house_"):
			blocks.append(mi)
	if towers.is_empty() and blocks.is_empty():
		template.free()
		return
	var world: World3D = get_world_3d()
	var rng := RandomNumberGenerator.new()
	rng.seed = 2027
	# [ҷой, баландӣ, гардиш, манора?] — қатори дуюм паси хиёбон ва
	# атрофи марказ, мисли downtown-и намуна. Аз роҳҳо дур.
	var spots: Array = []
	for z in [-98.0, -64.0, -30.0, 68.0, 100.0]:
		spots.append([Vector3(60.0, 0, z), rng.randf_range(52.0, 88.0), -PI * 0.5, true])
	for z in [-84.0, -36.0, 30.0, 82.0]:
		spots.append([Vector3(-58.0, 0, z), rng.randf_range(48.0, 80.0), PI * 0.5, true])
	for x in [-58.0, -6.0, 60.0]:
		spots.append([Vector3(x, 0, -104.0), rng.randf_range(55.0, 90.0), 0.0, true])
	for x in [-40.0, 8.0]:
		spots.append([Vector3(x, 0, 112.0), rng.randf_range(46.0, 72.0), PI, true])
	# Блокҳои миёна: квартал пур шавад, алаф байни қаторҳо намонад
	for z in [-88.0, -70.0, -38.0, -2.0, 62.0, 84.0]:
		spots.append([Vector3(52.0, 0, z), rng.randf_range(20.0, 28.0), -PI * 0.5, false])
	for z in [-92.0, -72.0, -40.0, 36.0, 64.0, 90.0]:
		spots.append([Vector3(-2.0, 0, z), rng.randf_range(18.0, 26.0), PI * 0.5, false])
	for z in [-66.0, -28.0, 26.0, 70.0]:
		spots.append([Vector3(-52.0, 0, z), rng.randf_range(18.0, 25.0), PI * 0.5, false])
	# Ҳалқаи дур: уфуқ холӣ намонад, мисли downtown-и намуна
	for z in [-120.0, -80.0, -40.0, 0.0, 40.0, 80.0, 120.0]:
		spots.append([Vector3(92.0, 0, z), rng.randf_range(40.0, 75.0), -PI * 0.5, true])
		spots.append([Vector3(-88.0, 0, z + 18.0), rng.randf_range(38.0, 70.0), PI * 0.5, true])
	for x in [-70.0, -30.0, 20.0, 70.0]:
		spots.append([Vector3(x, 0, -138.0), rng.randf_range(42.0, 78.0), 0.0, true])
		spots.append([Vector3(x + 14.0, 0, 140.0), rng.randf_range(40.0, 72.0), PI, true])
	var placed: int = 0
	var placed_centres: Array[Vector3] = []
	var ti: int = 0
	var bi: int = 0
	for spec in spots:
		var base_centre: Vector3 = spec[0]
		var target_h: float = maxf(17.0, roundf(float(spec[1]) / 3.4) * 3.4) # ошёнаҳои пурра, мисли намуна
		var is_tower: bool = bool(spec[3])
		var centre: Vector3 = base_centre
		var gy: float = 99.0
		var found: bool = false
		# Ҷой банд бошад, дар шабакаи 6 м ҷеғ мезанем — квартал пур шавад
		var attempts: Array[Vector3] = [Vector3.ZERO]
		for r in [6.0, 12.0, 18.0, 24.0]:
			for d in [Vector2(r, 0), Vector2(-r, 0), Vector2(0, r), Vector2(0, -r),
					Vector2(r, r), Vector2(-r, r), Vector2(r, -r), Vector2(-r, -r)]:
				attempts.append(Vector3(d.x, 0, d.y))
		for attempt in attempts:
			centre = base_centre + attempt
			var too_close: bool = false
			for pc in placed_centres:
				if Vector2(centre.x - pc.x, centre.z - pc.z).length() < 17.0:
					too_close = true
					break
			if too_close:
				continue
			if Vector2(centre.x - 37.5, centre.z + 33.6).length() < 24.0:
				continue
			if centre.x > 34.0 and centre.x < 78.0 and centre.z > 8.0 and centre.z < 52.0:
				continue
			# Хиёбони марказӣ (x 12..40, қаторҳои GLB ҳам) — бино дар роҳ не
			if centre.x > 8.0 and centre.x < 44.0:
				continue
			if not _clear_of_roads(world, centre, 5.5 if is_tower else 5.0):
				continue
			var occupied: bool = false
			for off in [Vector3.ZERO, Vector3(4, 0, 0), Vector3(-4, 0, 0), Vector3(0, 0, 4), Vector3(0, 0, -4)]:
				var q := PhysicsRayQueryParameters3D.create(
					centre + off + Vector3(0, 90, 0), centre + off + Vector3(0, -5, 0))
				var hit: Dictionary = world.direct_space_state.intersect_ray(q)
				if not hit.is_empty() and float((hit.position as Vector3).y) > 4.0:
					occupied = true
			if occupied:
				continue
			gy = _get_ground_height(centre, 99.0)
			if gy > 1.6 or gy < -1.0:
				continue
			found = true
			break
		if not found:
			continue
		var src: MeshInstance3D
		if is_tower and not towers.is_empty():
			src = towers[ti % towers.size()]
			ti += 3 # ҳар дафъа манораи дигар, мисли намуна гуногун
		elif not blocks.is_empty():
			src = blocks[bi % blocks.size()]
			bi += 2
		else:
			continue
		var aabb: AABB = src.get_aabb()
		if aabb.size.y < 1.0 or aabb.size.x < 1.0:
			continue
		var foot: float = 19.0 if is_tower else 16.0
		var sxz: float = foot / maxf(aabb.size.x, aabb.size.z)
		var sy: float = target_h / aabb.size.y
		var holder := Node3D.new()
		holder.name = "RefDowntown%d" % placed
		holder.position = Vector3(centre.x, gy + 0.10, centre.z)
		holder.rotation.y = float(spec[2]) # рост ба кӯча, каҷ не
		add_child(holder)
		var inst := src.duplicate() as MeshInstance3D
		inst.name = "RefBuilding"
		inst.transform = Transform3D.IDENTITY
		inst.scale = Vector3(sxz, sy, sxz)
		var c: Vector3 = aabb.get_center()
		inst.position = Vector3(-c.x * sxz, -aabb.position.y * sy, -c.z * sxz)
		inst.visibility_range_end = 520.0
		holder.add_child(inst)
		var body := StaticBody3D.new()
		var shape := CollisionShape3D.new()
		var col := BoxShape3D.new()
		col.size = Vector3(aabb.size.x * sxz, target_h, aabb.size.z * sxz)
		shape.shape = col
		shape.position = Vector3(0, target_h * 0.5, 0)
		body.add_child(shape)
		holder.add_child(body)
		# Сангфарш атрофи бино: квартал пур, алаф нест
		var apron := MeshInstance3D.new()
		apron.name = "RefApron%d" % placed
		var apron_mesh := BoxMesh.new()
		apron_mesh.size = Vector3(foot + 15.0, 0.10, foot + 15.0)
		apron.mesh = apron_mesh
		apron.material_override = _ground_material(_sidewalk_texture(), 3.0, 0.92, 0.0, 0.35)
		apron.position = Vector3(centre.x, gy + 0.05, centre.z)
		add_child(apron)
		placed_centres.append(centre)
		placed += 1
	template.free()
	print("REF_DOWNTOWN total ", placed)

func _create_dushanbe_buildings(map_loaded: bool) -> void:
	# Модели мустақили бинои Душанбе (City/Buildings/DushanbeBuilding.gd):
	# чанд нусха дар замини холӣ, пойгоҳ+5 м ҳошия бе роҳ/тротуар, рост
	# ба кӯча (гардиш танҳо 0/90/180/270), каҷ не.
	if not map_loaded:
		return
	await get_tree().physics_frame
	var world: World3D = get_world_3d()
	var shop_texts: Array[String] = ["МАҒОЗА", "КАФЕ", "ДОРУХОНА", "БОНК",
		"РЕСТОРАН", "БОЗОР", "МЕҲМОНХОНА", "КИНО"]
	var spots: Array = []
	for gx in range(-130, 131, 26):
		for gz in range(-130, 131, 26):
			var c := Vector3(float(gx), 0.0, float(gz))
			var dist: float = Vector2(c.x, c.z).length()
			if dist < 48.0 or dist > 128.0:
				continue
			# Пеш ба марказ, вале гардиш танҳо ба 90° рост — каҷ не
			var rot: float = round(atan2(c.x, c.z) / (PI * 0.5)) * PI * 0.5
			spots.append([c, rot, 4 + int(dist / 26.0) % 4,
				shop_texts[spots.size() % shop_texts.size()], dist])
	spots.sort_custom(func(a: Array, b: Array) -> bool: return float(a[4]) < float(b[4]))
	var wall_colors: Array[Color] = [Color(0.88, 0.78, 0.62), Color(0.84, 0.70, 0.58),
		Color(0.78, 0.82, 0.88), Color(0.88, 0.72, 0.64), Color(0.80, 0.84, 0.70)]
	var accents: Array[Color] = [Color(0.16, 0.55, 0.34), Color(0.75, 0.22, 0.18),
		Color(0.15, 0.38, 0.72), Color(0.85, 0.55, 0.14), Color(0.55, 0.25, 0.60)]
	var placed: int = 0
	var placed_at: Array[Vector3] = []
	for i in range(spots.size()):
		if placed >= 8:
			break
		var centre: Vector3 = spots[i][0]
		var w: float = 18.0
		var d: float = 12.0
		var half: float = maxf(w, d) * 0.5 + 8.0 # қаноти L ҳам дар ҳошия
		if not _clear_of_roads(world, centre, half):
			continue
		var clear: bool = true
		for probe in [centre, centre + Vector3(half, 0, half), centre + Vector3(-half, 0, half),
				centre + Vector3(half, 0, -half), centre + Vector3(-half, 0, -half)]:
			var gy: float = _get_ground_height(probe, 99.0)
			if gy > 1.6 or gy < -1.0:
				clear = false
		for other in placed_at:
			if Vector2(centre.x - other.x, centre.z - other.z).length() < 40.0:
				clear = false
		if not clear:
			continue
		var building: Node3D = DushanbeBuildingScript.new()
		building.name = "DushanbeBuilding%d" % placed
		building.set("floors", int(spots[i][2]))
		building.set("width", w)
		building.set("depth", d)
		building.set("wall_color", wall_colors[placed % wall_colors.size()])
		building.set("accent_color", accents[placed % accents.size()])
		building.set("shop_text", String(spots[i][3]))
		building.set("seed_value", placed + 1)
		building.set("variant", placed % 4) # 0 бом, 1 L, 2 зинапоя, 3 кунҷ+эркер
		building.position = Vector3(centre.x, _get_ground_height(centre, 0.0), centre.z)
		building.rotation.y = float(spots[i][1])
		add_child(building)
		placed_at.append(centre)
		placed += 1
		print("DUSHANBE_BUILDING placed ", building.position, " rot ", building.rotation.y)
	print("DUSHANBE_BUILDINGS total ", placed)

func _create_traffic_lights(map_loaded: bool) -> void:
	# Светофорҳо дар роҳи ҳақиқӣ: нуқтаи роҳи наздиктарин ба марказро меёбем
	var centre := Vector3.ZERO
	if map_loaded:
		await get_tree().physics_frame
		var world: World3D = get_world_3d()
		var best_dist: float = 1e9
		for gx in range(-200, 201, 8):
			for gz in range(-200, 201, 8):
				var probe := Vector3(float(gx), 2.0, float(gz))
				if WorldUtil.is_road(world, probe):
					var d: float = probe.length()
					if d < best_dist:
						best_dist = d
						centre = Vector3(probe.x, 0.0, probe.z)
	# Светофорҳо дар чорроҳаи хиёбони марказӣ (x=26, зебра z=-16):
	# ҷуфти хиёбон якҷоя, ҷуфти кӯчаи кундаланг баръакс — сурх/зард/сабз
	# Ҳар чорроҳаи шабакаи нав светофор дорад (Geniye: «светофорҳоро
	# ҳам»): ҷуфти амудӣ якҷоя, ҷуфти кундаланг баръакс, мошин дар
	# сурх меистад (VehicleController._red_light_ahead).
	var spots: Array = []
	for vi in range(GRID_VERTICAL_X.size()):
		for ci in range(GRID_HORIZONTAL_Z.size()):
			var vx: float = GRID_VERTICAL_X[vi]
			var cz: float = GRID_HORIZONTAL_Z[ci]
			var base_phase: float = float((vi + ci) % 4) * 4.0
			spots.append([Vector3(vx - 4.2, 0.0, cz + 5.0), PI, base_phase])
			spots.append([Vector3(vx + 4.2, 0.0, cz - 5.0), 0.0, base_phase])
			spots.append([Vector3(vx - 5.0, 0.0, cz - 4.2), -PI * 0.5, base_phase + 8.0])
			spots.append([Vector3(vx + 5.0, 0.0, cz + 4.2), PI * 0.5, base_phase + 8.0])
	print("TRAFFIC_LIGHTS total ", spots.size())
	for i in range(spots.size()):
		var light: Node3D = TrafficLightScript.new()
		light.name = "TrafficLight%d" % i
		light.position = spots[i][0]
		if map_loaded:
			light.position.y = _get_ground_height(light.position, 0.0)
		light.rotation.y = spots[i][1]
		light.set("phase_offset", spots[i][2])
		add_child(light)

# Ҳамаашро аз GLB копӣ кун (фармони Geniye 2027-01-01): дарахтон,
# чароғҳо ва светофорҳои худи ref_city.glb дар шабакаи роҳ.
# Светофор: корпуси GLB + чароғҳои коркунандаи мо (сурх ист).
func _create_ref_street_copy(map_loaded: bool) -> void:
	if not map_loaded or not ResourceLoader.exists("res://City/ref_city.glb"):
		return
	await get_tree().physics_frame
	var packed: PackedScene = load("res://City/ref_city.glb")
	if packed == null:
		return
	var template: Node = packed.instantiate()
	var tree_srcs: Array = []
	var lamp_src: MeshInstance3D = null
	var traffic_src: MeshInstance3D = null
	for node in template.find_children("*", "MeshInstance3D", true, false):
		var mi := node as MeshInstance3D
		if mi.mesh == null:
			continue
		if mi.name.begins_with("Tree_") and tree_srcs.size() < 12:
			tree_srcs.append(mi)
		elif mi.name.begins_with("Lamp_") and lamp_src == null:
			lamp_src = mi
		elif mi.name.begins_with("Traffic_light_") and traffic_src == null:
			traffic_src = mi
	var rng := RandomNumberGenerator.new()
	rng.seed = 4242
	var trees: int = 0
	var lamps: int = 0
	# Дарахтон: паси тротуар, дар роҳ не, назди чорроҳа не
	if not tree_srcs.is_empty():
		for vx in GRID_VERTICAL_X:
			var z: float = -116.0
			while z < 104.0:
				for side in [-1.0, 1.0]:
					var near_cross: bool = false
					for hz in GRID_HORIZONTAL_Z:
						if absf(z - hz) < 9.0:
							near_cross = true
					if near_cross:
						continue
					var src: MeshInstance3D = tree_srcs[(trees * 5) % tree_srcs.size()]
					var inst := src.duplicate() as MeshInstance3D
					inst.name = "RefTree%d" % trees
					inst.transform = Transform3D.IDENTITY
					var sc: float = rng.randf_range(0.9, 1.15)
					inst.scale = Vector3(sc, sc, sc)
					inst.rotation.y = rng.randf_range(0.0, TAU)
					inst.position = Vector3(vx + side * 6.9, 0.10, z + (4.0 if side > 0.0 else 0.0))
					inst.visibility_range_end = 280.0
					add_child(inst)
					trees += 1
				z += 16.0
		for hz in GRID_HORIZONTAL_Z:
			var x: float = -78.0
			while x < 78.0:
				for side in [-1.0, 1.0]:
					var near_cross2: bool = false
					for vx2 in GRID_VERTICAL_X:
						if absf(x - vx2) < 9.0:
							near_cross2 = true
					if near_cross2:
						continue
					var src2: MeshInstance3D = tree_srcs[(trees * 7) % tree_srcs.size()]
					var inst2 := src2.duplicate() as MeshInstance3D
					inst2.name = "RefTree%d" % trees
					inst2.transform = Transform3D.IDENTITY
					var sc2: float = rng.randf_range(0.9, 1.15)
					inst2.scale = Vector3(sc2, sc2, sc2)
					inst2.rotation.y = rng.randf_range(0.0, TAU)
					inst2.position = Vector3(x + (4.0 if side > 0.0 else 0.0), 0.10, hz + side * 6.9)
					inst2.visibility_range_end = 280.0
					add_child(inst2)
					trees += 1
				x += 16.0
	# Чароғҳои GLB дар канори роҳ
	if lamp_src != null:
		for vx in GRID_VERTICAL_X:
			var z2: float = -110.0
			var flip: float = 1.0
			while z2 < 104.0:
				var li := lamp_src.duplicate() as MeshInstance3D
				li.name = "RefLamp%d" % lamps
				li.transform = Transform3D.IDENTITY
				li.position = Vector3(vx + flip * 4.6, 0.12, z2)
				li.visibility_range_end = 280.0
				add_child(li)
				lamps += 1
				flip = -flip
				z2 += 28.0
	# Светофорҳои GLB: корпус иваз, чароғҳои сурх/зард/сабзи мо мемонанд
	var lights_done: int = 0
	if traffic_src != null:
		for light in get_tree().get_nodes_in_group("traffic_lights"):
			for child in light.get_children():
				if child.name in ["Pole", "Head"] or child is MeshInstance3D and (child as MeshInstance3D).mesh is BoxMesh:
					(child as Node3D).visible = false
			var gi := traffic_src.duplicate() as MeshInstance3D
			gi.name = "RefTrafficLight"
			gi.transform = Transform3D.IDENTITY
			# Сар GLB: x 3.2..3.6, y 4.75..5.85, панелҳо дар рӯи -Z
			# (марказ x=3.40, y=5.68/5.36/5.04). Гардиш PI: сар ба
			# тарафи роҳ (-X маҳаллӣ) ва рӯяш ба ронанда (+Z).
			# Кӯчаи кундаланг: роҳ +X маҳаллӣ аст — оина (scale.x<0).
			var vertical: bool = absf(sin(light.rotation.y)) < 0.5
			gi.scale = Vector3(0.8 if vertical else -0.8, 0.8, 0.8)
			gi.rotation.y = PI
			gi.position = Vector3(0, 0, 0)
			gi.visibility_range_end = 300.0
			light.add_child(gi)
			# Чароғҳои коркунанда аниқ болои панелҳои сари GLB,
			# на болои сутун (нуқтаи сурхи болои сутун ҳамин буд)
			var head_x: float = -2.72 if vertical else 2.72
			var lamp_y := {"Red": 4.54, "Yellow": 4.29, "Green": 4.03}
			for lamp_name in lamp_y:
				var lamp := light.get_node_or_null(lamp_name) as MeshInstance3D
				if lamp != null:
					lamp.position = Vector3(head_x, lamp_y[lamp_name], 0.16)
					lamp.scale = Vector3(0.8, 0.8, 0.8)
			lights_done += 1
	template.free()
	print("REF_STREET_COPY trees ", trees, " lamps ", lamps, " traffic ", lights_done)

func _create_pedestrians(map_loaded: bool) -> void:
	var ped_spawns: Array[Vector3] = []
	# 12 одам дар тротуари хиёбони марказӣ, 12 одам паҳн дар атрофи марказ
	for i in range(12):
		var side_x: float = 21.0 if i % 2 == 0 else 31.0
		ped_spawns.append(Vector3(side_x + randf_range(-0.8, 0.8), 0.5, -70.0 + float(i) * 8.5))
	for i in range(12):
		var angle: float = TAU * float(i) / 12.0
		var radius: float = 18.0 + 9.0 * float(i % 5)
		ped_spawns.append(Vector3(cos(angle) * radius, 0.5, sin(angle) * radius))
	for i in range(ped_spawns.size()):
		var ped: CharacterBody3D = PedestrianScript.new()
		ped.name = "Pedestrian%d" % i
		ped.position = ped_spawns[i]
		if map_loaded:
			ped.position.y = _get_ground_height(ped.position, ped.position.y) + 0.9
		add_child(ped)

func _create_enemies(map_loaded: bool) -> void:
	var enemy_spawns: Array[Vector3] = [
		Vector3(16.0, 0.5, 30.0),
		Vector3(-18.0, 0.5, 35.0),
		Vector3(20.0, 0.5, -28.0),
		Vector3(-22.0, 0.5, -35.0),
	]
	for i in range(enemy_spawns.size()):
		var enemy: CharacterBody3D = EnemyScript.new()
		enemy.name = "Enemy%d" % i
		enemy.position = enemy_spawns[i]
		if map_loaded:
			enemy.position.y = _get_ground_height(enemy.position, enemy.position.y) + 0.9
		add_child(enemy)

func _create_street_lamps_and_markings(map_loaded: bool) -> void:
	# Чароғҳои кӯча дар канори роҳи ҳақиқӣ + хатҳои сафеди роҳ (мисли GTA)
	if not map_loaded:
		return
	await get_tree().physics_frame
	var world: World3D = get_world_3d()
	var pole_mat := _standard_material(Color(0.22, 0.24, 0.27), 0.6, 0.4)
	var head_mat := StandardMaterial3D.new()
	head_mat.albedo_color = Color(1.0, 0.85, 0.55)
	head_mat.emission_enabled = true
	head_mat.emission = Color(1.0, 0.78, 0.42)
	head_mat.emission_energy_multiplier = 3.5
	head_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	var dash_mat: Material = _ref_material("Lane_lines", 1.0)
	var yellow_mat: Material = _ref_material("Lane_lines", 1.0)
	var lamps: int = 0
	var dashes: int = 0
	var zebras: int = 0
	# Аз марказ ба берун: лимити хатҳо аввал ба як тараф тамом нашавад,
	# вагарна асфалти тарафи дигар бехат мемонад
	var grid: Array[Vector2i] = []
	for gx0 in range(-240, 241, 8):
		for gz0 in range(-240, 241, 8):
			grid.append(Vector2i(gx0, gz0))
	grid.sort_custom(func(a: Vector2i, b: Vector2i) -> bool:
		return a.length_squared() < b.length_squared())
	for cell in grid:
		var gx: int = cell.x
		var gz: int = cell.y
		if true:
			var probe := Vector3(float(gx), 2.0, float(gz))
			if not WorldUtil.is_road(world, probe):
				continue
			var dir: Vector3 = WorldUtil.road_direction(world, probe)
			var side := Vector3(-dir.z, 0.0, dir.x)
			# Мисли акси намуна: хати дугонаи сафед дар мобайн, зарди канор,
			# зебра дар чорроҳа
			if dashes < 1500 and WorldUtil.is_road(world, probe + side * 1.6) and WorldUtil.is_road(world, probe - side * 1.6):
				var gy: float = _get_ground_height(probe, 0.0) + 0.04
				var rot_y: float = atan2(dir.x, dir.z)
				for off in [-0.24, 0.24]:
					var line := MeshInstance3D.new()
					line.name = "RoadLine%d" % dashes
					var lb := BoxMesh.new()
					lb.size = Vector3(0.16, 0.02, 7.6)
					line.mesh = lb
					line.material_override = dash_mat
					var lp: Vector3 = probe + side * off
					line.position = Vector3(lp.x, gy, lp.z)
					line.rotation.y = rot_y
					add_child(line)
					dashes += 1
				for off in [-4.8, 4.8]:
					var ep: Vector3 = probe + side * off
					# Хати зард танҳо дар канори ҳақиқии асфалт, на миёни роҳи васеъ
					if not WorldUtil.is_road(world, ep) or WorldUtil.is_road(world, ep + side * signf(off) * 1.6):
						continue
					var edge := MeshInstance3D.new()
					edge.name = "RoadEdge%d" % dashes
					var eb := BoxMesh.new()
					eb.size = Vector3(0.18, 0.02, 7.6)
					edge.mesh = eb
					edge.material_override = yellow_mat
					edge.position = Vector3(ep.x, gy, ep.z)
					edge.rotation.y = rot_y
					add_child(edge)
					dashes += 1
				# Зебра: роҳ дар ҳар чор самт = чорроҳа
				if zebras < 24 and WorldUtil.is_road(world, probe + dir * 9.0) and WorldUtil.is_road(world, probe - dir * 9.0) and WorldUtil.is_road(world, probe + side * 7.0) and WorldUtil.is_road(world, probe - side * 7.0):
					for k in range(-4, 5):
						var stripe := MeshInstance3D.new()
						stripe.name = "Zebra%d_%d" % [zebras, k + 4]
						var sb := BoxMesh.new()
						sb.size = Vector3(0.7, 0.025, 3.2)
						stripe.mesh = sb
						stripe.material_override = dash_mat
						var sp: Vector3 = probe + side * (float(k) * 1.15) + dir * 6.0
						stripe.position = Vector3(sp.x, gy + 0.01, sp.z)
						stripe.rotation.y = rot_y
						add_child(stripe)
					zebras += 1
			# Чароғ: дар канор, на дар роҳ; танҳо ҳар дуюм нуқта
			if lamps >= 48 or (gx / 8 + gz / 8) % 4 != 0:
				continue
			var spot: Vector3 = probe + side * 6.5
			if WorldUtil.is_road(world, spot):
				spot = probe - side * 6.5
				if WorldUtil.is_road(world, spot):
					continue
			var lamp := Node3D.new()
			lamp.name = "StreetLamp%d" % lamps
			lamp.position = Vector3(spot.x, _get_ground_height(spot, 0.0), spot.z)
			lamp.look_at_from_position(lamp.position, Vector3(probe.x, lamp.position.y, probe.z), Vector3.UP)
			var pole := MeshInstance3D.new()
			var pole_mesh := CylinderMesh.new()
			pole_mesh.top_radius = 0.07
			pole_mesh.bottom_radius = 0.11
			pole_mesh.height = 6.0
			pole.mesh = pole_mesh
			pole.material_override = pole_mat
			pole.position.y = 3.0
			lamp.add_child(pole)
			var arm := MeshInstance3D.new()
			var arm_mesh := BoxMesh.new()
			arm_mesh.size = Vector3(0.07, 0.07, 1.4)
			arm.mesh = arm_mesh
			arm.material_override = pole_mat
			arm.position = Vector3(0.0, 5.95, -0.65)
			lamp.add_child(arm)
			var head := MeshInstance3D.new()
			var head_mesh := BoxMesh.new()
			head_mesh.size = Vector3(0.26, 0.10, 0.65)
			head.mesh = head_mesh
			head.material_override = head_mat
			head.position = Vector3(0.0, 5.90, -1.30)
			lamp.add_child(head)
			add_child(lamp)
			lamps += 1
	# Роҳи марказӣ (x~26): хатҳоро дақиқ дар мобайни асфалт мегузорем
	for gz in range(-96, 57, 8):
		var min_x: float = 1e9
		var max_x: float = -1e9
		for gx in range(14, 41, 2):
			if WorldUtil.is_road(world, Vector3(float(gx), 2.0, float(gz))):
				min_x = minf(min_x, float(gx))
				max_x = maxf(max_x, float(gx))
		if max_x - min_x < 3.0:
			continue
		var cx: float = (min_x + max_x) * 0.5
		var gy2: float = _get_ground_height(Vector3(cx, 0.0, float(gz)), 0.0) + 0.05
		for spec in [[cx - 0.24, dash_mat], [cx + 0.24, dash_mat], [min_x + 0.5, yellow_mat], [max_x - 0.5, yellow_mat]]:
			var ln := MeshInstance3D.new()
			ln.name = "CentreRoadLine%d" % dashes
			var lmesh := BoxMesh.new()
			lmesh.size = Vector3(0.16, 0.02, 7.6)
			ln.mesh = lmesh
			ln.material_override = spec[1]
			ln.position = Vector3(spec[0], gy2, float(gz))
			add_child(ln)
			dashes += 1
		if gz == -16:
			var k: int = 0
			var sx: float = min_x + 0.8
			while sx < max_x - 0.4:
				var st := MeshInstance3D.new()
				st.name = "CentreZebra%d" % k
				var smesh := BoxMesh.new()
				smesh.size = Vector3(0.65, 0.025, 3.0)
				st.mesh = smesh
				st.material_override = dash_mat
				st.position = Vector3(sx, gy2 + 0.01, float(gz))
				add_child(st)
				sx += 1.15
				k += 1
			zebras += 1
	# Хиёбони марказӣ мисли акси намуна: асфалти торик, тротуари равшан,
	# хати дугонаи сафед, канори зард, зебра
	var avenue_mat := _ref_material("Road", 8.0)
	var walk_mat := _ref_material("Sidewalks", 4.0)
	var av := MeshInstance3D.new()
	av.name = "CentreAvenue"
	var av_mesh := BoxMesh.new()
	av_mesh.size = Vector3(7.0, 0.08, 252.0)
	av.mesh = av_mesh
	av.material_override = avenue_mat
	av.position = Vector3(26.0, 0.06, -10.0)
	add_child(av)
	# Хиёбон барои AI роҳи ҳақиқӣ аст: мошинҳо дар он пайдо мешаванд ва хатро нигоҳ медоранд
	var av_body := StaticBody3D.new()
	av_body.name = "Road_Asphalt_Avenue"
	var av_col := CollisionShape3D.new()
	var av_shape := BoxShape3D.new()
	av_shape.size = Vector3(7.0, 0.08, 252.0)
	av_col.shape = av_shape
	av_body.add_child(av_col)
	av_body.position = av.position
	add_child(av_body)
	for wx in [21.0, 31.0]:
		var walk := MeshInstance3D.new()
		walk.name = "CentreSidewalk"
		var w_mesh := BoxMesh.new()
		w_mesh.size = Vector3(3.0, 0.14, 252.0)
		walk.mesh = w_mesh
		walk.material_override = walk_mat
		walk.position = Vector3(wx, 0.07, -10.0)
		add_child(walk)
		var walk_body := StaticBody3D.new()
		walk_body.name = "Sidewalk_Avenue"
		var walk_col := CollisionShape3D.new()
		var walk_shape := BoxShape3D.new()
		walk_shape.size = Vector3(3.0, 0.14, 252.0)
		walk_col.shape = walk_shape
		walk_body.add_child(walk_col)
		walk_body.position = walk.position
		add_child(walk_body)
	for spec2 in [[25.76, dash_mat], [26.24, dash_mat], [23.0, yellow_mat], [29.0, yellow_mat]]:
		var cl := MeshInstance3D.new()
		cl.name = "AvenueLine"
		var c_mesh := BoxMesh.new()
		c_mesh.size = Vector3(0.18, 0.03, 250.0)
		cl.mesh = c_mesh
		cl.material_override = spec2[1]
		cl.position = Vector3(spec2[0], 0.12, -10.0)
		add_child(cl)
	for zz in [-88.0, -52.0, -16.0, 12.0, 48.0, 84.0]:
		var sx2: float = 23.0
		while sx2 < 29.4:
			var zst := MeshInstance3D.new()
			zst.name = "AvenueZebra"
			var z_mesh := BoxMesh.new()
			z_mesh.size = Vector3(0.7, 0.03, 3.2)
			zst.mesh = z_mesh
			zst.material_override = dash_mat
			zst.position = Vector3(sx2, 0.13, zz)
			add_child(zst)
			sx2 += 1.2
		zebras += 1

	# Биноҳои канори хиёбон мисли шаҳри Душанбе: фасади равшан (сафед,
	# қаймоқӣ, гулобӣ), тирезаҳои кабуд, балкон, қабати якум мағоза бо
	# лавҳаи тоҷикӣ. Аз тротуар 1.4 м дур — бино дар роҳ/тротуар нест.
	var row_colors: Array[Color] = [Color(0.93, 0.80, 0.64), Color(0.90, 0.72, 0.66), Color(0.88, 0.82, 0.68), Color(0.91, 0.76, 0.58), Color(0.86, 0.70, 0.62), Color(0.89, 0.84, 0.70)] # гарм, мисли Душанбе/акси намуна, на хокистарии пажмурда
	var row_signs: Array[String] = ["МАҒОЗА", "КАФЕ", "ДОРУХОНА", "БОЗОР", "РЕСТОРАН", "БОНК"]
	var row_detail_mat := StandardMaterial3D.new()
	row_detail_mat.vertex_color_use_as_albedo = true
	row_detail_mat.roughness = 0.85
	# Қуттиҳои кӯҳнаи AvenueBuilding НЕСТ шуданд: ҷойи онҳоро қаторҳои
	# GLB-и Geniye гирифтанд (Geniye: «Безеб шуд», қуттиҳоро нобуд кун).
	for side_i in range(0):
		var side_sign: float = 1.0 if side_i == 0 else -1.0
		for bi in range(3):
			var bh: float = [18.0, 21.0, 18.0][bi]
			var bz: float = [-38.0, -17.0, 4.0][bi]
			var bld := MeshInstance3D.new()
			bld.name = "AvenueBuilding%d_%d" % [side_i, bi]
			var bmesh := BoxMesh.new()
			bmesh.size = Vector3(12.0, bh, 18.0)
			bld.mesh = bmesh
			var ftex: Dictionary = _facade_textures(row_colors[side_i * 3 + bi], 7100 + (side_i * 3 + bi) * 17)
			var fmat := StandardMaterial3D.new()
			fmat.albedo_texture = ImageTexture.create_from_image(ftex["albedo"])
			fmat.emission_enabled = true
			fmat.emission = Color.WHITE
			fmat.emission_texture = ImageTexture.create_from_image(ftex["emission"])
			fmat.emission_energy_multiplier = 0.7
			fmat.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
			fmat.uv1_scale = Vector3(4.5, bh / 6.0, 1.0)
			fmat.texture_repeat = 1
			fmat.roughness = 0.68
			# Чуқурии ҳақиқӣ: тиреза/пилястр дар рӯшноӣ соя медиҳанд
			var nimg: Image = (ftex["height"] as Image).duplicate()
			nimg.bump_map_to_normal_map(2.2)
			fmat.normal_enabled = true
			fmat.normal_texture = ImageTexture.create_from_image(nimg)
			fmat.normal_scale = 1.1
			bld.material_override = fmat
			bld.position = Vector3(26.0 + side_sign * 13.9, bh * 0.5, bz)
			add_child(bld)
			var bbody := StaticBody3D.new()
			var bshape := CollisionShape3D.new()
			var bbox := BoxShape3D.new()
			bbox.size = bmesh.size
			bshape.shape = bbox
			bbody.add_child(bshape)
			bld.add_child(bbody)
			var roof2 := MeshInstance3D.new()
			var rmesh := BoxMesh.new()
			rmesh.size = Vector3(12.7, 0.55, 18.7)
			roof2.mesh = rmesh
			roof2.material_override = _standard_material(row_colors[side_i * 3 + bi].darkened(0.18), 0.9, 0.0)
			roof2.position.y = bh * 0.5 + 0.1
			bld.add_child(roof2)
			var awn := MeshInstance3D.new()
			var amesh := BoxMesh.new()
			amesh.size = Vector3(0.9, 0.12, 13.4)
			awn.mesh = amesh
			awn.material_override = _standard_material([Color(0.72,0.22,0.18), Color(0.16,0.5,0.34), Color(0.15,0.38,0.72)][bi], 0.8, 0.0)
			awn.position = Vector3(-side_sign * 6.45, -bh * 0.5 + 2.75, 0.0)
			awn.rotation.z = side_sign * 0.22
			bld.add_child(awn)
			# Балконҳои фасади хиёбон (мисли Душанбе) — MultiMesh, сабук
			var rtf: Array = []
			var rcol: Array = []
			var face_x: float = -side_sign * 6.0
			var floors_i: int = int(bh / 3.0)
			for f in range(1, floors_i):
				for c in range(5):
					var cz: float = -6.0 + float(c) * 3.0
					var slab_y: float = -bh * 0.5 + float(f) * 3.0
					_detail_add(rtf, rcol, Transform3D.IDENTITY, Vector3(face_x - side_sign * 0.55, slab_y, cz),
						Vector3(1.1, 0.18, 2.45), Color(0.78, 0.72, 0.64))
					_detail_add(rtf, rcol, Transform3D.IDENTITY, Vector3(face_x - side_sign * 1.05, slab_y + 0.32, cz),
						Vector3(0.09, 0.50, 2.45), Color(0.30, 0.36, 0.40))
					_detail_add(rtf, rcol, Transform3D.IDENTITY, Vector3(face_x - side_sign * 1.05, slab_y + 0.62, cz),
						Vector3(0.13, 0.08, 2.5), Color(0.42, 0.46, 0.50))
					# Панҷараи паҳлӯи балкон — тахтаи ҳамвор не, ҳаҷм дорад
					for rail_side in [-1.18, 1.18]:
						_detail_add(rtf, rcol, Transform3D.IDENTITY, Vector3(face_x - side_sign * 0.55, slab_y + 0.36, cz + rail_side),
							Vector3(1.05, 0.55, 0.08), Color(0.30, 0.36, 0.40))
			# Карниз, цоколи сангӣ, пилястри кунҷҳо — ҳаҷми ҳақиқӣ
			var trim_c: Color = row_colors[side_i * 3 + bi].lightened(0.16)
			_detail_add(rtf, rcol, Transform3D.IDENTITY, Vector3(face_x - side_sign * 0.35, bh * 0.5 - 0.35, 0.0),
				Vector3(0.7, 0.55, 18.4), trim_c)
			_detail_add(rtf, rcol, Transform3D.IDENTITY, Vector3(face_x - side_sign * 0.22, -bh * 0.5 + 0.55, 0.0),
				Vector3(0.45, 1.1, 18.2), Color(0.42, 0.40, 0.38))
			for pz in [-8.7, 8.7]:
				_detail_add(rtf, rcol, Transform3D.IDENTITY, Vector3(face_x - side_sign * 0.28, 0.0, pz),
					Vector3(0.55, bh - 1.0, 0.7), trim_c)
			# Мағозаи шишагии ҳақиқӣ дар қабати якум: дохили гарми равшан,
			# рафҳо бо мол, дар, чорчӯбаи торик ва цоколи сангӣ — на девори
			# ҳамвори кабуд. Ҳама дар ҳамон MultiMesh, барои телефон сабук.
			var ground_y: float = -bh * 0.5
			var frame_c := Color(0.15, 0.17, 0.19)
			var interior_cols: Array[Color] = [Color(0.98, 0.82, 0.56), Color(0.96, 0.76, 0.52), Color(0.93, 0.85, 0.64)]
			var product_cols: Array[Color] = [Color(0.62, 0.34, 0.30), Color(0.38, 0.55, 0.40), Color(0.76, 0.62, 0.38), Color(0.42, 0.55, 0.70), Color(0.80, 0.78, 0.72)]
			_detail_add(rtf, rcol, Transform3D.IDENTITY, Vector3(face_x - side_sign * 0.10, ground_y + 0.18, 0.0),
				Vector3(0.20, 0.36, 13.0), Color(0.46, 0.45, 0.43))
			for bay in range(6):
				var bay_z: float = -5.42 + float(bay) * 2.17
				var is_door: bool = bay == 2
				var panel_c: Color = Color(0.16, 0.34, 0.46) if is_door else interior_cols[(bi + bay) % interior_cols.size()]
				_detail_add(rtf, rcol, Transform3D.IDENTITY, Vector3(face_x - side_sign * 0.07, ground_y + 1.48, bay_z),
					Vector3(0.14, 2.24, 1.95), panel_c)
				if is_door:
					_detail_add(rtf, rcol, Transform3D.IDENTITY, Vector3(face_x - side_sign * 0.18, ground_y + 1.48, bay_z),
						Vector3(0.08, 2.24, 0.10), frame_c)
					_detail_add(rtf, rcol, Transform3D.IDENTITY, Vector3(face_x - side_sign * 0.34, ground_y + 1.05, bay_z + 0.22),
						Vector3(0.07, 0.52, 0.07), Color(0.85, 0.86, 0.88))
					_detail_add(rtf, rcol, Transform3D.IDENTITY, Vector3(face_x - side_sign * 0.16, ground_y + 0.52, bay_z),
						Vector3(0.06, 0.30, 1.80), Color(0.55, 0.57, 0.60))
				else:
					for shelf in range(3):
						var shelf_y: float = ground_y + 0.78 + float(shelf) * 0.62
						_detail_add(rtf, rcol, Transform3D.IDENTITY, Vector3(face_x - side_sign * 0.17, shelf_y, bay_z),
							Vector3(0.10, 0.07, 1.75), Color(0.42, 0.28, 0.18))
						for p in range(5):
							_detail_add(rtf, rcol, Transform3D.IDENTITY,
								Vector3(face_x - side_sign * 0.18, shelf_y + 0.19, bay_z - 0.68 + float(p) * 0.34),
								Vector3(0.12, 0.30, 0.20), product_cols[(bay + p + shelf + bi) % product_cols.size()])
					# Тобиши шиша: тасмаи равшани нишеб болои витрина
					_detail_add(rtf, rcol, Transform3D.IDENTITY, Vector3(face_x - side_sign * 0.25, ground_y + 2.05, bay_z),
						Vector3(0.04, 0.15, 1.45), Color(0.78, 0.90, 0.98), 0.45)
			for m in range(7):
				_detail_add(rtf, rcol, Transform3D.IDENTITY, Vector3(face_x - side_sign * 0.13, ground_y + 1.42, -6.5 + float(m) * 2.17),
					Vector3(0.22, 2.45, 0.14), frame_c)
			_detail_add(rtf, rcol, Transform3D.IDENTITY, Vector3(face_x - side_sign * 0.13, ground_y + 2.62, 0.0),
				Vector3(0.22, 0.16, 13.1), frame_c)
			_detail_add(rtf, rcol, Transform3D.IDENTITY, Vector3(face_x - side_sign * 0.13, ground_y + 0.38, 0.0),
				Vector3(0.22, 0.10, 13.1), frame_c)
			# Лавҳаи тоҷикӣ болои мағоза
			var sign_board := MeshInstance3D.new()
			var sb_mesh := BoxMesh.new()
			sb_mesh.size = Vector3(0.18, 1.15, 10.5)
			sign_board.mesh = sb_mesh
			sign_board.material_override = _standard_material(Color(0.94, 0.90, 0.82), 0.5, 0.0)
			sign_board.position = Vector3(face_x - side_sign * 0.22, -bh * 0.5 + 3.55, 0.0)
			bld.add_child(sign_board)
			var sign_label := Label3D.new()
			sign_label.text = row_signs[side_i * 3 + bi]
			sign_label.font_size = 160
			sign_label.pixel_size = 0.0052
			sign_label.modulate = [Color(0.62, 0.14, 0.11), Color(0.08, 0.42, 0.26), Color(0.08, 0.26, 0.58)][bi]
			sign_label.outline_size = 12
			sign_label.outline_modulate = Color(0.94, 0.90, 0.82)
			sign_label.position = Vector3(face_x - side_sign * 0.36, -bh * 0.5 + 3.55, 0.0)
			sign_label.double_sided = false
			sign_label.rotation.y = -side_sign * PI * 0.5
			bld.add_child(sign_label)
			# Шишаи шаффофи витрина болои рафҳо — мағоза мисли мағоза дида шавад
			var glass := MeshInstance3D.new()
			var glass_mesh := BoxMesh.new()
			glass_mesh.size = Vector3(0.05, 2.24, 12.9)
			glass.mesh = glass_mesh
			var glass_mat := StandardMaterial3D.new()
			glass_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			glass_mat.albedo_color = Color(0.32, 0.54, 0.72, 0.46)
			glass_mat.roughness = 0.12
			glass_mat.metallic = 0.15
			glass.material_override = glass_mat
			glass.position = Vector3(face_x - side_sign * 0.28, ground_y + 1.48, 0.0)
			bld.add_child(glass)
			bld.add_child(_make_detail_multimesh("AvenueBalconies", rtf, rcol, row_detail_mat))
	print("LAMPS ", lamps, " DASHES ", dashes, " ZEBRAS ", zebras)

# --- Деталҳои 3D-и биноҳо: ҳама дар MultiMesh ҷамъ мешаванд (як draw call) ---
func _detail_add(list: Array, colors: Array, bt: Transform3D, pos: Vector3, size: Vector3, color: Color, rot_x: float = 0.0) -> void:
	var basis := Basis(Vector3.RIGHT, rot_x).scaled(size)
	list.append(bt * Transform3D(basis, pos))
	colors.append(color)

func _make_detail_multimesh(mesh_name: String, transforms: Array, colors: Array, mat: Material) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	var box := BoxMesh.new()
	box.size = Vector3.ONE
	mm.mesh = box
	mm.instance_count = transforms.size()
	for i in range(transforms.size()):
		mm.set_instance_transform(i, transforms[i])
		mm.set_instance_color(i, colors[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.name = mesh_name
	mmi.multimesh = mm
	mmi.material_override = mat
	return mmi


# Текстураи алаф: сабзи зинда бо доғҳои табиӣ ва алафчаҳои хурд,
# даврӣ (бе дарз) — замин дигар қумӣ/ҳамвор нест.
func _grass_texture() -> ImageTexture:
	var size: int = 256
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261230
	var periods: Array[int] = [4, 8, 16, 32]
	var grids: Array = []
	for period in periods:
		var grid: Array[float] = []
		for i in range(period * period):
			grid.append(rng.randf())
		grids.append(grid)
	var deep := Color(0.09, 0.18, 0.06)
	var mid := Color(0.16, 0.29, 0.11)
	var light := Color(0.30, 0.41, 0.18)
	var dry := Color(0.36, 0.39, 0.17)
	for y in range(size):
		for x in range(size):
			var n: float = 0.0
			var amp: float = 0.5
			for o in range(periods.size()):
				var period: int = periods[o]
				var grid: Array = grids[o]
				var fx: float = float(x) / float(size) * float(period)
				var fy: float = float(y) / float(size) * float(period)
				var x0: int = int(fx) % period
				var y0: int = int(fy) % period
				var x1: int = (x0 + 1) % period
				var y1: int = (y0 + 1) % period
				var tx: float = fx - floor(fx)
				var ty: float = fy - floor(fy)
				tx = tx * tx * (3.0 - 2.0 * tx)
				ty = ty * ty * (3.0 - 2.0 * ty)
				var v: float = lerpf(lerpf(grid[y0 * period + x0], grid[y0 * period + x1], tx),
					lerpf(grid[y1 * period + x0], grid[y1 * period + x1], tx), ty)
				n += v * amp
				amp *= 0.55
			var col: Color = deep.lerp(mid, clampf(n * 1.6, 0.0, 1.0))
			if n > 0.62:
				col = col.lerp(light, clampf((n - 0.62) * 2.2, 0.0, 1.0))
			if n < 0.30:
				col = col.lerp(dry, 0.25)
			img.set_pixel(x, y, col)
	# Алафчаҳои хурд: хатчаҳои торик/равшан
	for i in range(11000):
		var bx: int = rng.randi_range(0, size - 1)
		var by: int = rng.randi_range(0, size - 3)
		var blade: Color = light.lightened(rng.randf_range(-0.05, 0.18)) if rng.randf() < 0.55 else deep.darkened(rng.randf_range(0.0, 0.25))
		img.set_pixel(bx, by, blade)
		img.set_pixel(bx, by + 1, blade.darkened(0.12))
		img.set_pixel(bx, by + 2, blade.darkened(0.22))
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)

# Асфалти ҳақиқӣ мисли акси намуна: хокистарии торик (кабуд не),
# сангчаҳои майда, доғҳои тар ва тарқишҳои борик. Даврӣ, бе дарз.
var _asphalt_tex: Texture2D = null
func _asphalt_texture() -> Texture2D:
	if _asphalt_tex != null:
		return _asphalt_tex
	var size: int = 256
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 777001
	# Доғҳои калон (тар/хушк) — value noise даврӣ
	var period: int = 8
	var grid: Array[float] = []
	for i in range(period * period):
		grid.append(rng.randf())
	var dark := Color(0.09, 0.09, 0.10)
	var mid := Color(0.15, 0.15, 0.16)
	var wet := Color(0.07, 0.07, 0.08)
	for y in range(size):
		for x in range(size):
			var fx: float = float(x) / float(size) * float(period)
			var fy: float = float(y) / float(size) * float(period)
			var x0: int = int(fx) % period
			var y0: int = int(fy) % period
			var tx: float = fx - floor(fx)
			var ty: float = fy - floor(fy)
			tx = tx * tx * (3.0 - 2.0 * tx)
			ty = ty * ty * (3.0 - 2.0 * ty)
			var v: float = lerpf(lerpf(grid[y0 * period + x0], grid[y0 * period + (x0 + 1) % period], tx),
				lerpf(grid[((y0 + 1) % period) * period + x0], grid[((y0 + 1) % period) * period + (x0 + 1) % period], tx), ty)
			var col: Color = dark.lerp(mid, clampf(v * 1.5, 0.0, 1.0))
			if v < 0.34:
				col = col.lerp(wet, clampf((0.34 - v) * 2.4, 0.0, 0.85))
			img.set_pixel(x, y, col)
	# Сангчаҳо: нуқтаҳои равшан/торик
	for i in range(13000):
		var px: int = rng.randi_range(0, size - 1)
		var py: int = rng.randi_range(0, size - 1)
		var g: float = rng.randf_range(0.06, 0.26)
		if rng.randf() < 0.12:
			g = rng.randf_range(0.28, 0.38)
		img.set_pixel(px, py, Color(g, g, g * 1.02))
	# Тарқишҳои борики каҷ
	for c in range(7):
		var cx: float = rng.randf_range(0.0, float(size))
		var cy: float = rng.randf_range(0.0, float(size))
		var ang: float = rng.randf_range(0.0, TAU)
		for step in range(rng.randi_range(40, 110)):
			ang += rng.randf_range(-0.45, 0.45)
			cx += cos(ang) * 1.6
			cy += sin(ang) * 1.6
			var ix: int = int(cx) % size
			var iy: int = int(cy) % size
			if ix < 0: ix += size
			if iy < 0: iy += size
			img.set_pixel(ix, iy, Color(0.05, 0.05, 0.06))
	img.generate_mipmaps()
	_asphalt_tex = ImageTexture.create_from_image(img)
	return _asphalt_tex

# Тротуари плиткадор: плитаҳои хокистарӣ бо дарзи торик (2×2 дар текстура)
var _sidewalk_tex: Texture2D = null
func _sidewalk_texture() -> Texture2D:
	if _sidewalk_tex != null:
		return _sidewalk_tex
	var size: int = 256
	var img := Image.create(size, size, false, Image.FORMAT_RGBA8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 777002
	for y in range(size):
		for x in range(size):
			var slab: int = (x / 128) + (y / 128) * 2
			# Тротуари воқеӣ: хокистарии гарм, на сафеди дурахшон
			var base: float = 0.33 + float(slab) * 0.016
			var col := Color(base * 1.03, base, base * 0.92)
			# Дарз байни плитаҳо
			if x % 128 < 3 or y % 128 < 3:
				col = Color(0.23, 0.23, 0.22)
			elif x % 128 < 5 or y % 128 < 5:
				col = col.darkened(0.14)
			img.set_pixel(x, y, col)
	# Доғ ва сангчаи майда дар плита
	for i in range(9000):
		var px: int = rng.randi_range(0, size - 1)
		var py: int = rng.randi_range(0, size - 1)
		if px % 128 < 3 or py % 128 < 3:
			continue
		var cur: Color = img.get_pixel(px, py)
		img.set_pixel(px, py, cur.darkened(rng.randf_range(0.04, 0.20)) if rng.randf() < 0.7 else cur.lightened(0.08))
	img.generate_mipmaps()
	_sidewalk_tex = ImageTexture.create_from_image(img)
	return _sidewalk_tex

# Материали роҳ/тротуар бо текстураи triplanar (ҳар ҷо як хел, бе каҷӣ)
func _ground_material(tex: Texture2D, tile_m: float, rough: float, metallic: float, specular: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = tex
	m.albedo_color = Color.WHITE
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3(1.0 / tile_m, 1.0 / tile_m, 1.0 / tile_m)
	m.texture_repeat = 1
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	m.roughness = rough
	m.metallic = metallic
	m.metallic_specular = specular
	return m

# Текстураи фасад: як плитка = 12×12 м, 4×4 тиреза (қадами 3 м, ошёна 3 м).
# Тиреза чуқур: сояи дарунӣ, чаҳорчӯбаи сафед, шишаи градиентӣ бо акси осмон,
# парда, подоконник, кондиционер; байни тирезаҳо пилястр, байни ошёнаҳо тасма.
# Ҳамзамон харитаи баландӣ барои normal map — рӯшноӣ чуқуриро нишон медиҳад.
func _draw_window_room(img: Image, emit: Image, wx: int, wy: int, rng: RandomNumberGenerator, lit: bool) -> void:
	# Ҳар тиреза — ҳуҷраи ҳақиқӣ: девори қафо, шифт, фарш, мебел, баъзан одам.
	# Рӯзона шиша каме кабуд мемонад, то ҳуҷра аз паси шиша дида шавад.
	var walls: Array[Color] = [Color(0.62, 0.58, 0.50), Color(0.55, 0.60, 0.62), Color(0.66, 0.56, 0.46), Color(0.52, 0.56, 0.50), Color(0.60, 0.52, 0.55)]
	var wall: Color = walls[rng.randi_range(0, walls.size() - 1)]
	if lit:
		wall = Color(0.92, 0.78, 0.52)
	else:
		wall = wall.lerp(Color(rng.randf_range(0.16,0.34), rng.randf_range(0.40,0.58), rng.randf_range(0.62,0.82)), rng.randf_range(0.38,0.62)) # шишаи кабуди гуногун
	img.fill_rect(Rect2i(wx, wy, 26, 34), wall)
	# Шифт ва фарш (перспективаи ҳуҷра)
	img.fill_rect(Rect2i(wx, wy, 26, 4), wall.lightened(0.18))
	img.fill_rect(Rect2i(wx, wy + 27, 26, 7), Color(0.42, 0.32, 0.22) if lit else Color(0.30, 0.30, 0.34))
	img.fill_rect(Rect2i(wx, wy + 27, 26, 1), wall.darkened(0.25))
	# Чароғи шифтӣ
	img.fill_rect(Rect2i(wx + 12, wy + 4, 2, 3), wall.darkened(0.3))
	img.fill_rect(Rect2i(wx + 10, wy + 7, 6, 3), Color(1.0, 0.88, 0.60) if lit else wall.lightened(0.25))
	if lit:
		emit.fill_rect(Rect2i(wx + 9, wy + 6, 8, 5), Color(1.0, 0.76, 0.40))
		emit.fill_rect(Rect2i(wx, wy, 26, 34), Color(0.35, 0.24, 0.10))
	# Акс/телевизор дар девор
	if rng.randf() < 0.55:
		var px: int = wx + rng.randi_range(2, 15)
		img.fill_rect(Rect2i(px, wy + 12, 9, 7), Color(0.16, 0.18, 0.22))
		img.fill_rect(Rect2i(px + 1, wy + 13, 7, 5), Color(0.45, 0.62, 0.75) if rng.randf() < 0.5 else Color(0.70, 0.55, 0.40))
	# Мебел: диван ё шкаф + миз
	var dark: Color = wall.darkened(0.38)
	if rng.randf() < 0.5:
		img.fill_rect(Rect2i(wx + 2, wy + 21, 14, 6), dark) # диван
		img.fill_rect(Rect2i(wx + 2, wy + 19, 14, 3), dark.lightened(0.12))
		img.fill_rect(Rect2i(wx + 8, wy + 20, 1, 7), dark.darkened(0.2))
	else:
		img.fill_rect(Rect2i(wx + 17, wy + 11, 7, 16), dark) # шкаф
		img.fill_rect(Rect2i(wx + 20, wy + 11, 1, 16), dark.lightened(0.15))
	if rng.randf() < 0.6:
		img.fill_rect(Rect2i(wx + 3, wy + 24, 6, 1), dark) # миз
		img.fill_rect(Rect2i(wx + 4, wy + 25, 1, 3), dark)
		img.fill_rect(Rect2i(wx + 7, wy + 25, 1, 3), dark)
	# Растании хонагӣ
	if rng.randf() < 0.3:
		img.fill_rect(Rect2i(wx + 21, wy + 24, 3, 3), Color(0.55, 0.32, 0.20))
		img.fill_rect(Rect2i(wx + 20, wy + 19, 5, 5), Color(0.22, 0.45, 0.24))
	# Одам дар баъзе ҳуҷраҳо (силуэт)
	if rng.randf() < 0.28:
		var ox: int = wx + rng.randi_range(5, 18)
		var cloth: Color = Color(rng.randf_range(0.2, 0.7), rng.randf_range(0.2, 0.5), rng.randf_range(0.3, 0.7))
		if not lit:
			cloth = cloth.lerp(Color(0.38, 0.48, 0.60), 0.3)
		img.fill_rect(Rect2i(ox, wy + 14, 3, 3), Color(0.80, 0.62, 0.48)) # сар
		img.fill_rect(Rect2i(ox - 1, wy + 17, 5, 6), cloth) # бадан
		img.fill_rect(Rect2i(ox, wy + 23, 1, 5), dark)
		img.fill_rect(Rect2i(ox + 2, wy + 23, 1, 5), dark)
	# Акси сабуки осмон дар шиша (ҳуҷраро намепӯшонад)
	if not lit:
		img.fill_rect(Rect2i(wx + 17, wy + 1, 6, 10), Color(0.62, 0.80, 0.94))
		img.fill_rect(Rect2i(wx + 13, wy + 11, 5, 8), Color(0.48, 0.68, 0.88))
		img.fill_rect(Rect2i(wx + 2, wy + 1, 4, 6), Color(0.55, 0.74, 0.90))

func _facade_textures(base: Color, seed_value: int) -> Dictionary:
	var img := Image.create(256, 256, false, Image.FORMAT_RGBA8)
	var emit := Image.create(256, 256, false, Image.FORMAT_RGBA8)
	var height_img := Image.create(256, 256, false, Image.FORMAT_RGBA8)
	img.fill(base)
	emit.fill(Color.BLACK)
	height_img.fill(Color(0.5, 0.5, 0.5))
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	# Ноҳамвории сабуки девор (ранги якранг = чоркунҷаи ҳамвор)
	for n in range(900):
		var nx: int = rng.randi_range(0, 254)
		var ny: int = rng.randi_range(0, 254)
		img.fill_rect(Rect2i(nx, ny, 2, 2), base.lightened(rng.randf_range(-0.09, 0.09)))
	for floor_i in range(4):
		for col in range(4):
			var cx: int = col * 64
			var cy: int = floor_i * 64
			# Панели ошёна каме дигарранг
			img.fill_rect(Rect2i(cx, cy, 64, 64), base.lightened(rng.randf_range(-0.06, 0.06)))
			# Пилястри амудӣ байни тирезаҳо: равшан + сояи канор
			img.fill_rect(Rect2i(cx, cy, 7, 64), base.lightened(0.10))
			img.fill_rect(Rect2i(cx + 7, cy, 2, 64), base.darkened(0.16))
			height_img.fill_rect(Rect2i(cx, cy, 7, 64), Color(0.68, 0.68, 0.68))
			# Тасмаи байни ошёнаҳо
			img.fill_rect(Rect2i(cx, cy + 59, 64, 2), base.lightened(0.08))
			img.fill_rect(Rect2i(cx, cy + 61, 64, 3), base.darkened(0.20))
			height_img.fill_rect(Rect2i(cx, cy + 61, 64, 3), Color(0.34, 0.34, 0.34))
			# Тиреза: чуқурии торик -> чаҳорчӯба -> шиша
			var wx: int = cx + 19
			var wy: int = cy + 13
			img.fill_rect(Rect2i(wx - 4, wy - 4, 34, 42), base.darkened(0.38))
			height_img.fill_rect(Rect2i(wx - 4, wy - 4, 34, 42), Color(0.16, 0.16, 0.16))
			img.fill_rect(Rect2i(wx - 2, wy - 2, 30, 38), Color(0.93, 0.91, 0.85))
			height_img.fill_rect(Rect2i(wx - 2, wy - 2, 30, 38), Color(0.72, 0.72, 0.72))
			var lit: bool = rng.randf() < 0.015
			_draw_window_room(img, emit, wx, wy, rng, lit)
			height_img.fill_rect(Rect2i(wx, wy, 26, 34), Color(0.28, 0.28, 0.28))
			# Парда дар баъзе тирезаҳо
			if rng.randf() < 0.20:
				var curtain_x: int = wx if rng.randf() < 0.5 else wx + 17
				img.fill_rect(Rect2i(curtain_x, wy, 9, 34), Color(0.90, 0.85, 0.74))
				img.fill_rect(Rect2i(curtain_x + 3, wy, 2, 34), Color(0.80, 0.74, 0.62))
				img.fill_rect(Rect2i(curtain_x + 6, wy, 2, 34), Color(0.84, 0.78, 0.67))
			# Чаҳорчӯбаи миёна (переплёт)
			img.fill_rect(Rect2i(wx + 12, wy, 2, 34), Color(0.93, 0.91, 0.85))
			img.fill_rect(Rect2i(wx, wy + 11, 26, 2), Color(0.93, 0.91, 0.85))
			# Подоконник + сояи зери он
			img.fill_rect(Rect2i(wx - 4, wy + 36, 34, 3), Color(0.88, 0.85, 0.78))
			img.fill_rect(Rect2i(wx - 4, wy + 39, 34, 3), base.darkened(0.30))
			height_img.fill_rect(Rect2i(wx - 4, wy + 36, 34, 3), Color(0.85, 0.85, 0.85))
			# Кондиционер зери баъзе тирезаҳо
			if rng.randf() < 0.34:
				var ax: int = wx + 14
				var ay: int = wy + 43
				img.fill_rect(Rect2i(ax + 1, ay + 2, 15, 10), base.darkened(0.35))
				img.fill_rect(Rect2i(ax, ay, 15, 10), Color(0.82, 0.83, 0.82))
				for vent in range(3):
					img.fill_rect(Rect2i(ax + 2, ay + 2 + vent * 3, 11, 1), Color(0.45, 0.47, 0.48))
				height_img.fill_rect(Rect2i(ax, ay, 15, 10), Color(0.80, 0.80, 0.80))
	return {"albedo": img, "emission": emit, "height": height_img}

func _create_box_city(map_loaded: bool) -> void:
	# «Boxes become a whole city» + амри аввалин «танҳо биноҳо реалистик»:
	# бино чоркунҷаи ҳамвор нест — балконҳои 3D бо панҷара, карниз, парапет,
	# пилястри кунҷҳо, цоколи сангӣ, мағоза бо соябон ва лавҳа, даромадгоҳ бо
	# козирёк, бом бо пентхаус/лифт ва кондиционерҳо. Ҷой танҳо дар замини
	# холии бе роҳ гирифта мешавад, то роҳҳои ҳақиқӣ банд нашаванд.
	if not map_loaded:
		return
	await get_tree().physics_frame
	var world: World3D = get_world_3d()
	var wall_colors: Array[Color] = [Color(0.88, 0.76, 0.58), Color(0.82, 0.62, 0.48),
		Color(0.68, 0.76, 0.86), Color(0.86, 0.68, 0.60), Color(0.74, 0.80, 0.66), Color(0.88, 0.74, 0.50)]
	var awning_colors: Array[Color] = [Color(0.75, 0.22, 0.18), Color(0.16, 0.55, 0.34),
		Color(0.15, 0.38, 0.72), Color(0.85, 0.55, 0.14), Color(0.55, 0.25, 0.60), Color(0.12, 0.55, 0.58)]
	var balcony_colors: Array[Color] = [Color(0.88, 0.86, 0.80), Color(0.45, 0.62, 0.64),
		Color(0.72, 0.58, 0.44), Color(0.80, 0.80, 0.82), Color(0.60, 0.68, 0.55)]
	# 6 маводи фасад муштарак — барои телефон сабук; андозаи тиреза бо
	# uv1_scale-и ҳар бино ба метрҳои ҳақиқӣ баробар мешавад (3 м қадам)
	var facade_mats: Array[StandardMaterial3D] = []
	for m in range(wall_colors.size()):
		var tex: Dictionary = _facade_textures(wall_colors[m], 900 + m * 31)
		var mat := StandardMaterial3D.new()
		mat.albedo_texture = ImageTexture.create_from_image(tex["albedo"])
		mat.emission_enabled = true
		mat.emission = Color.WHITE
		mat.emission_texture = ImageTexture.create_from_image(tex["emission"])
		mat.emission_energy_multiplier = 0.75
		mat.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
		var normal_img: Image = (tex["height"] as Image).duplicate()
		normal_img.bump_map_to_normal_map(1.6)
		mat.normal_enabled = true
		mat.normal_texture = ImageTexture.create_from_image(normal_img)
		mat.normal_scale = 0.9
		mat.roughness = 0.62
		mat.metallic = 0.06
		mat.metallic_specular = 0.65
		mat.texture_repeat = 1
		facade_mats.append(mat)
	var roof_mat := _standard_material(Color(0.32, 0.29, 0.27), 0.95, 0.0)
	var pad_mat := _standard_material(Color(0.52, 0.50, 0.46), 0.95, 0.0)
	# Деталҳо ҳар бино MultiMesh-и худро дорад: бинои берун аз экран
	# кашида намешавад — барои телефон сабуктар аз як MultiMesh-и шаҳрӣ
	var detail_mat := StandardMaterial3D.new()
	detail_mat.vertex_color_use_as_albedo = true
	detail_mat.roughness = 0.88
	var shop_mat := StandardMaterial3D.new()
	shop_mat.vertex_color_use_as_albedo = true
	shop_mat.emission_enabled = true
	shop_mat.emission = Color(1.0, 0.74, 0.40)
	shop_mat.emission_energy_multiplier = 0.12
	shop_mat.roughness = 0.35
	var total_details: int = 0
	var rng := RandomNumberGenerator.new()
	rng.seed = 2026
	var tower_spots: Array[Vector3] = [Vector3(-70, 0, -60), Vector3(80, 0, -70), Vector3(-90, 0, 40),
		Vector3(95, 0, 55), Vector3(-40, 0, -110), Vector3(45, 0, 110)]
	var placed: int = 0
	var cells: Array = []
	for gx in range(-340, 341, 34):
		for gz in range(-340, 341, 34):
			cells.append(Vector2i(gx, gz))
	for si in range(cells.size() - 1, 0, -1):
		var sj: int = rng.randi_range(0, si)
		var tmp: Vector2i = cells[si]
		cells[si] = cells[sj]
		cells[sj] = tmp
	for cell in cells:
		var gx: int = cell.x
		var gz: int = cell.y
		if placed >= 80:
			break
		var centre := Vector3(float(gx) + rng.randf_range(-3.0, 3.0), 0.0, float(gz) + rng.randf_range(-3.0, 3.0))
		var dist: float = Vector2(centre.x, centre.z).length()
		if dist < 130.0 or dist > 350.0:
			continue
		var near_tower: bool = false
		for t in tower_spots:
			if Vector2(centre.x - t.x, centre.z - t.z).length() < 40.0:
				near_tower = true
		if near_tower:
			continue
		# Андозаҳо ба модули 3 м: тиреза ва ошёна дар ҳама ҷо якхела
		var w: float = float(rng.randi_range(5, 7) * 3)
		var d: float = w
		# Ҳамаи пойгоҳ + 5 м ҳошия (тротуар) бе роҳ бошад: бино каҷ/дар
		# рӯи асфалт намонад
		var clear: bool = _clear_of_roads(world, centre, w * 0.5 + 5.0)
		var probes: Array[Vector3] = [centre,
			centre + Vector3(w * 0.5, 0, d * 0.5), centre + Vector3(-w * 0.5, 0, d * 0.5),
			centre + Vector3(w * 0.5, 0, -d * 0.5), centre + Vector3(-w * 0.5, 0, -d * 0.5)]
		for p in probes:
			var gy: float = _get_ground_height(p, 99.0)
			if gy > 1.6 or gy < -1.0:
				clear = false
				break
		for gp in glb_building_positions:
			if Vector2(centre.x - gp.x, centre.z - gp.z).length() < 38.0:
				clear = false # қуттӣ нест мешавад, GLB мемонад
		if not clear:
			continue
		# Баландӣ: назди марказ баландтар, мисли GTA; ба ошёнаҳои 3 м рост
		var height: float = clampf(round((rng.randf_range(14.0, 30.0) + (350.0 - dist) * 0.07) / 3.0) * 3.0, 12.0, 51.0)
		var floors: int = int(height / 3.0)
		var gy0: float = _get_ground_height(centre, 0.0)
		var rot_y: float = float(rng.randi_range(0, 3)) * PI * 0.5
		var wall: Color = wall_colors[placed % wall_colors.size()]
		var building := MeshInstance3D.new()
		building.name = "BoxCity%d" % placed
		var box := BoxMesh.new()
		box.size = Vector3(w, height, d)
		building.mesh = box
		var facade: StandardMaterial3D = facade_mats[placed % facade_mats.size()].duplicate()
		# BoxMesh рӯйро 1/3×1/2-и текстура медиҳад: плиткаи 12 м -> ин масштаб
		facade.uv1_scale = Vector3(w / 4.0, height / 6.0, 1.0)
		building.material_override = facade
		building.position = Vector3(centre.x, gy0 + height * 0.5, centre.z)
		building.rotation.y = rot_y
		add_child(building)
		var body := StaticBody3D.new()
		var shape := CollisionShape3D.new()
		var col := BoxShape3D.new()
		col.size = box.size
		shape.shape = col
		body.add_child(shape)
		building.add_child(body)
		# Бом дарунтар аз парапет, тротуар дар атрофи бино
		var roof := MeshInstance3D.new()
		var roof_mesh := BoxMesh.new()
		roof_mesh.size = Vector3(w - 0.2, 0.25, d - 0.2)
		roof.mesh = roof_mesh
		roof.material_override = roof_mat
		roof.position.y = height * 0.5 + 0.12
		building.add_child(roof)
		var pad := MeshInstance3D.new()
		var pad_mesh := BoxMesh.new()
		pad_mesh.size = Vector3(w + 5.0, 0.08, d + 5.0)
		pad.mesh = pad_mesh
		pad.material_override = pad_mat
		pad.position.y = -height * 0.5 + 0.04
		building.add_child(pad)
		# --- Деталҳои 3D (координатаи локалӣ: y=0 замин, пеш = -Z) ---
		var detail_tf: Array = []
		var detail_col: Array = []
		var shop_tf: Array = []
		var shop_col: Array = []
		var bt := Transform3D.IDENTITY
		var concrete := Color(0.86, 0.84, 0.79)
		# Цоколи сангии торик + тасмаи болои ошёнаи якум
		_detail_add(detail_tf, detail_col, bt, Vector3(0, 0.45, 0), Vector3(w + 0.35, 0.9, d + 0.35), Color(0.38, 0.35, 0.32))
		_detail_add(detail_tf, detail_col, bt, Vector3(0, 3.2, 0), Vector3(w + 0.3, 0.35, d + 0.3), wall.lightened(0.12))
		# Пилястрҳои кунҷӣ — кунҷи тез нарм мешавад, бино қуттӣ наменамояд
		for sx in [-1.0, 1.0]:
			for sz in [-1.0, 1.0]:
				_detail_add(detail_tf, detail_col, bt, Vector3(sx * w * 0.5, height * 0.5, sz * d * 0.5),
					Vector3(0.62, height, 0.62), wall.lightened(0.14))
		# Карниз дар зери бом + парапет дар атрофи бом
		_detail_add(detail_tf, detail_col, bt, Vector3(0, height - 0.28, 0), Vector3(w + 0.75, 0.55, d + 0.75), wall.lightened(0.16))
		_detail_add(detail_tf, detail_col, bt, Vector3(0, height + 0.45, -d * 0.5 + 0.13), Vector3(w, 0.9, 0.26), wall.darkened(0.08))
		_detail_add(detail_tf, detail_col, bt, Vector3(0, height + 0.45, d * 0.5 - 0.13), Vector3(w, 0.9, 0.26), wall.darkened(0.08))
		_detail_add(detail_tf, detail_col, bt, Vector3(-w * 0.5 + 0.13, height + 0.45, 0), Vector3(0.26, 0.9, d), wall.darkened(0.08))
		_detail_add(detail_tf, detail_col, bt, Vector3(w * 0.5 - 0.13, height + 0.45, 0), Vector3(0.26, 0.9, d), wall.darkened(0.08))
		# Бом: пентхаус барои баландҳо, хонаи лифт барои пастҳо + кондиционерҳо
		if height >= 27.0:
			_detail_add(detail_tf, detail_col, bt, Vector3(w * 0.10, height + 1.55, d * 0.08),
				Vector3(w * 0.52, 2.7, d * 0.52), wall.darkened(0.05))
			_detail_add(detail_tf, detail_col, bt, Vector3(w * 0.10, height + 3.05, d * 0.08),
				Vector3(w * 0.52 + 0.6, 0.35, d * 0.52 + 0.6), Color(0.34, 0.31, 0.29))
			for win in range(3):
				_detail_add(detail_tf, detail_col, bt,
					Vector3(w * 0.10 + (float(win) - 1.0) * w * 0.16, height + 1.7, d * 0.08 - d * 0.26 - 0.06),
					Vector3(1.3, 1.4, 0.12), Color(0.24, 0.36, 0.48))
		else:
			_detail_add(detail_tf, detail_col, bt, Vector3(w * 0.18, height + 1.4, d * 0.15),
				Vector3(4.2, 2.4, 4.2), wall.darkened(0.10))
			_detail_add(detail_tf, detail_col, bt, Vector3(w * 0.18, height + 2.75, d * 0.15),
				Vector3(4.8, 0.3, 4.8), Color(0.34, 0.31, 0.29))
		for ac in range(3):
			_detail_add(detail_tf, detail_col, bt,
				Vector3(rng.randf_range(-w * 0.32, w * 0.32), height + 0.65, rng.randf_range(-d * 0.32, d * 0.32)),
				Vector3(1.25, 0.85, 0.95), Color(0.78, 0.79, 0.78))
		# Балконҳо пеш ва қафо: на ҳама якхел — кушода бо панҷараи амудӣ,
		# баъзе шишабандӣ (лоджия), сутуни зинапоя бе балкон. Панели сахт
		# паст аст, болояш панҷара — дигар мисли ҷевон/қуттӣ наменамояд.
		var cols: int = int(w / 3.0)
		var rail_base: Color = balcony_colors[rng.randi_range(0, balcony_colors.size() - 1)]
		var stair_col: int = rng.randi_range(0, cols - 1)
		for face in [-1.0, 1.0]:
			for f in range(1, floors):
				var slab_y: float = float(f) * 3.0
				for c in range(cols):
					if c == stair_col or rng.randf() < 0.06:
						continue
					var bx: float = -w * 0.5 + 1.5 + float(c) * 3.0
					var bz: float = face * (d * 0.5 + 0.52)
					var rail: Color = rail_base.lightened(rng.randf_range(-0.06, 0.06))
					var front_z: float = face * (d * 0.5 + 1.02)
					_detail_add(detail_tf, detail_col, bt, Vector3(bx, slab_y - 0.09, bz),
						Vector3(2.45, 0.18, 1.08), concrete)
					if rng.randf() < 0.28:
						# Лоджияи шишабандӣ: шишаи кабудча + чаҳорчӯбаи сафед
						_detail_add(detail_tf, detail_col, bt, Vector3(bx, slab_y + 0.78, front_z),
							Vector3(2.45, 1.42, 0.07), Color(0.55, 0.68, 0.78))
						_detail_add(detail_tf, detail_col, bt, Vector3(bx, slab_y + 1.52, front_z),
							Vector3(2.5, 0.09, 0.12), Color(0.92, 0.91, 0.87))
						_detail_add(detail_tf, detail_col, bt, Vector3(bx, slab_y + 0.10, front_z),
							Vector3(2.5, 0.16, 0.12), Color(0.92, 0.91, 0.87))
						for mull in range(3):
							_detail_add(detail_tf, detail_col, bt, Vector3(bx - 0.8 + float(mull) * 0.8, slab_y + 0.78, front_z),
								Vector3(0.07, 1.42, 0.10), Color(0.92, 0.91, 0.87))
					else:
						# Панели паст + панҷараи амудии кушода + дастаи боло
						_detail_add(detail_tf, detail_col, bt, Vector3(bx, slab_y + 0.20, front_z),
							Vector3(2.45, 0.40, 0.09), rail)
						for bar in range(5):
							_detail_add(detail_tf, detail_col, bt, Vector3(bx - 1.08 + float(bar) * 0.54, slab_y + 0.68, front_z),
								Vector3(0.055, 0.56, 0.055), rail.darkened(0.38))
						_detail_add(detail_tf, detail_col, bt, Vector3(bx, slab_y + 0.98, front_z),
							Vector3(2.5, 0.07, 0.14), rail.darkened(0.35))
					for side in [-1.0, 1.0]:
						_detail_add(detail_tf, detail_col, bt, Vector3(bx + side * 1.18, slab_y + 0.34, bz),
							Vector3(0.09, 0.68, 1.05), rail.darkened(0.08))
					# Баъзан кондиционер ё гулдон дар балкон — зиндагӣ
					var life: float = rng.randf()
					if life < 0.16:
						_detail_add(detail_tf, detail_col, bt, Vector3(bx + 0.82, slab_y + 0.34, face * (d * 0.5 + 0.34)),
							Vector3(0.72, 0.55, 0.30), Color(0.84, 0.85, 0.84))
					elif life < 0.30:
						_detail_add(detail_tf, detail_col, bt, Vector3(bx - 0.85, slab_y + 0.28, face * (d * 0.5 + 0.78)),
							Vector3(0.55, 0.42, 0.42), Color(0.24, 0.48, 0.24))
		# Паҳлӯҳо ҳамвор набошанд: кондиционерҳои 3D + найчаи обрав дар кунҷҳо
		for sx in [-1.0, 1.0]:
			_detail_add(detail_tf, detail_col, bt, Vector3(sx * (w * 0.5 + 0.16), height * 0.5, d * 0.5 - 0.55),
				Vector3(0.14, height - 0.6, 0.14), Color(0.42, 0.44, 0.45))
			for f in range(1, floors):
				if rng.randf() < 0.25:
					var az: float = -d * 0.5 + 1.5 + float(rng.randi_range(0, cols - 1)) * 3.0 + 0.55
					_detail_add(detail_tf, detail_col, bt, Vector3(sx * (w * 0.5 + 0.22), float(f) * 3.0 + 1.55, az),
						Vector3(0.34, 0.62, 0.85), Color(0.84, 0.85, 0.84))
		# Ошёнаи якум: мағозаи шишагии равшан + соябони нишеб + тасмаи лавҳа
		var shop_w: float = w * 0.68
		var shop_x: float = -w * 0.10
		_detail_add(shop_tf, shop_col, bt, Vector3(shop_x, 1.28, -d * 0.5 - 0.10),
			Vector3(shop_w, 2.35, 0.22), Color(0.34, 0.52, 0.66))
		for mull in range(6):
			var mx: float = shop_x - shop_w * 0.5 + shop_w * float(mull) / 5.0
			_detail_add(detail_tf, detail_col, bt, Vector3(mx, 1.28, -d * 0.5 - 0.23),
				Vector3(0.14, 2.35, 0.08), Color(0.20, 0.20, 0.22))
		var awning: Color = awning_colors[placed % awning_colors.size()]
		_detail_add(detail_tf, detail_col, bt, Vector3(shop_x, 2.72, -d * 0.5 - 0.14),
			Vector3(shop_w + 0.4, 0.62, 0.18), awning)
		for stripe in range(8):
			var stripe_w: float = (shop_w + 0.3) / 8.0
			var stripe_c: Color = awning.lightened(0.08) if stripe % 2 == 0 else Color(0.94, 0.92, 0.86)
			_detail_add(detail_tf, detail_col, bt, Vector3(shop_x - (shop_w + 0.3) * 0.5 + stripe_w * (float(stripe) + 0.5), 2.28, -d * 0.5 - 0.85),
				Vector3(stripe_w, 0.10, 1.55), stripe_c, -0.34)
		# Даромадгоҳ: дари торик + козирёк + зина
		var door_x: float = w * 0.34
		_detail_add(detail_tf, detail_col, bt, Vector3(door_x, 1.25, -d * 0.5 - 0.08),
			Vector3(1.7, 2.5, 0.18), Color(0.16, 0.18, 0.22))
		_detail_add(detail_tf, detail_col, bt, Vector3(door_x, 2.68, -d * 0.5 - 0.65),
			Vector3(2.5, 0.16, 1.35), concrete.darkened(0.12))
		_detail_add(detail_tf, detail_col, bt, Vector3(door_x, 0.14, -d * 0.5 - 0.75),
			Vector3(2.6, 0.28, 1.6), Color(0.55, 0.53, 0.49))
		for side in [-1.0, 1.0]:
			_detail_add(detail_tf, detail_col, bt, Vector3(door_x + side * 1.08, 1.30, -d * 0.5 - 1.18),
				Vector3(0.20, 2.60, 0.20), concrete)
		_detail_add(detail_tf, detail_col, bt, Vector3(door_x, 2.52, -d * 0.5 - 0.20),
			Vector3(1.55, 0.14, 0.10), Color(0.98, 0.86, 0.55))
		var details_mmi := _make_detail_multimesh("Details", detail_tf, detail_col, detail_mat)
		details_mmi.position.y = -height * 0.5
		building.add_child(details_mmi)
		var shop_mmi := _make_detail_multimesh("Shop", shop_tf, shop_col, shop_mat)
		shop_mmi.position.y = -height * 0.5
		building.add_child(shop_mmi)
		total_details += detail_tf.size()
		placed += 1
	print("BOXCITY ", placed, " DETAILS ", total_details)
