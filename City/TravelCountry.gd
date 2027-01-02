extends Node3D
# Сафар ба дигар давлат (фармони Geniye 2027-01-01):
# Аэропорт дар Бохтар -> билет 500 сомонӣ (USE) -> Дубай (АМА) ->
# билет бозгашт -> Бохтар. Ҷой дар save-и аккаунт мемонад (position),
# Guest save намешавад.

const TrafficLightScript: GDScript = preload("res://Gameplay/Traffic/TrafficLight.gd")
const PedestrianScript: GDScript = preload("res://Gameplay/Pedestrians/Pedestrian.gd")
const VehicleScript: GDScript = preload("res://Gameplay/Vehicles/VehicleController.gd")
const DUBAI_CAR_MODELS: Array[String] = [
	"res://Gameplay/Vehicles/realistic-modern-car.glb",
	"res://Gameplay/Vehicles/black-car.glb",
	"res://Gameplay/Vehicles/red-sports-car.glb",
	"res://Gameplay/Vehicles/gold-sports-car.glb",
	"res://Gameplay/Vehicles/black-sports-car.glb",
	"res://Gameplay/Vehicles/Cars10/luxury_suv.glb",
	"res://Gameplay/Vehicles/Cars10/sports_coupe.glb",
	"res://Gameplay/Vehicles/Cars10/sport_sedan.glb",
	"res://Gameplay/Vehicles/Cars10/limousine.glb",
	"res://Gameplay/Vehicles/Cars10/off_roader.glb",
]
const TICKET_PRICE := 500
const AIRPORT_POS := Vector3(26.0, 0.0, 150.0) # ҷануби хиёбон
const DUBAI := Vector3(620.0, 0.0, 0.0) # давлати дигар, шарқ
# БЕЗЕБ/НОРАНҶӢ НОБУД: citybits нест, GLB-и Geniye мисли скриншот
const GLBS: Array[String] = [
	"res://City/Buildings/stalin_apartment.glb",
	"res://City/Buildings/tower_slim_bright.glb",
	"res://City/Buildings/stalin_apartment.glb",
	"res://City/Buildings/tower_white_grid.glb",
	"res://City/Buildings/tower_stepped_crown.glb",
	"res://City/Buildings/tower_round_harbour.glb",
]

class TicketBooth:
	extends StaticBody3D
	var target := Vector3.ZERO
	var country := ""
	var price := 500
	func interact(player: Node3D) -> void:
		var hud: Node = get_tree().get_first_node_in_group("mobile_hud")
		# Назорати сарҳад: бе паспорт ба дигар давлат намешавад
		if not bool(player.get_meta("has_passport", false)):
			if hud and hud.has_method("show_radio_banner"):
				hud.call("show_radio_banner", " САРҲАД", "Паспорт надори! Аввал аз идораи ҳуҷҷат паспорт гир.")
			return
		if int(player.get("cash")) < price:
			if hud and hud.has_method("show_interaction_hint"):
				hud.call("show_interaction_hint", "Пул намерасад! Билет %d сомонӣ." % price)
			return
		player.set("cash", int(player.get("cash")) - price)
		player.global_position = target
		player.set_meta("country", country)
		if "velocity" in player:
			player.set("velocity", Vector3.ZERO)
		if hud and hud.has_method("show_radio_banner"):
			hud.call("show_radio_banner", " " + country, "Билет %d сомонӣ. Хуш омадӣ!" % price)
		SaveManager.save_game(player as PlayerController, null, false)

# Одамон ва мошинҳои Дубай: бозигар дур бошад (дар Бохтар) хомӯш мешаванд,
# то дар телефон беҳуда кор накунанд; наздик шавӣ зинда мешаванд.
var _dubai_life: Array[Node] = []
var _life_timer: float = 0.0
var _life_on: bool = true

func _process(delta: float) -> void:
	_life_timer -= delta
	if _life_timer > 0.0:
		return
	_life_timer = 1.0
	var player: Node3D = get_tree().get_first_node_in_group("player") as Node3D
	if player == null:
		return
	var near: bool = player.global_position.distance_to(DUBAI) < 280.0
	if near == _life_on:
		return
	_life_on = near
	for n in _dubai_life:
		if is_instance_valid(n):
			n.process_mode = Node.PROCESS_MODE_INHERIT if near else Node.PROCESS_MODE_DISABLED

