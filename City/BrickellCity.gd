extends Node3D
# Brickell Miami-и Geniye (City/brickell.glb, аз quantization ба формати
# Godot гардонда шуд, танҳо Block_*): бино/манораҳои худи GLB айнан
# копӣ — материал, ранг, текстура бетағйир, аз нав сохта намешавад.
# Блокҳо дар марказ паси қаторҳо ва дар Дубай, поён аниқ ба замин,
# коллизия ҳаст, дар роҳ не, каҷ не (гардиш танҳо 90°).

const PATH := "res://City/brickell.glb"

func _ready() -> void:
	if not ResourceLoader.exists(PATH):
		return
	await get_tree().physics_frame
	await get_tree().physics_frame
	var packed: PackedScene = load(PATH)
	if packed == null:
		return
	var template: Node = packed.instantiate()
	var blocks: Array = []
	for node in template.find_children("*", "MeshInstance3D", true, false):
		var mi := node as MeshInstance3D
		if mi != null and mi.mesh != null and mi.name.begins_with("Block_"):
			# AABB-и ҷаҳонӣ дар дохили GLB (масштаб/ҷойи node)
			var aabb: AABB = mi.transform * mi.get_aabb()
			if aabb.size.y > 30.0:
				blocks.append([mi, aabb])
	if blocks.is_empty():
		template.free()
		return
	# [ҷой, баландии мақсад, гардиш] — маркази Бохтар паси қаторҳо
	var spots: Array = [
		[Vector3(128.0, 0, -72.0), 92.0, -PI * 0.5],
		[Vector3(128.0, 0, 18.0), 76.0, -PI * 0.5],
		[Vector3(128.0, 0, 102.0), 84.0, -PI * 0.5],
		[Vector3(-128.0, 0, -42.0), 88.0, PI * 0.5],
		[Vector3(-128.0, 0, 58.0), 72.0, PI * 0.5],
		[Vector3(-58.0, 0, -162.0), 95.0, 0.0],
		[Vector3(34.0, 0, -166.0), 80.0, 0.0],
		[Vector3(-24.0, 0, 158.0), 86.0, PI],
		[Vector3(72.0, 0, 152.0), 74.0, PI],
		# Дубай (620,0): манораҳои Brickell мисли Miami
		[Vector3(538.0, 0, -52.0), 90.0, PI * 0.5],
		[Vector3(538.0, 0, 48.0), 78.0, PI * 0.5],
		[Vector3(702.0, 0, -38.0), 94.0, -PI * 0.5],
		[Vector3(702.0, 0, 62.0), 82.0, -PI * 0.5],
	]
	var placed := 0
	for i in range(spots.size()):
		var centre: Vector3 = spots[i][0]
		var target_h: float = float(spots[i][1])
		var src: MeshInstance3D = blocks[(i * 5 + 1) % blocks.size()][0]
		var aabb: AABB = blocks[(i * 5 + 1) % blocks.size()][1]
		var s: float = target_h / aabb.size.y
		# Пойгоҳ аз 58 м калон нашавад — ба роҳ набарояд
		s = minf(s, 58.0 / maxf(aabb.size.x, aabb.size.z))
		var holder := Node3D.new()
		holder.name = "BrickellBlock%d" % placed
		holder.position = Vector3(centre.x, 0.10, centre.z)
		holder.rotation.y = float(spots[i][2])
		add_child(holder)
		var inst := src.duplicate() as MeshInstance3D
		inst.name = "BrickellBuilding"
		var c: Vector3 = aabb.get_center()
		var vec := Vector3(c.x, aabb.position.y, c.z)
		inst.transform = Transform3D(src.transform.basis * s,
			(src.transform.origin - vec) * s)
		inst.visibility_range_end = 650.0
		inst.visibility_range_end_margin = 60.0
		holder.add_child(inst)
		var body := StaticBody3D.new()
		var shape := CollisionShape3D.new()
		var col := BoxShape3D.new()
		var h: float = aabb.size.y * s
		col.size = Vector3(aabb.size.x * s, h, aabb.size.z * s)
		shape.shape = col
		shape.position = Vector3(0, h * 0.5, 0)
		body.add_child(shape)
		holder.add_child(body)
		placed += 1
	template.free()
	print("BRICKELL total ", placed)
