extends Node3D
# GLB-ҳои реалии Geniye (2027-01-01): палма, бинои сталинӣ, краб.
# Айнан копӣ — ранг/материал дигар намешавад, аз нав сохта намешавад.
# Фармони Geniye: ҲАМАИ дарахтон ба палма иваз шаванд (конусӣ/
# мультӣ/RefTree намонад), бинои сталинӣ дар ҷойҳои зебо зиёдтар.

const PALM := "res://City/Objects/coconut_palm.glb"
const APARTMENT := "res://City/Buildings/stalin_apartment.glb"
const CRAB := "res://City/Objects/crab_stand.glb"

# Текстураи GLB пикселӣ нашавад: ранг/материал бетағйир, танҳо
# филтри аниқ (mipmap + anisotropic) — барги палма аз дур тоза.
func _sharpen(mesh: Mesh) -> void:
	if mesh == null:
		return
	for s in range(mesh.get_surface_count()):
		var mat := mesh.surface_get_material(s) as BaseMaterial3D
		if mat != null:
			mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC

func _ready() -> void:
	# RefTree-ҳо баъди 1 physics frame сохта мешаванд — интизор шав
	for i in range(3):
		await get_tree().physics_frame
	var positions: Array[Vector3] = []
	var replaced := 0
	# 1) Ҳамаи дарахти кӯҳна: ҷояшро гир, худашро пинҳон кун
	for prefix in ["RefTree", "AvenueTree", "RoadTree"]:
		for n in get_parent().find_children(prefix + "*", "Node3D", true, false):
			var node := n as Node3D
			var p := node.global_position
			node.visible = false
			for c in node.find_children("*", "CollisionShape3D", true, false):
				(c as CollisionShape3D).disabled = true
			replaced += 1
			_add_palm_spot(positions, Vector3(p.x, 0.0, p.z))
	# Дарахти харита (Tree_Conifer/Chinar) дар _beautify_map аллакай пинҳон аст
	# 2) Дубай: палма дар ҳама кӯчаҳо (3 амудӣ), назди чорроҳа не
	for gx in [-56.0, 0.0, 56.0]:
		for side in [-1.0, 1.0]:
			var z := -84.0
			while z <= 84.0:
				var near_cross := false
				for gz in [-56.0, 0.0, 56.0]:
					if absf(z - gz) < 11.0:
						near_cross = true
				if not near_cross:
					_add_palm_spot(positions, Vector3(620.0 + gx + side * 8.5, 0.0, z))
				z += 21.0
	var palms := _place_palms_multimesh(positions)
	# 3) Бинои сталинӣ: қаторҳо подряд, кунҷҳо, охири хиёбон, Дубай.
	# Модел 32x16x32 м, масштаб 0.55 = 17.6 м бар, 8.8 чуқурӣ, 17.8 баландӣ.
	var specs: Array = [
		# Хиёбони марказӣ (x=26): мобайн + охирҳо
		[38.2, -66.0, -PI * 0.5], [13.8, -66.0, PI * 0.5],
		[38.2, 66.0, -PI * 0.5], [13.8, 66.0, PI * 0.5],
		[38.2, -102.0, -PI * 0.5], [13.8, -102.0, PI * 0.5],
		[38.2, 102.0, -PI * 0.5], [13.8, 102.0, PI * 0.5],
		# Кӯчаи ғарбӣ (x=-30) ва шарқӣ (x=82), кунҷҳо
		[-17.8, -66.0, -PI * 0.5], [-42.2, -66.0, PI * 0.5],
		[-17.8, 66.0, -PI * 0.5], [-42.2, 66.0, PI * 0.5],
		[94.2, -66.0, -PI * 0.5], [69.8, -66.0, PI * 0.5],
		[94.2, 66.0, -PI * 0.5], [69.8, 66.0, PI * 0.5],
		# Дубай: қатори хиёбони марказӣ, ба ҷойи бинои ҳамвор
		[601.0, -42.0, PI * 0.5], [639.0, -42.0, -PI * 0.5],
		[601.0, 28.0, PI * 0.5], [639.0, 28.0, -PI * 0.5],
	]
	var apartments := 0
	for spec in specs:
		var pos := Vector3(spec[0], 0.0, spec[1])
		_hide_buildings_near(pos, 11.0)
		if _place(APARTMENT, "StalinApartment%d" % apartments, pos, spec[2], 0.55, false):
			apartments += 1
	# Краб — лавҳа/дукони моҳӣ назди қаҳвахона ва дар Дубай, дар роҳ не
	var crabs := 0
	if _place(CRAB, "CrabStand", Vector3(34.6, 0.0, -46.0), -PI * 0.5, 1.3, false):
		crabs += 1
	if _place(CRAB, "DubaiCrab", Vector3(630.5, 0.0, 20.0), -PI * 0.5, 1.3, false):
		crabs += 1
	print("REAL_GLB palms ", palms, " replaced_trees ", replaced,
		" apartments ", apartments, " crabs ", crabs)
	print("ALL_PALMS old_trees_hidden ", replaced, " palms_total ", palms)

