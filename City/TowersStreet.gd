extends Node3D
# 5 манораи GLB-и Geniye айнан копӣ (материал/ранг бетағйир):
# як кӯчаи пурра (x=82) пайдарпай подряд дар ҳар ду тараф + Дубай.
# Поён аз AABB аниқ ба замин, коллизия ҳаст, дар роҳ не, каҷ не.

const PATHS: Array[String] = [
	"res://City/Buildings/tower_slim_bright.glb",
	"res://City/Buildings/tower_folded_metal.glb",
	"res://City/Buildings/tower_white_grid.glb",
	"res://City/Buildings/tower_stepped_crown.glb",
	"res://City/Buildings/tower_round_harbour.glb",
]

func _ready() -> void:
	await get_tree().physics_frame
	await get_tree().physics_frame
	var scenes: Array[PackedScene] = []
	for path in PATHS:
		if ResourceLoader.exists(path):
			var packed: PackedScene = load(path)
			if packed != null:
				scenes.append(packed)
	if scenes.is_empty():
		return
	# [ҷой, баландии мақсад, гардиш] — кӯчаи шарқӣ x=82, ҳар ду тараф,
	# марказҳо байни чорроҳаҳо, пайдарпай 5 намуд такрор мешавад
	var spots: Array = []
	var zs: Array[float] = [-106.0, -70.0, -34.0, -2.0, 30.0, 66.0, 96.0]
	for side in [-1.0, 1.0]:
		for z in zs:
			spots.append([Vector3(82.0 + side * 20.0, 0.0, z), 0.0, -side * PI * 0.5])
	# Дубай: 4 манора дар кунҷҳои марказ
	spots.append([Vector3(566.0, 0.0, -72.0), 0.0, PI * 0.5])
	spots.append([Vector3(566.0, 0.0, 72.0), 0.0, PI * 0.5])
	spots.append([Vector3(674.0, 0.0, -72.0), 0.0, -PI * 0.5])
	spots.append([Vector3(674.0, 0.0, 72.0), 0.0, -PI * 0.5])
	var heights: Array[float] = [78.0, 64.0, 58.0, 70.0, 66.0]
	var placed := 0
	for i in range(spots.size()):
		var centre: Vector3 = spots[i][0]
		_hide_near(centre, 19.0)
		var holder := Node3D.new()
		holder.name = "TowerStreet%d" % placed
		var inst: Node = scenes[i % scenes.size()].instantiate()
		holder.add_child(inst)
		add_child(holder)
		var aabb := AABB()
		var have := false
		for node in inst.find_children("*", "MeshInstance3D", true, false):
			var mi := node as MeshInstance3D
			if mi != null and mi.mesh != null:
				var rel: Transform3D = holder.global_transform.affine_inverse() * mi.global_transform
				var box: AABB = rel * mi.get_aabb()
				aabb = box if not have else aabb.merge(box)
				have = true
				mi.visibility_range_end = 650.0
				mi.visibility_range_end_margin = 60.0
		if not have or aabb.size.y <= 0.01:
			holder.queue_free()
			continue
		var target_h: float = heights[i % heights.size()]
		var s: float = target_h / aabb.size.y
		# Пойгоҳ аз 27 м калон нашавад — ба роҳ/тротуар набарояд
		s = minf(s, 27.0 / maxf(aabb.size.x, aabb.size.z))
		holder.scale = Vector3.ONE * s
		holder.rotation.y = float(spots[i][2])
		# Маркази AABB ба ҷой, поён аниқ ба сангфарш (0.10)
		var c: Vector3 = aabb.get_center()
		var offset := Vector3(c.x, aabb.position.y, c.z).rotated(Vector3.UP, holder.rotation.y) * s
		holder.position = Vector3(centre.x - offset.x, 0.10 - offset.y, centre.z - offset.z)
		var body := StaticBody3D.new()
		var shape := CollisionShape3D.new()
		var col := BoxShape3D.new()
		var fp := Vector3(aabb.size.x, aabb.size.y, aabb.size.z) * s
		if absf(sin(holder.rotation.y)) > 0.5:
			fp = Vector3(fp.z, fp.y, fp.x)
		col.size = fp
		shape.shape = col
		shape.position = Vector3(centre.x, 0.10 + fp.y * 0.5, centre.z)
		body.add_child(shape)
		add_child(body)
		placed += 1
	print("TOWERS_STREET total ", placed)

func _hide_near(pos: Vector3, radius: float) -> void:
	for n in get_parent().find_children("*", "Node3D", true, false):
		var node := n as Node3D
		if node == self or is_ancestor_of(node):
			continue
		if not (node.name.begins_with("GlbBuilding") or node.name.contains("Stalin") or node.name.contains("stalin")):
			continue
		var p := node.global_position
		if Vector2(p.x - pos.x, p.z - pos.z).length() < radius:
			node.visible = false
			for c in node.find_children("*", "CollisionShape3D", true, false):
				(c as CollisionShape3D).disabled = true
