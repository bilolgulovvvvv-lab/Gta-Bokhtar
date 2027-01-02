extends Node3D
class_name RoadDecorator

# GTA-BOKHTAR
# City/Roads/RoadDecorator.gd
# Аломатҳои роҳ ва ашёи кӯчаро дар канори роҳҳои ҳақиқии харита мегузорад:
# STOP / "Роҳ диҳед" дар чорроҳаҳо, "Гузаргоҳ" дар назди зебраҳо, маҳдудияти суръат
# дар роҳҳои рост, нишастгоҳ + қуттии партов дар пиёдарав, истгоҳи автобус ва лавҳаҳо.
# Харитаи 3D тағйир намеёбад: ҳама чиз ҳамчун объекти алоҳида илова мешавад.

@export var scan_radius: int = 320
@export var scan_step: int = 16
@export var max_signs: int = 48
@export var max_benches: int = 28
@export var max_bins: int = 34
@export var max_bus_stops: int = 6
@export var max_boards: int = 0 # лавҳаи рекламаи ҳамвори безеб нобуд

const BUS_STOP_NAMES: Array[String] = ["Маркази шаҳр", "Майдони Сомонӣ", "Бозори Фаровон", "Донишгоҳ", "Беморхона", "Кӯчаи Айнӣ", "Стадион", "Автовокзал"]
const BOARDS: Array = [
	["БОХТАР", "Хуш омадед ба шаҳри Бохтар!", Color(0.10, 0.40, 0.70)],
	["ЧОЙХОНА", "Оши палав ва чойи кабуд — дар наздикӣ", Color(0.55, 0.25, 0.08)],
	["ДИҚҚАТ", "Суръат 50 км/с. Ба пиёдагард роҳ диҳед!", Color(0.70, 0.10, 0.10)],
	["ТАКСӢ", "Таксии Бохтар: аз 10 сомонӣ", Color(0.85, 0.65, 0.05)],
]

var counts: Dictionary = {"signs": 0, "benches": 0, "bins": 0, "bus_stops": 0, "boards": 0}
var placed: Array[Vector3] = []

func _ready() -> void:
	name = "RoadDecor"

func decorate() -> void:
	await get_tree().physics_frame
	var world: World3D = get_world_3d()
	var grid: Array[Vector2i] = []
	for gx in range(-scan_radius, scan_radius + 1, scan_step):
		for gz in range(-scan_radius, scan_radius + 1, scan_step):
			grid.append(Vector2i(gx, gz))
	grid.sort_custom(func(a: Vector2i, b: Vector2i) -> bool: return a.length_squared() < b.length_squared())
	var n: int = 0
	for cell in grid:
		n += 1
		if n % 200 == 0:
			await get_tree().physics_frame
		var probe := Vector3(float(cell.x) + 4.0, 2.0, float(cell.y) + 4.0)
		if not WorldUtil.is_road(world, probe):
			continue
		var dir: Vector3 = WorldUtil.road_direction(world, probe)
		var side := Vector3(-dir.z, 0.0, dir.x)
		var junction: bool = WorldUtil.is_road(world, probe + dir * 9.0) and WorldUtil.is_road(world, probe - dir * 9.0) \
			and WorldUtil.is_road(world, probe + side * 9.0) and WorldUtil.is_road(world, probe - side * 9.0)
		var edge_info: Array = _find_sidewalk(world, probe, side)
		if edge_info.is_empty():
			continue
		var spot: Vector3 = edge_info[0]
		var out_dir: Vector3 = edge_info[1]
		if junction:
			if counts["signs"] < max_signs:
				var kind: int = RoadSigns.Kind.STOP if (cell.x / scan_step + cell.y / scan_step) % 2 == 0 else RoadSigns.Kind.YIELD
				_place(RoadSigns.make_sign(kind), spot + dir * 7.0, -dir, "signs")
				_place(RoadSigns.make_sign(RoadSigns.Kind.CROSSWALK), spot - dir * 7.0, dir, "signs")
			continue
		var h: int = absi(cell.x * 7 + cell.y * 13) / scan_step
		match h % 6:
			0:
				if counts["signs"] < max_signs:
					_place(RoadSigns.make_sign(RoadSigns.Kind.SPEED, 40 if h % 12 == 0 else 60 if h % 18 == 0 else 50), spot, -dir, "signs")
			1, 4:
				if counts["benches"] < max_benches:
					_place(StreetFurniture.make_bench(), spot + out_dir * 0.6, -out_dir, "benches")
					if counts["bins"] < max_bins:
						_place(StreetFurniture.make_trash_bin(), spot + out_dir * 0.6 + dir * 1.6, out_dir, "bins")
			2:
				if counts["bus_stops"] < max_bus_stops:
					var stop_name: String = BUS_STOP_NAMES[counts["bus_stops"] % BUS_STOP_NAMES.size()]
					_place(StreetFurniture.make_bus_stop(stop_name), spot + out_dir * 1.2, -out_dir, "bus_stops", 4.0)
				elif counts["bins"] < max_bins:
					_place(StreetFurniture.make_trash_bin(), spot, out_dir, "bins")
			3:
				if counts["boards"] < max_boards:
					var b: Array = BOARDS[counts["boards"] % BOARDS.size()]
					_place(StreetFurniture.make_info_board(String(b[0]), String(b[1]), b[2]), spot + out_dir * 0.8, -out_dir, "boards")
			5:
				if counts["signs"] < max_signs:
					_place(RoadSigns.make_sign(RoadSigns.Kind.DIRECTION), spot, -dir, "signs")
	print("RoadDecor: ", counts)

