extends Node3D
# 5 бинои истиқоматии GLB (аз корбар, 2027-01-01): айнан копӣ, бе тағйири
# материал. Андозаи ҳақиқӣ (метр) нигоҳ дошта мешавад — танҳо агар ҷой
# танг бошад, баробар (бе кашиш) хурд мешавад. Фасад ба роҳ, дар роҳ не,
# болои бинои дигар не, дар замини ҳамвор. Коллизия ҳаст.

const PATHS: Array[String] = [
	"res://City/Buildings/apt_brick.glb",
	"res://City/Buildings/apt_corner_shops.glb",
	"res://City/Buildings/apt_modern.glb",
	"res://City/Buildings/apt_walkup.glb",
	"res://City/Buildings/apt_slab_pillars.glb",
]
const MAX_BUILDINGS := 36
const SCAN_RADIUS := 460.0
const SCAN_STEP := 14.0
const SETBACK := 2.5          # фосила аз канори роҳ то фасад
const MIN_GAP := 6.0          # фосила байни биноҳо

var placed_rects: Array = []  # [center Vector2, half Vector2, angle]
var placed := 0

func _ready() -> void:
	# Интизор: биноҳо/манораҳои дигар аввал сохта ва коллизияашон фаъол шавад
	for i in range(8):
		await get_tree().physics_frame
	var models: Array = []
	for path in PATHS:
		if not ResourceLoader.exists(path):
			continue
		var packed: PackedScene = load(path)
		if packed == null:
			continue
		var probe: Node3D = packed.instantiate()
		var aabb := _local_aabb(probe)
		probe.free()
		if aabb.size.y > 0.5:
			models.append([packed, aabb])
	if models.is_empty():
		return
	var world := get_world_3d()
	var rng := RandomNumberGenerator.new()
	rng.seed = 2027
	var probes := 0
	var x := -SCAN_RADIUS
	while x <= SCAN_RADIUS and placed < MAX_BUILDINGS:
		var z := -SCAN_RADIUS
		while z <= SCAN_RADIUS and placed < MAX_BUILDINGS:
			probes += 1
			if probes % 120 == 0:
				await get_tree().physics_frame
			var p := Vector3(x + rng.randf_range(-3.0, 3.0), 0.0, z + rng.randf_range(-3.0, 3.0))
			z += SCAN_STEP
			if _excluded(p) or not WorldUtil.is_road(world, p):
				continue
			var dir: Vector3 = WorldUtil.road_direction(world, p)
			dir.y = 0.0
			if dir.length() < 0.5:
				continue
			dir = dir.normalized()
			var normal := Vector3(-dir.z, 0.0, dir.x)
			for side in [1.0, -1.0]:
				if placed >= MAX_BUILDINGS:
					break
				var model: Array = models[placed % models.size()]
				_try_place(world, p, dir, normal * side, model)
		x += SCAN_STEP
	print("APARTMENT_DISTRICT placed ", placed, " models ", models.size())

func _try_place(world: World3D, road_p: Vector3, dir: Vector3, out: Vector3, model: Array) -> bool:
	# Канори роҳ: аз марказ берун то роҳ тамом шавад
	var edge := -1.0
	var d := 1.0
	while d <= 16.0:
		if not WorldUtil.is_road(world, road_p + out * d):
			edge = d
			break
		d += 1.0
	if edge < 0.0:
		return false
	var aabb: AABB = model[1]
	# Андозаи ҳақиқӣ; агар аз 60 м дарозтар бошад, баробар хурд мешавад
	var s := minf(1.0, 60.0 / maxf(aabb.size.x, 1.0))
	var half := Vector2(aabb.size.x, aabb.size.z) * s * 0.5
	var centre := road_p + out * (edge + SETBACK + half.y)
	if _excluded(centre):
		return false
	var angle := atan2(-out.x, -out.z) # пеши модел (+Z) ба роҳ
	var c2 := Vector2(centre.x, centre.z)
	for r in placed_rects:
		if c2.distance_to(r[0]) < (half.length() + (r[1] as Vector2).length()) * 0.72 + MIN_GAP:
			return false
	# Ҳамаи пойгоҳ: роҳ нест, бино/монеа нест, замин ҳамвор
	var basis_x := dir
	var basis_z := -out
	var gmin := 999.0
	var gmax := -999.0
	var nx := maxi(2, int(half.x / 3.0))
	var nz := maxi(2, int(half.y / 3.0))
	for ix in range(-nx, nx + 1):
		for iz in range(-nz, nz + 1):
			var q := centre + basis_x * (float(ix) / nx * (half.x + 1.0)) + basis_z * (float(iz) / nz * (half.y + 1.0))
			if WorldUtil.is_road(world, q):
				return false
			var ray := PhysicsRayQueryParameters3D.create(q + Vector3(0, 120, 0), q + Vector3(0, -12, 0))
			var hit: Dictionary = world.direct_space_state.intersect_ray(ray)
			if hit.is_empty():
				return false
			var hy: float = (hit.position as Vector3).y
			var g: float = WorldUtil.ground_height(world, q, hy)
			if hy > g + 0.8: # чизе болои замин ҳаст (бино, манора, девор)
				return false
			gmin = minf(gmin, g)
			gmax = maxf(gmax, g)
	if gmax - gmin > 1.6:
		return false
	_spawn(model, centre, angle, s, gmin)
	placed_rects.append([c2, half, angle])
	return true

func _spawn(model: Array, centre: Vector3, angle: float, s: float, ground_y: float) -> void:
	var aabb: AABB = model[1]
	var holder := Node3D.new()
	holder.name = "AptBuilding%d" % placed
	var inst: Node3D = (model[0] as PackedScene).instantiate()
	holder.add_child(inst)
	add_child(holder)
	holder.scale = Vector3.ONE * s
	holder.rotation.y = angle
	var c := aabb.get_center()
	var off := Vector3(c.x, 0.0, c.z).rotated(Vector3.UP, angle) * s
	# Поён каме зери замин, то дар нишебӣ дар ҳаво намонад
	holder.position = Vector3(centre.x - off.x, ground_y - 0.15 - aabb.position.y * s, centre.z - off.z)
	for n in inst.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		mi.visibility_range_end = 520.0
		mi.visibility_range_end_margin = 40.0
	var body := StaticBody3D.new()
	body.name = "AptCollision%d" % placed
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(aabb.size.x * 0.92, aabb.size.y, aabb.size.z * 0.92) * s
	shape.shape = box
	body.add_child(shape)
	add_child(body)
	body.global_position = Vector3(centre.x, ground_y + box.size.y * 0.5, centre.z)
	body.rotation.y = angle
	placed += 1

func _excluded(p: Vector3) -> bool:
	# Маркази шаҳр (қаторҳо, манораҳо, диско, бозор) ва Дубай дахл надорад
	if absf(p.x) < 150.0 and absf(p.z) < 185.0:
		return true
	if p.x > 470.0:
		return true
	return false

func _local_aabb(root_node: Node3D) -> AABB:
	var out := AABB()
	var have := false
	for n in root_node.find_children("*", "MeshInstance3D", true, false):
		var mi := n as MeshInstance3D
		if mi.mesh == null:
			continue
		var t := Transform3D.IDENTITY
		var cur: Node = mi
		while cur != null and cur != root_node:
			t = (cur as Node3D).transform * t
			cur = cur.get_parent()
		var b: AABB = t * mi.get_aabb()
		out = b if not have else out.merge(b)
		have = true
	return out