func _ready() -> void:
	name = "TravelCountry"
	_build_airport(AIRPORT_POS, "АЭРОПОРТ БОХТАР", " ДУБАЙ 500 смн", DUBAI + Vector3(0, 1.2, 62), "ДУБАЙ • АМА")
	_build_airport(DUBAI + Vector3(0, 0, 78), "DUBAI AIRPORT", " БОХТАР 500 смн", AIRPORT_POS + Vector3(0, 1.2, -14), "БОХТАР • ТОҶИКИСТОН")
	_build_dubai()
	print("TRAVEL_COUNTRY ready airport=", AIRPORT_POS, " dubai=", DUBAI)

var _ref_mat_cache: Dictionary = {}

# МУСТАҚИМ КОПӢ аз ref_city.glb-и Geniye, мисли Бохтар (CityWorld):
# роҳ=Asphalt, тротуар=Paving-и худи GLB бо текстураи аслӣ.
# Ранги ҳамвори сафед нест — тротуари Дубай дигар сафедтар намешавад.
func _ref_mat(node_name: String, tile_m: float) -> Material:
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
					# Ҳамон торикии Бохтар: Paving дар офтоб сафед насӯзад
					if node_name == "Sidewalks":
						copy.albedo_color = Color(0.52, 0.52, 0.50)
					elif node_name == "Lane_lines":
						copy.albedo_color = Color(0.54, 0.54, 0.52)
					result = copy
			template.free()
	if result == null:
		result = _mat(Color(0.35, 0.35, 0.36), 0.95)
	_ref_mat_cache[node_name] = result
	print("DUBAI_REF_MATERIAL_COPY ", node_name)
	return result

