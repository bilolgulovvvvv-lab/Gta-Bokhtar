extends Node3D
# GLB-ҳои реалии Geniye (2027-01-01): палма, бинои сталинӣ, краб.
# Айнан копӣ — ранг/материал дигар намешавад, аз нав сохта намешавад.

const PALM := "res://City/Objects/coconut_palm.glb"
const APARTMENT := "res://City/Buildings/stalin_apartment.glb"
const CRAB := "res://City/Objects/crab_stand.glb"

func _ready() -> void:
	await get_tree().physics_frame
	var palms := 0
	# Палмаҳо дар хиёбони марказӣ ба ҷойи дарахти мультӣ (паси тротуар)
	for side in [-1.0, 1.0]:
		var z := -100.0
		while z <= 100.0:
			if absf(z + 88.0) > 9.0 and absf(z + 52.0) > 9.0 and absf(z + 16.0) > 9.0 \
					and absf(z - 12.0) > 9.0 and absf(z - 48.0) > 9.0 and absf(z - 84.0) > 9.0:
				var pos := Vector3(26.0 + side * 6.9, 0.0, z + (10.0 if side > 0.0 else 0.0))
				_hide_near("RefTree", pos, 4.0)
				if _place(PALM, "RealPalm%d" % palms, pos, float(palms) * 1.7, 0.85, true):
					palms += 1
			z += 20.0
	# Палмаҳо дар Дубай
	for side in [-1.0, 1.0]:
		var z := -60.0
		while z <= 60.0:
			if _place(PALM, "DubaiPalm%d" % palms, Vector3(620.0 + side * 8.5, 0.0, z), float(palms) * 2.3, 0.9, true):
				palms += 1
			z += 24.0
	# Бинои сталинӣ подряд дар қатори хиёбон, фасад ба кӯча.
	# Модел 32x16x32 м, масштаб 0.55 = 17.6 м бар, 8.8 чуқурӣ, 17.8 баландӣ.
	var apartments := 0
	for spec in [[38.2, -66.0, -PI * 0.5], [13.8, -66.0, PI * 0.5],
			[38.2, 66.0, -PI * 0.5], [13.8, 66.0, PI * 0.5]]:
		var pos := Vector3(spec[0], 0.0, spec[1])
		_hide_near("GlbBuilding", pos, 11.0)
		if _place(APARTMENT, "StalinApartment%d" % apartments, pos, spec[2], 0.55, false):
			apartments += 1
	# Краб — лавҳа/дукони моҳӣ назди қаҳвахона ва дар Дубай, дар роҳ не
	var crabs := 0
	if _place(CRAB, "CrabStand", Vector3(34.6, 0.0, -46.0), -PI * 0.5, 1.3, false):
		crabs += 1
	if _place(CRAB, "DubaiCrab", Vector3(630.5, 0.0, 20.0), -PI * 0.5, 1.3, false):
		crabs += 1
	print("REAL_GLB palms ", palms, " apartments ", apartments, " crabs ", crabs)

func _hide_near(prefix: String, pos: Vector3, radius: float) -> void:
	for n in get_parent().find_children(prefix + "*", "Node3D", true, false):
		var p := (n as Node3D).global_position
		if Vector2(p.x - pos.x, p.z - pos.z).length() < radius:
			(n as Node3D).visible = false
			for c in n.find_children("*", "CollisionShape3D", true, false):
				(c as CollisionShape3D).disabled = true

func _place(path: String, node_name: String, pos: Vector3, rot_y: float, sc: float, trunk_only: bool) -> bool:
	if not ResourceLoader.exists(path):
		print("REAL_GLB missing ", path)
		return false
	var packed: PackedScene = load(path)
	if packed == null:
		return false
	var holder := Node3D.new()
	holder.name = node_name
	var inst: Node = packed.instantiate()
	holder.add_child(inst)
	add_child(holder)
	var aabb := AABB()
	var have := false
	for node in inst.find_children("*", "MeshInstance3D", true, false):
		var mi := node as MeshInstance3D
		if mi.mesh != null:
			var rel: Transform3D = holder.global_transform.affine_inverse() * mi.global_transform
			var box: AABB = rel * mi.get_aabb()
			aabb = box if not have else aabb.merge(box)
			have = true
			mi.visibility_range_end = 320.0
	if not have:
		holder.queue_free()
		return false
	holder.scale = Vector3.ONE * sc
	holder.rotation.y = rot_y
	# Поёни AABB аниқ ба замин (0.10): на ҳаво, на зери замин
	holder.position = Vector3(pos.x, 0.10 - aabb.position.y * sc, pos.z)
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var col := BoxShape3D.new()
	if trunk_only:
		col.size = Vector3(0.7, 6.0, 0.7)
		shape.position = Vector3(0.0, 3.0, 0.0)
	else:
		col.size = aabb.size
		shape.position = aabb.get_center()
	shape.shape = col
	body.add_child(shape)
	holder.add_child(body)
	print("REAL_GLB ", node_name, " base_y=", snappedf(0.10, 0.001),
		" size=", (aabb.size * sc).snapped(Vector3(0.1, 0.1, 0.1)))
	return true