# Ҷойи пиёдарав: аввалин нуқтаи берун аз асфалт дар паҳлӯи роҳ, ки
# ҳамвор аст (бино нест) ва байни роҳ ва он девор нест.
func _find_sidewalk(world: World3D, probe: Vector3, side: Vector3) -> Array:
	var road_y: float = WorldUtil.ground_height(world, probe, 0.0)
	for sgn in [1.0, -1.0]:
		var s: Vector3 = side * sgn
		for d in [5.0, 6.5, 8.0, 10.0]:
			var p: Vector3 = probe + s * d
			if WorldUtil.is_road(world, p):
				continue
			var hit: Dictionary = WorldUtil.raycast_ground(world, p)
			if hit.is_empty():
				break
			var gy: float = (hit.get("position", Vector3.ZERO) as Vector3).y
			if absf(gy - road_y) > 0.6:
				break
			if not _clear_line(world, Vector3(probe.x, road_y + 1.0, probe.z), Vector3(p.x, gy + 1.0, p.z)):
				break
			if _too_close(p, 3.0):
				break
			# Пиёдарав бояд каме васеъ бошад: 1.5 м дуртар ҳам ҳамвор
			var far_hit: Dictionary = WorldUtil.raycast_ground(world, p + s * 1.5)
			if far_hit.is_empty() or absf((far_hit.get("position", Vector3.ZERO) as Vector3).y - road_y) > 0.6:
				break
			return [Vector3(p.x, gy, p.z), s]
	return []

func _clear_line(world: World3D, a: Vector3, b: Vector3) -> bool:
	var q := PhysicsRayQueryParameters3D.create(a, b)
	q.collide_with_areas = false
	var hit: Dictionary = world.direct_space_state.intersect_ray(q)
	return hit.is_empty() or not (hit.get("collider") is StaticBody3D)

func _too_close(p: Vector3, dist: float) -> bool:
	for q in placed:
		if Vector2(q.x - p.x, q.z - p.z).length() < dist:
			return true
	return false

# face_dir: самте, ки рӯи объект (-Z) ба он нигоҳ кунад
func _place(node: Node3D, pos: Vector3, face_dir: Vector3, key: String, spacing: float = 1.2) -> void:
	if WorldUtil.is_road(get_world_3d(), Vector3(pos.x, 2.0, pos.z)): # дар роҳ чизе набошад
		node.free()
		return
	if _too_close(pos, spacing):
		node.free()
		return
	var y: float = WorldUtil.ground_height(get_world_3d(), pos, pos.y)
	_optimize(node, 95.0 if key == "signs" or key == "bus_stops" else 65.0)
	add_child(node)
	node.global_position = Vector3(pos.x, y, pos.z)
	var f := Vector3(face_dir.x, 0.0, face_dir.z).normalized()
	if f.length() > 0.01:
		node.look_at(node.global_position + f, Vector3.UP)
	placed.append(node.global_position)
	counts[key] = int(counts[key]) + 1

# Барои телефон: ашёи дур кашида намешавад (visibility range) ва қисмҳои хурд соя намепартоянд
func _optimize(node: Node, range_end: float) -> void:
	for c in node.get_children():
		if c is GeometryInstance3D:
			var g := c as GeometryInstance3D
			g.visibility_range_end = range_end
			g.visibility_range_end_margin = 6.0
			g.visibility_range_fade_mode = GeometryInstance3D.VISIBILITY_RANGE_FADE_DISABLED
			if c is MeshInstance3D and ((c as MeshInstance3D).mesh is BoxMesh) and ((c as MeshInstance3D).mesh as BoxMesh).size.length() < 0.6:
				g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_optimize(c, range_end)
