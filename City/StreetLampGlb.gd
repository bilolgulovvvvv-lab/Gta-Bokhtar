extends Node3D
# Чароғи кӯчаи GLB-и Geniye (double-arm street lamp, айнан копӣ).
# Дар канори роҳ, дар роҳ не, поён ба замин. Чароғи кӯҳнаи RefLamp пинҳон.

const LAMP_PATH := "res://City/Objects/street_lamp.glb"
const GRID_VERTICAL_X: Array[float] = [-86.0, -30.0, 26.0, 82.0]
const GRID_HORIZONTAL_Z: Array[float] = [-124.0, -88.0, -52.0, -16.0, 12.0, 48.0, 84.0, 108.0]
const TARGET_HEIGHT := 7.0

var placed: int = 0

func _ready() -> void:
	name = "StreetLampGlb"
	if not ResourceLoader.exists(LAMP_PATH):
		return
	var packed: PackedScene = load(LAMP_PATH)
	if packed == null:
		return
	# Андозаи ҳақиқии модел аз AABB
	var probe: Node3D = packed.instantiate()
	add_child(probe)
	var aabb := _merged_aabb(probe)
	probe.queue_free()
	if aabb.size.y <= 0.01:
		return
	var sc: float = TARGET_HEIGHT / aabb.size.y
	var ground_off: float = -aabb.position.y * sc + 0.10
	# Кӯчаҳои амудӣ: ҳар ду канор, бозубанд ба болои роҳ
	for vx in GRID_VERTICAL_X:
		var z: float = -112.0
		while z < 104.0:
			if not _near_cross(z):
				for side in [-1.0, 1.0]:
					_place(packed, Vector3(vx + side * 5.8, ground_off, z), 0.0, sc)
			z += 28.0
	# Кӯчаҳои кундаланг
	for hz in GRID_HORIZONTAL_Z:
		var x: float = -74.0
		while x < 78.0:
			var near_v := false
			for vx2 in GRID_VERTICAL_X:
				if absf(x - vx2) < 9.0:
					near_v = true
			if not near_v:
				for side in [-1.0, 1.0]:
					_place(packed, Vector3(x, ground_off, hz + side * 5.8), PI * 0.5, sc)
			x += 28.0
	print("STREET_LAMP_GLB placed ", placed)
	_hide_old_lamps()

func _near_cross(z: float) -> bool:
	for hz in GRID_HORIZONTAL_Z:
		if absf(z - hz) < 7.0:
			return true
	return false

func _place(packed: PackedScene, pos: Vector3, rot_y: float, sc: float) -> void:
	var inst: Node3D = packed.instantiate()
	inst.name = "StreetLamp%d" % placed
	inst.position = pos
	inst.rotation.y = rot_y
	inst.scale = Vector3(sc, sc, sc)
	for node in inst.find_children("*", "MeshInstance3D", true, false):
		(node as MeshInstance3D).visibility_range_end = 280.0
	add_child(inst)
	# Коллизияи сутун
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = 0.22
	cyl.height = TARGET_HEIGHT
	shape.shape = cyl
	shape.position = Vector3(pos.x, TARGET_HEIGHT * 0.5, pos.z)
	body.add_child(shape)
	add_child(body)
	placed += 1

func _merged_aabb(root: Node) -> AABB:
	var result := AABB()
	var first := true
	for node in root.find_children("*", "MeshInstance3D", true, false):
		var mi := node as MeshInstance3D
		if mi.mesh == null:
			continue
		var box: AABB = mi.global_transform * mi.mesh.get_aabb()
		if first:
			result = box
			first = false
		else:
			result = result.merge(box)
	return result

func _hide_old_lamps() -> void:
	# RefLamp-ҳо дертар сохта мешаванд — чанд бор санҷ
	for i in range(6):
		await get_tree().create_timer(1.0).timeout
		var parent := get_parent()
		if parent == null:
			return
		var hidden := 0
		for child in parent.get_children():
			if child.name.begins_with("RefLamp") and (child as Node3D).visible:
				(child as Node3D).visible = false
				hidden += 1
		if hidden > 0:
			print("STREET_LAMP_GLB old hidden ", hidden)