func _mat(c: Color, rough := 0.85, emis := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	if emis > 0.0:
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = emis
	return m

func _box(parent: Node3D, pos: Vector3, size: Vector3, mat: Material, collide := false) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	parent.add_child(mi)
	if collide:
		var body := StaticBody3D.new()
		var shape := CollisionShape3D.new()
		var col := BoxShape3D.new()
		col.size = size
		shape.shape = col
		body.add_child(shape)
		mi.add_child(body)
	return mi

func _label(parent: Node3D, text: String, pos: Vector3, rot_y: float, size: int, color: Color) -> void:
	var l := Label3D.new()
	l.text = text
	l.font_size = size
	l.pixel_size = 0.01
	l.modulate = color
	l.outline_size = 14
	l.double_sided = false
	l.shaded = true
	l.outline_modulate = Color(0.02, 0.02, 0.08)
	l.position = pos
	l.rotation.y = rot_y
	parent.add_child(l)

func _booth(pos: Vector3, target: Vector3, country: String) -> void:
	var b := TicketBooth.new()
	b.name = "TicketBooth_" + country.left(3)
	b.position = pos
	b.target = target
	b.country = country
	b.price = TICKET_PRICE
	var shape := CollisionShape3D.new()
	var col := BoxShape3D.new()
	col.size = Vector3(3.2, 3.0, 1.2)
	shape.shape = col
	shape.position.y = 1.5
	b.add_child(shape)
	add_child(b)
	# Кассаи қуттӣ нобуд: кабинаи шишагии GLB-и Geniye
	_glb_shell(b, "res://City/Objects/glass_elevator.glb", Vector3(0, 1.5, 0), Vector3(3.2, 3.0, 2.4), 0.0)


func _glb_shell(parent: Node3D, path: String, centre: Vector3, target: Vector3, rot_y: float) -> bool:
	# Қуттии процедуралӣ нест: бинои GLB-и Geniye айнан, ба андозаи ҷой
	if not ResourceLoader.exists(path):
		return false
	var holder := Node3D.new()
	holder.name = "GlbShellNoBox"
	var inst: Node = (load(path) as PackedScene).instantiate()
	holder.add_child(inst)
	parent.add_child(holder)
	var aabb := AABB()
	var have := false
	for node in inst.find_children("*", "MeshInstance3D", true, false):
		var mi := node as MeshInstance3D
		if mi != null and mi.mesh != null:
			var rel: Transform3D = holder.global_transform.affine_inverse() * mi.global_transform
			var bx: AABB = rel * mi.get_aabb()
			aabb = bx if not have else aabb.merge(bx)
			have = true
	if not have:
		holder.queue_free()
		return false
	# БЕЗЕБ НОБУД: кашиш (stretch) нест — масштаби якхела, GLB айнан
	var fp := Vector2(aabb.size.z, aabb.size.x) if absf(sin(rot_y)) > 0.5 else Vector2(aabb.size.x, aabb.size.z)
	var s: float = minf(minf(target.x / maxf(fp.x, 0.01), target.z / maxf(fp.y, 0.01)), target.y / maxf(aabb.size.y, 0.01))
	holder.scale = Vector3.ONE * s
	holder.rotation.y = rot_y
	var c: Vector3 = aabb.get_center()
	var off := Vector3(c.x * s, aabb.position.y * s, c.z * s).rotated(Vector3.UP, rot_y)
	holder.position = Vector3(centre.x - off.x, centre.y - target.y * 0.5 - off.y, centre.z - off.z)
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var col := BoxShape3D.new()
	col.size = Vector3(fp.x * s, aabb.size.y * s, fp.y * s)
	shape.shape = col
	shape.position = Vector3(centre.x, centre.y - target.y * 0.5 + col.size.y * 0.5, centre.z)
	body.add_child(shape)
	parent.add_child(body)
	return true

func _build_airport(pos: Vector3, title: String, ticket: String, target: Vector3, country: String) -> void:
	var root := Node3D.new()
	root.position = pos
	add_child(root)
	# Сангфарш + терминал (поён ба замин), шиша, бом
	_box(root, Vector3(0, 0.06, 6), Vector3(46, 0.12, 34), _mat(Color(0.42, 0.42, 0.44), 0.95))
	# ҚУТТӢ НОБУД: терминал бинои GLB-и Geniye (сталинӣ) аст
	if not _glb_shell(root, "res://City/Buildings/stalin_apartment.glb", Vector3(0, 8.0, 12), Vector3(30, 16, 14), 0.0):
		_box(root, Vector3(0, 8.0, 12), Vector3(30, 16, 14), _mat(Color(0.75, 0.78, 0.82), 0.7), true)
	_label(root, title, Vector3(0, 17.2, 6.6), 0.0, 150, Color(1, 0.85, 0.2))
	_booth(pos + Vector3(0, 0, 4.6), target, country)
	# Роҳи давиш + хатҳо + ҳавопаймо
	_box(root, Vector3(0, 0.08, -16), Vector3(60, 0.16, 12), _mat(Color(0.10, 0.10, 0.12), 0.95))
	for i in range(-4, 5):
		_box(root, Vector3(float(i) * 6.0, 0.18, -16), Vector3(3, 0.04, 0.5), _mat(Color(1, 1, 1)))
	# Самолёти қуттӣ нобуд: business jet-и GLB-и Geniye айнан
	_glb_shell(root, "res://Gameplay/Vehicles/New7/business_jet.glb", Vector3(19, 2.2, -16), Vector3(17.0, 4.4, 15.0), PI * 0.5)

func _glb_building(pos: Vector3, rot_y: float, idx: int, h_scale: float) -> void:
	var path: String = GLBS[idx % GLBS.size()]
	if not ResourceLoader.exists(path):
		return # қуттӣ насоз — GLB нест, ҷой холӣ мемонад
	var scene: PackedScene = load(path)
	var inst: Node3D = scene.instantiate()
	inst.position = pos
	inst.rotation.y = rot_y
	add_child(inst)
	# Андозаи ҳақиқӣ бе кашиш: пойгоҳ то 12 м, баландӣ аз рӯи намуд
	var raw := AABB()
	var raw_first := true
	for n in inst.find_children("*", "MeshInstance3D", true, false):
		var mi0 := n as MeshInstance3D
		var local0: AABB = mi0.global_transform * mi0.get_aabb()
		raw = local0 if raw_first else raw.merge(local0)
		raw_first = false
	if not raw_first:
		var target_h: float = (26.0 if path.contains("tower") else 15.0) * h_scale
		var sc: float = minf(12.0 / maxf(raw.size.x, raw.size.z), target_h / maxf(raw.size.y, 0.01))
		inst.scale = Vector3.ONE * sc
	# Поён аниқ ба замин аз AABB
	var aabb := AABB()
	var first := true
	for n in inst.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		var local: AABB = mi.global_transform * mi.get_aabb()
		aabb = local if first else aabb.merge(local)
		first = false
	if not first:
		inst.global_position.y -= aabb.position.y - 0.05
		var body := StaticBody3D.new()
		var shape := CollisionShape3D.new()
		var col := BoxShape3D.new()
		col.size = Vector3(maxf(aabb.size.x, 4.0), maxf(aabb.size.y, 4.0), maxf(aabb.size.z, 4.0))
		shape.shape = col
		shape.position = Vector3(pos.x, col.size.y * 0.5, pos.z)
		body.add_child(shape)
		add_child(body)

func _build_dubai() -> void:
	var root := Node3D.new()
	root.position = DUBAI
	add_child(root)
	# Замин сангфарш — ҷойи холӣ/алаф нест; материал аз GLB-и намуна
	var paving_mat := _ref_mat("Sidewalks", 4.0)
	var asphalt_mat := _ref_mat("Road", 8.0)
	_box(root, Vector3(0, 0.04, 0), Vector3(190, 0.08, 190), paving_mat)
	# Шабакаи роҳ мисли намуна: 3 x 3, асфалт/тротуар/хат/зебра
	for gx in [-56.0, 0.0, 56.0]:
		_box(root, Vector3(gx, 0.10, 0), Vector3(14, 0.12, 180), asphalt_mat)
		_box(root, Vector3(gx - 8.5, 0.12, 0), Vector3(3, 0.14, 180), paving_mat)
		_box(root, Vector3(gx + 8.5, 0.12, 0), Vector3(3, 0.14, 180), paving_mat)
	for gz in [-56.0, 0.0, 56.0]:
		_box(root, Vector3(0, 0.11, gz), Vector3(180, 0.12, 14), asphalt_mat)
	for gx in [-56.0, 0.0, 56.0]:
		for gz in [-56.0, 0.0, 56.0]:
			for s in [-1.0, 1.0]:
				var tl: Node3D = TrafficLightScript.new()
				tl.position = DUBAI + Vector3(gx + 8.5 * s, 0, gz + 8.5)
				tl.set("phase_offset", 0.0)
				add_child(tl)
			for i in range(5):
				_box(root, Vector3(gx - 5.0 + float(i) * 2.5, 0.18, gz + 9.5), Vector3(1.4, 0.04, 3.2), _ref_mat("Lane_lines", 1.0))
	# Қаторҳои бино подряд дар кварталҳо, лавҳаҳои дигар давлат
	var signs: Array[String] = ["DUBAI MALL", "HOTEL", "CAFE", "BANK", "MARKET", "TOWER"]
	var idx := 0
	# Қаторҳо подряд дар ду канори хиёбони марказӣ + кӯчаҳои паҳлӯ
	for side in [-19.0, 19.0]:
		for bz in range(-70, 57, 14):
			_glb_building(DUBAI + Vector3(side, 0, float(bz)), PI / 2.0 if side < 0.0 else -PI / 2.0, idx, 1.0 + float(idx % 4) * 0.4)
			if idx % 3 == 0:
				_label(root, signs[idx % signs.size()], Vector3(side * 0.62, 8.0, float(bz)), PI / 2.0 if side < 0.0 else -PI / 2.0, 90, Color(1, 0.8, 0.25))
			idx += 1
	for bx in [-75.0, -38.0, 38.0, 75.0]:
		for bz in [-75.0, -38.0, 38.0]:
			_glb_building(DUBAI + Vector3(bx, 0, bz), 0.0, idx, 1.2 + float(idx % 3) * 0.5)
			idx += 1
	# ҚУТТӢ НОБУД: манораи Дубай GLB-и Geniye аст (мисли Бурҷ)
	_glb_shell(root, "res://City/Buildings/tower_slim_bright.glb", Vector3(-28, 55, -28), Vector3(14, 110, 14), 0.0)
	_label(root, "DUBAI • UAE", Vector3(0, 16, 68), PI, 170, Color(1, 0.85, 0.2))
	_build_dubai_collision()
	_spawn_dubai_life()

# Коллизияи замин/тротуар/роҳ: бе ин одам ва мошин меафтанд ва
# WorldUtil.is_road роҳи Дубайро намешиносад (ном Road_Asphalt лозим).
func _build_dubai_collision() -> void:
	var ground := StaticBody3D.new()
	ground.name = "Dubai_Ground"
	add_child(ground)
	_add_shape(ground, DUBAI + Vector3(0, 0.0, 0), Vector3(190, 0.16, 190))
	for gx in [-56.0, 0.0, 56.0]:
		_add_shape(ground, DUBAI + Vector3(gx - 8.5, 0.12, 0), Vector3(3, 0.14, 180))
		_add_shape(ground, DUBAI + Vector3(gx + 8.5, 0.12, 0), Vector3(3, 0.14, 180))
	var roads := StaticBody3D.new()
	roads.name = "Road_Asphalt_Dubai"
	add_child(roads)
	for gx in [-56.0, 0.0, 56.0]:
		_add_shape(roads, DUBAI + Vector3(gx, 0.10, 0), Vector3(14, 0.12, 180))
	for gz in [-56.0, 0.0, 56.0]:
		_add_shape(roads, DUBAI + Vector3(0, 0.11, gz), Vector3(180, 0.12, 14))

func _add_shape(body: StaticBody3D, pos: Vector3, size: Vector3) -> void:
	var shape := CollisionShape3D.new()
	var col := BoxShape3D.new()
	col.size = size
	shape.shape = col
	shape.position = pos
	body.add_child(shape)

# Дубай зинда: одамон (занҳо ҳам, ҳар сеюм) дар тротуар мегарданд ва гап
# мезананд, мошинҳо дар хати рости худ мераванд ва дар сурх меистанд.
func _spawn_dubai_life() -> void:
	var ped_spots: Array[Vector3] = []
	for i in range(8):
		var side: float = -8.5 if i % 2 == 0 else 8.5
		ped_spots.append(DUBAI + Vector3(side, 0.3, -63.0 + float(i) * 17.0))
	ped_spots.append(DUBAI + Vector3(-47.5, 0.3, -30.0))
	ped_spots.append(DUBAI + Vector3(64.5, 0.3, 25.0))
	ped_spots.append(DUBAI + Vector3(-8.5, 0.3, 40.0))
	ped_spots.append(DUBAI + Vector3(8.5, 0.3, -45.0))
	for i in range(ped_spots.size()):
		var ped: Node3D = PedestrianScript.new()
		ped.name = "DubaiPedestrian%d" % i
		ped.position = ped_spots[i]
		# Танҳо дар тротуари худ мегардад, ба асфалт намебарояд
		ped.set("home_area", Rect2(ped_spots[i].x - 0.9, -78.0, 1.8, 156.0))
		add_child(ped)
		_dubai_life.append(ped)
	# Мошинҳо паҳн дар роҳҳои гуногун, ҳар яке дар хати рости худ
	var car_spots: Array = [
		[Vector3(0, 0, -40), Vector3(0, 0, 1)],
		[Vector3(0, 0, 35), Vector3(0, 0, -1)],
		[Vector3(-56, 0, 10), Vector3(0, 0, 1)],
		[Vector3(56, 0, -15), Vector3(0, 0, -1)],
		[Vector3(-30, 0, 0), Vector3(1, 0, 0)],
		[Vector3(30, 0, 56), Vector3(-1, 0, 0)],
	]
	for i in range(car_spots.size()):
		var dir: Vector3 = car_spots[i][1]
		var right: Vector3 = Vector3(-dir.z, 0.0, dir.x)
		var car: Node3D = VehicleScript.new()
		car.name = "DubaiTraffic%d" % i
		car.set("model_resource_path", DUBAI_CAR_MODELS[i % DUBAI_CAR_MODELS.size()])
		car.set("ai_traffic_enabled", true)
		car.set("traffic_speed_target", 10.0 + float(i % 3))
		add_child(car)
		car.global_position = DUBAI + (car_spots[i][0] as Vector3) + right * 2.5 + Vector3.UP * 0.8
		car.rotation.y = atan2(dir.x, dir.z)
		car.call("set_npc_driver", true)
		_dubai_life.append(car)
	print("DUBAI_LIFE pedestrians=", ped_spots.size(), " cars=", car_spots.size())