func _add_palm_spot(positions: Array[Vector3], pos: Vector3) -> void:
	# Палма дар роҳ набошад (Geniye): асфалти шабака + Дубай
	for vx in [-86.0, -30.0, 26.0, 82.0]:
		if absf(pos.x - vx) < 4.2 and pos.z > -128.0 and pos.z < 112.0:
			return
	for hz in [-124.0, -88.0, -52.0, -16.0, 12.0, 48.0, 84.0, 108.0]:
		if absf(pos.z - hz) < 4.2 and pos.x > -90.0 and pos.x < 86.0:
			return
	for gx in [564.0, 620.0, 676.0]:
		if absf(pos.x - gx) < 7.6 and absf(pos.z) < 92.0:
			return
	for gz in [-56.0, 0.0, 56.0]:
		if absf(pos.z - gz) < 7.6 and absf(pos.x - 620.0) < 92.0:
			return
	# Пеши дари DISCO CLUB (37.5,-33.6) ва дари дигарро набанд
	if Vector2(pos.x - 37.5, pos.z + 33.6).length() < 7.0:
		return
	for p in positions:
		if Vector2(p.x - pos.x, p.z - pos.z).length() < 6.0:
			return
	positions.append(pos)

# Ҳама палмаҳо MultiMesh: ҳар mesh-и GLB як draw call, телефон сабук.
# Коллизия: як StaticBody, ҳар тана як shape.
func _place_palms_multimesh(positions: Array[Vector3]) -> int:
	if positions.is_empty() or not ResourceLoader.exists(PALM):
		print("REAL_GLB missing ", PALM)
		return 0
	var packed: PackedScene = load(PALM)
	if packed == null:
		return 0
	var template: Node = packed.instantiate()
	add_child(template)
	var parts: Array = [] # [mesh, rel_transform]
	var aabb := AABB()
	var have := false
	for node in template.find_children("*", "MeshInstance3D", true, false):
		var mi := node as MeshInstance3D
		if mi.mesh == null:
			continue
		var rel: Transform3D = (template as Node3D).global_transform.affine_inverse() * mi.global_transform
		_sharpen(mi.mesh)
		parts.append([mi.mesh, rel])
		var box: AABB = rel * mi.get_aabb()
		aabb = box if not have else aabb.merge(box)
		have = true
	template.queue_free()
	if not have:
		return 0
	var body := StaticBody3D.new()
	body.name = "PalmTrunks"
	add_child(body)
	for part in parts:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = part[0]
		mm.instance_count = positions.size()
		for i in range(positions.size()):
			var sc := 0.82 + 0.05 * float(i % 4)
			var basis := Basis(Vector3.UP, float(i) * 1.7).scaled(Vector3.ONE * sc)
			var origin := positions[i] + Vector3(0.0, 0.10 - aabb.position.y * sc, 0.0)
			mm.set_instance_transform(i, Transform3D(basis, origin) * (part[1] as Transform3D))
		var mmi := MultiMeshInstance3D.new()
		mmi.name = "AllPalms"
		mmi.multimesh = mm
		mmi.custom_aabb = AABB(Vector3(-200.0, -5.0, -200.0), Vector3(1000.0, 40.0, 400.0)) # Дубай ҳам дида шавад
		add_child(mmi)
	for i in range(positions.size()):
		var shape := CollisionShape3D.new()
		var col := BoxShape3D.new()
		col.size = Vector3(0.7, 6.0, 0.7)
		shape.shape = col
		shape.position = positions[i] + Vector3(0.0, 3.0, 0.0)
		body.add_child(shape)
	print("ALL_PALMS multimesh parts ", parts.size(), " instances ", positions.size(),
		" base_y=", snappedf(0.10, 0.001), " height=", snappedf(aabb.size.y * 0.85, 0.1))
	return positions.size()

func _hide_buildings_near(pos: Vector3, radius: float) -> void:
	for n in get_parent().find_children("*", "Node3D", true, false):
		var node := n as Node3D
		if node == self or is_ancestor_of(node):
			continue
		if not (node.name.begins_with("GlbBuilding") or node.name.contains("building_")):
			continue
		var p := node.global_position
		if Vector2(p.x - pos.x, p.z - pos.z).length() < radius:
			node.visible = false
			for c in node.find_children("*", "CollisionShape3D", true, false):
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
			_sharpen(mi.mesh)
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
