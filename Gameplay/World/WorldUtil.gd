extends RefCounted
class_name WorldUtil

# GTA-BOKHTAR
# Gameplay/World/WorldUtil.gd
# Ёрдамчиҳои умумӣ: баландии замин, санҷиши роҳ, ҷустуҷӯи роҳи наздик ва ҷойҳои воқеии Бохтар.
# Координатаҳо аз OpenStreetMap бо ҳамон қоидаи харита ҳисоб шудаанд:
# маркази харита lon 68.7802, lat 37.8364, +X шарқ, -Z шимол, 1 воҳид = 1 метр.

const LANDMARKS: Dictionary = {
	"square": {"name": "Майдони марказӣ (Ҳайкали Сомонӣ)", "pos": Vector3(0.0, 0.0, 0.0)},
	"university": {"name": "Донишгоҳи давлатии Бохтар ба номи Носири Хусрав", "pos": Vector3(568.0, 0.0, -304.0)},
	"city_hospital": {"name": "Беморхонаи шаҳрии Бохтар", "pos": Vector3(-129.0, 0.0, 1043.0)},
	"medical_center": {"name": "Маркази тиббии Хатлон", "pos": Vector3(708.0, 0.0, -327.0)},
	"bazaar": {"name": "Бозори Ҳоҷӣ Шариф", "pos": Vector3(2132.0, 0.0, -1176.0)},
	"farovon": {"name": "Бозори Фаровон", "pos": Vector3(78.0, 0.0, 661.0)},
	"stadium": {"name": "Стадиони «Юность»", "pos": Vector3(-638.0, 0.0, -858.0)},
	"bus_station": {"name": "Автовокзали Бохтар", "pos": Vector3(-2148.0, 0.0, -962.0)},
	"police_hq": {"name": "Раёсати ВКД (милитсия)", "pos": Vector3(-102.0, 0.0, 425.0)},
	"vakhsh_stadium": {"name": "Стадиони «Вахш»", "pos": Vector3(-2032.0, 0.0, 2521.0)},
}

static func raycast_ground(world: World3D, pos: Vector3) -> Dictionary:
	if world == null:
		return {}
	var query: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(
		Vector3(pos.x, pos.y + 120.0, pos.z), Vector3(pos.x, pos.y - 120.0, pos.z))
	query.collide_with_areas = false
	# Танҳо статикӣ (харита): одамон ва мошинҳоро намегирем
	query.collision_mask = 0xFFFFFFFF
	var hit: Dictionary = world.direct_space_state.intersect_ray(query)
	# Агар ба мошин ё одам расад, аз зери он дубора месанҷем
	var guard: int = 0
	while not hit.is_empty() and not (hit.get("collider") is StaticBody3D) and guard < 4:
		var excluded: Array[RID] = query.exclude
		excluded.append(hit.get("rid"))
		query.exclude = excluded
		hit = world.direct_space_state.intersect_ray(query)
		guard += 1
	return hit

static func ground_height(world: World3D, pos: Vector3, fallback: float = 0.0) -> float:
	var hit: Dictionary = raycast_ground(world, pos)
	if hit.is_empty():
		return fallback
	return (hit.get("position", Vector3.ZERO) as Vector3).y

static func is_road(world: World3D, pos: Vector3) -> bool:
	var hit: Dictionary = raycast_ground(world, pos)
	if hit.is_empty():
		return false
	var collider: Node = hit.get("collider") as Node
	if collider == null:
		return false
	var label: String = String(collider.name) + "/" + (String(collider.get_parent().name) if collider.get_parent() != null else "")
	return label.contains("Road_Asphalt") or label.contains("Road_Gravel") or label.contains("Intersections")

static func find_nearest_road(world: World3D, pos: Vector3, max_radius: float = 80.0) -> Vector3:
	if is_road(world, pos):
		return Vector3(pos.x, ground_height(world, pos, pos.y), pos.z)
	var radius: float = 6.0
	while radius <= max_radius:
		var steps: int = int(clampf(radius * 0.8, 8.0, 48.0))
		for i in range(steps):
			var angle: float = TAU * float(i) / float(steps)
			var probe: Vector3 = pos + Vector3(cos(angle), 0.0, sin(angle)) * radius
			if is_road(world, probe):
				return Vector3(probe.x, ground_height(world, probe, pos.y), probe.z)
		radius += 6.0
	return Vector3(pos.x, ground_height(world, pos, pos.y), pos.z)

static func road_direction(world: World3D, pos: Vector3) -> Vector3:
	# Самте, ки дар ҳарду тараф роҳ давом дорад
	var best_dir: Vector3 = Vector3.FORWARD
	var best_score: int = -1
	for i in range(8):
		var angle: float = TAU * float(i) / 8.0
		var dir: Vector3 = Vector3(sin(angle), 0.0, cos(angle))
		var score: int = 0
		for d in [6.0, 12.0, 18.0]:
			if is_road(world, pos + dir * d):
				score += 1
		if score > best_score:
			best_score = score
			best_dir = dir
	return best_dir

static func landmark_position(key: String) -> Vector3:
	return (LANDMARKS.get(key, {}) as Dictionary).get("pos", Vector3.ZERO)

static func landmark_name(key: String) -> String:
	return String((LANDMARKS.get(key, {}) as Dictionary).get("name", key))

# ---------- Рақами мошини Тоҷикистон: 1234 AB 03 ----------
const CYR_TO_LAT: Dictionary = {
	"А": "A", "В": "B", "Е": "E", "К": "K", "М": "M", "Н": "H", "О": "O",
	"Р": "P", "С": "C", "Т": "T", "Х": "X", "У": "Y", "Ҳ": "X", "Қ": "K",
	"Ӯ": "Y", "Ғ": "G", "Ҷ": "J", "Б": "B", "Д": "D", "З": "Z", "И": "I",
	"Л": "L", "П": "P", "Ф": "F", "Г": "G", "Ж": "J", "Ш": "S", "Я": "Y",
}
const DEFAULT_PLATE: String = "7777 AA 03"

static func format_tajik_plate(raw: String) -> String:
	var text: String = raw.strip_edges().to_upper()
	var digits: String = ""
	var letters: String = ""
	var region: String = ""
	var stage: int = 0 # 0 = рақамҳо, 1 = ҳарфҳо, 2 = минтақа
	for i in range(text.length()):
		var ch: String = text[i]
		if CYR_TO_LAT.has(ch):
			ch = CYR_TO_LAT[ch]
		var is_digit: bool = ch >= "0" and ch <= "9"
		var is_letter: bool = ch >= "A" and ch <= "Z"
		if is_digit:
			if stage == 0 and digits.length() < 4:
				digits += ch
			elif stage >= 1 and region.length() < 2:
				stage = 2
				region += ch
		elif is_letter:
			if stage <= 1 and letters.length() < 2:
				stage = 1
				letters += ch
	if digits.is_empty():
		digits = "7777"
	digits = digits.lpad(4, "0")
	if letters.length() < 2:
		letters = (letters + "AA").substr(0, 2)
	var region_value: int = int(region) if not region.is_empty() else 3
	if region_value < 1 or region_value > 8:
		region_value = 3 # Хатлон (Бохтар)
	return "%s %s %02d" % [digits, letters, region_value]

static func random_tajik_plate() -> String:
	var alphabet: String = "ABCEHKMOPTXY"
	var letters: String = alphabet[randi() % alphabet.length()] + alphabet[randi() % alphabet.length()]
	var regions: Array[int] = [3, 3, 3, 3, 1, 2, 5, 7]
	return "%04d %s %02d" % [randi_range(1, 9999), letters, regions[randi() % regions.size()]]
