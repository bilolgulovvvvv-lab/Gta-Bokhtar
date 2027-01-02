extends Node
class_name HumanoidModel

# GTA-BOKHTAR
# Gameplay/Player/HumanoidModel.gd
# Созандаи модели мукаммали 3D инсон бо скелети узвҳо ва AnimationPlayer барои Godot 4

# Персонажҳои GLB-и Geniye: ҳамаи одамони бозича ба инҳо табдил мешаванд.
# 5 намуд омехта: Business, Wood, Sports, Delivery, Construction.
const CHARACTER_GLBS: Array[String] = [
	"res://Gameplay/Pedestrians/business_male.glb",
	"res://Gameplay/Pedestrians/wood_male.glb",
	"res://Gameplay/Pedestrians/sports_male.glb",
	"res://Gameplay/Pedestrians/delivery_male.glb",
	"res://Gameplay/Pedestrians/construction_male.glb",
]
const WOMAN_GLBS: Array[String] = [
	"res://Gameplay/Pedestrians/woman_new_colors.glb",
	"res://Gameplay/Pedestrians/woman_realistic.glb",
]
static var _character_counter: int = 0
static var _character_cache: Dictionary = {}

static func create_humanoid(
	is_player: bool = false,
	jacket_color: Color = Color(0.12, 0.28, 0.48),
	pants_color: Color = Color(0.15, 0.18, 0.22),
	skin_color: Color = Color(0.82, 0.62, 0.48),
	hair_color: Color = Color(0.10, 0.08, 0.07),
	has_pistol: bool = true,
	force_woman: bool = false
) -> Node3D:
	_character_counter += 1
	# Занҳои GLB-и Geniye (2027-01-02): чеҳраи занонаи реали, айнан копӣ.
	# Rig/аниматсия надоранд — бадан ҳангоми роҳ ҷунбиши нарм мекунад.
	if not is_player and not has_pistol and (force_woman or _character_counter % 3 == 0):
		var wpath: String = WOMAN_GLBS[_character_counter % WOMAN_GLBS.size()]
		if not _character_cache.has(wpath):
			_character_cache[wpath] = load(wpath) if ResourceLoader.exists(wpath) else null
		var wpacked: PackedScene = _character_cache[wpath] as PackedScene
		if wpacked != null:
			var wroot := Node3D.new()
			wroot.name = "Model"
			wroot.set_meta("is_woman", true)
			wroot.set_meta("character_type", wpath.get_file().get_basename())
			var woman: Node3D = wpacked.instantiate() as Node3D
			woman.name = "Character"
			# AABB: баландӣ 1.904, поён -0.954; ба 1.68 м хурд, пой дар y=0
			var wsc: float = 1.68 / 1.904174
			woman.scale = Vector3.ONE * wsc
			woman.position.y = 0.953531 * wsc
			woman.rotation.y = PI
			wroot.add_child(woman)
			var wap := AnimationPlayer.new()
			wap.name = "AnimationPlayer"
			wroot.add_child(wap)
			var wlib := AnimationLibrary.new()
			for spec in [["idle", 2.0, 0.008, 0.01], ["walk", 0.8, 0.035, 0.045], ["run", 0.55, 0.055, 0.07], ["jump", 0.6, 0.0, 0.0], ["crouch", 0.5, -0.30, 0.0], ["shoot", 0.2, 0.0, 0.0]]:
				var wa := Animation.new()
				wa.length = spec[1]
				wa.loop_mode = Animation.LOOP_LINEAR
				var pt: int = wa.add_track(Animation.TYPE_POSITION_3D)
				wa.track_set_path(pt, NodePath("Character"))
				var base_y: float = woman.position.y
				wa.track_insert_key(pt, 0.0, Vector3(0, base_y + (spec[2] if spec[0] == "crouch" else 0.0), 0))
				wa.track_insert_key(pt, wa.length * 0.5, Vector3(0, base_y + spec[2], 0))
				wa.track_insert_key(pt, wa.length, Vector3(0, base_y + (spec[2] if spec[0] == "crouch" else 0.0), 0))
				var rt: int = wa.add_track(Animation.TYPE_ROTATION_3D)
				wa.track_set_path(rt, NodePath("Character"))
				wa.track_insert_key(rt, 0.0, Quaternion(Vector3.UP, PI) * Quaternion(Vector3.BACK, spec[3]))
				wa.track_insert_key(rt, wa.length * 0.5, Quaternion(Vector3.UP, PI) * Quaternion(Vector3.BACK, -spec[3]))
				wa.track_insert_key(rt, wa.length, Quaternion(Vector3.UP, PI) * Quaternion(Vector3.BACK, spec[3]))
				wlib.add_animation(spec[0], wa)
			wap.add_animation_library("", wlib)
			wap.play("idle")
			print("GLB_WOMAN type=", wpath.get_file(), " total=", _character_counter)
			return wroot
	var type_idx: int = 0 if is_player else (_character_counter % CHARACTER_GLBS.size())
	var path: String = CHARACTER_GLBS[type_idx]
	if not _character_cache.has(path):
		_character_cache[path] = load(path) if ResourceLoader.exists(path) else null
	var packed: PackedScene = _character_cache[path] as PackedScene
	if packed == null:
		# GLB дар GitHub набошад, бозӣ бо одами процедуралӣ кор мекунад
		return _create_humanoid_procedural(is_player, jacket_color, pants_color, skin_color, hair_color, has_pistol)
	var root: Node3D = Node3D.new()
	root.name = "Model"
	root.set_meta("character_type", path.get_file().get_basename())
	var character: Node3D = packed.instantiate() as Node3D
	character.name = "Character"
	# Моделҳо ~1.75 м, пой аниқ дар y=0, рӯ ба +Z; бозӣ ба -Z меравад
	character.rotation.y = PI
	var sc: float = 0.97 + float(_character_counter % 4) * 0.02
	character.scale = Vector3.ONE * sc
	root.add_child(character)
	var skels: Array[Node] = character.find_children("*", "Skeleton3D", true, false)
	if not skels.is_empty():
		var skeleton: Skeleton3D = skels[0] as Skeleton3D
		var skel_path: String = "Character/" + str(character.get_path_to(skeleton))
		_add_character_animations(root, skeleton, skel_path)
		if has_pistol:
			var attach := BoneAttachment3D.new()
			attach.name = "PistolAttach"
			attach.bone_name = "Bip01 R Hand"
			skeleton.add_child(attach)
			if is_player:
				# Силоҳҳои GLB-и Geniye дар дасти рост (айнан копӣ)
				var weapons := Node3D.new()
				weapons.name = "Weapons"
				attach.add_child(weapons)
				var pistol := _create_pistol_mesh()
				pistol.name = "Pistol"
				weapons.add_child(pistol)
				var glb_weapons := {
					"EnergyShotgun": "res://Gameplay/Weapons/energy_shotgun.glb",
					"SniperRifle": "res://Gameplay/Weapons/sniper_rifle.glb",
					"FreezeGun": "res://Gameplay/Weapons/freeze_gun.glb",
					"RailGun": "res://Gameplay/Weapons/rail_gun.glb",
					"RotaryGun": "res://Gameplay/Weapons/rotary_gun.glb",
				}
				for wname in glb_weapons:
					var wpath: String = glb_weapons[wname]
					if ResourceLoader.exists(wpath):
						var wpacked: PackedScene = load(wpath)
						if wpacked != null:
							var wnode: Node3D = wpacked.instantiate() as Node3D
							wnode.name = wname
							wnode.visible = false
							wnode.scale = Vector3.ONE * 1.25
							for wm in wnode.find_children("*", "MeshInstance3D", true, false):
								var wmi := wm as MeshInstance3D
								if wmi.name.to_lower().contains("collision"):
									wmi.visible = false
								elif wmi.mesh != null:
									for si in range(wmi.mesh.get_surface_count()):
										var mm: Material = wmi.mesh.surface_get_material(si)
										if mm != null and mm.resource_name == "Collision":
											wmi.visible = false
							weapons.add_child(wnode)
				print("GLB_WEAPONS in hand=", weapons.get_child_count())
			else:
				attach.add_child(_create_pistol_mesh())
		# Занҳо: ҳар сеюм одами ғайри бозигар — мӯйи дароз + юбкаи ранга.
		# GLB-и зан нест, аз ҳамин rig вариант месозем (ғайриошкор).
		if not is_player and not has_pistol and (force_woman or _character_counter % 3 == 0):
			_make_woman(root, skeleton)
	print("GLB_CHARACTER type=", path.get_file(), " total=", _character_counter)
	return root

const WOMAN_DRESS: Array[Color] = [
	Color(0.45, 0.16, 0.20), Color(0.32, 0.22, 0.42), Color(0.16, 0.34, 0.36),
	Color(0.48, 0.34, 0.20), Color(0.20, 0.30, 0.46), Color(0.48, 0.26, 0.32),
]

static func _attach_aligned(skeleton: Skeleton3D, names: Array[String], node_name: String, mesh: MeshInstance3D, offset: Vector3) -> bool:
	for bn in names:
		var idx: int = skeleton.find_bone(bn)
		if idx >= 0:
			var a := BoneAttachment3D.new()
			a.name = node_name
			a.bone_name = bn
			skeleton.add_child(a)
			# Устухонҳо меҳвари худро доранд: ислоҳ кун, то юбка/муй рост истад
			var rest: Transform3D = skeleton.get_bone_global_rest(idx)
			mesh.transform = rest.affine_inverse() * Transform3D(Basis.IDENTITY, offset)
			a.add_child(mesh)
			return true
	return false

static func _make_woman(root: Node3D, _skeleton: Skeleton3D) -> void:
	root.set_meta("is_woman", true)
	var dress: Color = WOMAN_DRESS[_character_counter % WOMAN_DRESS.size()]
	var hair_colors: Array[Color] = [Color(0.08, 0.05, 0.04), Color(0.25, 0.13, 0.06), Color(0.45, 0.28, 0.12)]
	var hair_col: Color = hair_colors[_character_counter % hair_colors.size()]
	# Мӯй/юбка ба худи бадан (root) мечаспанд, на ба устухон: rig-ҳои
	# гуногун меҳвари устухонро гуногун доранд ва юбка кундаланг мешуд.
	# Root рӯ ба -Z, пас пушт +Z аст.
	var hair := MeshInstance3D.new()
	hair.name = "WomanHair"
	var cap := CapsuleMesh.new()
	cap.radius = 0.09
	cap.height = 0.45
	hair.mesh = cap
	hair.material_override = _mat(hair_col, 0.85, 0.0)
	hair.scale = Vector3(1.0, 1.0, 0.7)
	hair.position = Vector3(0.0, 1.44, 0.09)
	root.add_child(hair)
	# Юбка: конуси кушод аз камар то зону, ранги либос
	var skirt := MeshInstance3D.new()
	skirt.name = "WomanSkirt"
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.16
	cyl.bottom_radius = 0.21
	cyl.height = 0.5
	cyl.radial_segments = 20
	skirt.mesh = cyl
	skirt.material_override = _mat(dress, 0.7, 0.0)
	skirt.position = Vector3(0.0, 0.72, 0.0)
	root.add_child(skirt)
	# Камарбанд
	var belt := MeshInstance3D.new()
	belt.name = "WomanBelt"
	var bc := CylinderMesh.new()
	bc.top_radius = 0.17
	bc.bottom_radius = 0.17
	bc.height = 0.07
	bc.radial_segments = 20
	belt.mesh = bc
	belt.material_override = _mat(dress.darkened(0.35), 0.6, 0.0)
	belt.position = Vector3(0.0, 0.98, 0.0)
	root.add_child(belt)

# GLB-ҳо аниматсия надоранд (rig 80-81 устухон): idle/walk/run/jump/crouch/shoot
# бо трекҳои устухон сохта мешаванд, то ҳама ҷойҳои кӯҳна кор кунанд.
static func _add_character_animations(root: Node3D, skeleton: Skeleton3D, skel_path: String) -> void:
	var anim_player := AnimationPlayer.new()
	anim_player.name = "AnimationPlayer"
	root.add_child(anim_player)
	var lib := AnimationLibrary.new()
	lib.add_animation("idle", _bone_anim(skeleton, skel_path, 2.0, true, 0.04, 0.03, 0.0))
	lib.add_animation("walk", _bone_anim(skeleton, skel_path, 0.8, true, 0.5, 0.35, 0.035))
	lib.add_animation("run", _bone_anim(skeleton, skel_path, 0.55, true, 0.8, 0.65, 0.06))
	lib.add_animation("jump", _bone_anim(skeleton, skel_path, 0.6, false, 0.45, -0.8, 0.0))
	lib.add_animation("crouch", _bone_anim(skeleton, skel_path, 0.5, true, 0.0, 0.0, -0.32, true))
	var shoot := Animation.new()
	shoot.length = 0.2
	_add_bone_track(shoot, skeleton, skel_path, "Bip01 R UpperArm", [Vector2(0.0, -1.35), Vector2(0.05, -1.55), Vector2(0.2, -1.35)])
	lib.add_animation("shoot", shoot)
	anim_player.add_animation_library("", lib)
	anim_player.play("idle")

static func _bone_anim(skeleton: Skeleton3D, skel_path: String, length: float, loop: bool, leg_swing: float, arm_swing: float, bob: float, crouch: bool = false) -> Animation:
	var anim := Animation.new()
	anim.length = length
	anim.loop_mode = Animation.LOOP_LINEAR if loop else Animation.LOOP_NONE
	var half: float = length * 0.5
	if crouch:
		_add_bone_track(anim, skeleton, skel_path, "Bip01 L Thigh", [Vector2(0.0, 0.85), Vector2(length, 0.85)])
		_add_bone_track(anim, skeleton, skel_path, "Bip01 R Thigh", [Vector2(0.0, 0.85), Vector2(length, 0.85)])
		_add_bone_track(anim, skeleton, skel_path, "Bip01 L Calf", [Vector2(0.0, -1.15), Vector2(length, -1.15)])
		_add_bone_track(anim, skeleton, skel_path, "Bip01 R Calf", [Vector2(0.0, -1.15), Vector2(length, -1.15)])
	else:
		_add_bone_track(anim, skeleton, skel_path, "Bip01 L Thigh", [Vector2(0.0, leg_swing), Vector2(half, -leg_swing), Vector2(length, leg_swing)])
		_add_bone_track(anim, skeleton, skel_path, "Bip01 R Thigh", [Vector2(0.0, -leg_swing), Vector2(half, leg_swing), Vector2(length, -leg_swing)])
		_add_bone_track(anim, skeleton, skel_path, "Bip01 L Calf", [Vector2(0.0, 0.0), Vector2(half * 0.5, -leg_swing * 0.9), Vector2(half, 0.0), Vector2(length, 0.0)])
		_add_bone_track(anim, skeleton, skel_path, "Bip01 R Calf", [Vector2(0.0, 0.0), Vector2(half, 0.0), Vector2(half * 1.5, -leg_swing * 0.9), Vector2(length, 0.0)])
		_add_bone_track(anim, skeleton, skel_path, "Bip01 L UpperArm", [Vector2(0.0, -arm_swing), Vector2(half, arm_swing), Vector2(length, -arm_swing)])
		_add_bone_track(anim, skeleton, skel_path, "Bip01 R UpperArm", [Vector2(0.0, arm_swing), Vector2(half, -arm_swing), Vector2(length, arm_swing)])
	if bob != 0.0:
		var track: int = anim.add_track(Animation.TYPE_POSITION_3D)
		anim.track_set_path(track, NodePath("Character"))
		if crouch or bob < 0.0:
			anim.track_insert_key(track, 0.0, Vector3(0, bob, 0))
			anim.track_insert_key(track, length, Vector3(0, bob, 0))
		else:
			anim.track_insert_key(track, 0.0, Vector3.ZERO)
			anim.track_insert_key(track, half * 0.5, Vector3(0, bob, 0))
			anim.track_insert_key(track, half, Vector3.ZERO)
			anim.track_insert_key(track, half * 1.5, Vector3(0, bob, 0))
			anim.track_insert_key(track, length, Vector3.ZERO)
	return anim

static func _add_bone_track(anim: Animation, skeleton: Skeleton3D, skel_path: String, bone_name: String, keys: Array) -> void:
	var idx: int = skeleton.find_bone(bone_name)
	if idx < 0:
		return
	var rest_q: Quaternion = skeleton.get_bone_rest(idx).basis.get_rotation_quaternion()
	# Дастҳо дар A-pose кушодаанд: каме поён мекунем, то табиӣ шавад
	var down_q := Quaternion.IDENTITY
	if bone_name.contains("UpperArm") and anim.length > 0.3:
		down_q = Quaternion(Vector3.UP, 0.55 if bone_name.contains(" L ") else -0.55)
	var track: int = anim.add_track(Animation.TYPE_ROTATION_3D)
	anim.track_set_path(track, NodePath(skel_path + ":" + bone_name))
	for k in keys:
		var kv: Vector2 = k
		anim.track_insert_key(track, kv.x, rest_q * down_q * Quaternion(Vector3.BACK, kv.y))

static func _create_humanoid_procedural(
	is_player: bool = false,
	jacket_color: Color = Color(0.12, 0.28, 0.48),
	pants_color: Color = Color(0.15, 0.18, 0.22),
	skin_color: Color = Color(0.82, 0.62, 0.48),
	hair_color: Color = Color(0.10, 0.08, 0.07),
	has_pistol: bool = true
) -> Node3D:
	var root: Node3D = Node3D.new()
	root.name = "Model"

	# Pelvis / Hips (Маркази ҳаракат ва вазн)
	var pelvis: Node3D = Node3D.new()
	pelvis.name = "Pelvis"
	pelvis.position = Vector3(0.0, 0.92, 0.0)
	root.add_child(pelvis)

	var pelvis_mesh: MeshInstance3D = MeshInstance3D.new()
	pelvis_mesh.name = "PelvisMesh"
	var p_mesh: BoxMesh = BoxMesh.new()
	p_mesh.size = Vector3(0.36, 0.16, 0.24)
	pelvis_mesh.mesh = p_mesh
	pelvis_mesh.material_override = _mat(pants_color, 0.6, 0.05)
	pelvis.add_child(pelvis_mesh)

	# --- ТОРС (Torso / Chest & Jacket) ---
	var spine: Node3D = Node3D.new()
	spine.name = "Spine"
	spine.position = Vector3(0.0, 0.1, 0.0)
	pelvis.add_child(spine)

	var chest: MeshInstance3D = MeshInstance3D.new()
	chest.name = "Chest"
	var chest_mesh: CapsuleMesh = CapsuleMesh.new()
	chest_mesh.radius = 0.21
	chest_mesh.height = 0.52
	chest_mesh.radial_segments = 24
	chest.mesh = chest_mesh
	chest.position = Vector3(0.0, 0.25, 0.0)
	chest.material_override = _mat(jacket_color, 0.45, 0.15)
	spine.add_child(chest)

	# Шарф ё қайтарии гардан
	var collar: MeshInstance3D = MeshInstance3D.new()
	collar.name = "Collar"
	var col_mesh: BoxMesh = BoxMesh.new()
	col_mesh.size = Vector3(0.24, 0.08, 0.22)
	collar.mesh = col_mesh
	collar.position = Vector3(0.0, 0.48, 0.0)
	collar.material_override = _mat(jacket_color.darkened(0.25), 0.5, 0.1)
	spine.add_child(collar)

	# --- САР ВА РӮЙ (Head, Hair, Eyes) ---
	var head_pivot: Node3D = Node3D.new()
	head_pivot.name = "HeadPivot"
	head_pivot.position = Vector3(0.0, 0.55, 0.0)
	spine.add_child(head_pivot)

	var head_mesh: MeshInstance3D = MeshInstance3D.new()
	head_mesh.name = "Head"
	var h_mesh: SphereMesh = SphereMesh.new()
	h_mesh.radius = 0.13
	h_mesh.height = 0.28
	h_mesh.radial_segments = 24
	h_mesh.rings = 16
	head_mesh.mesh = h_mesh
	head_mesh.position = Vector3(0.0, 0.14, 0.0)
	head_mesh.material_override = _mat(skin_color, 0.65, 0.02)
	head_pivot.add_child(head_mesh)

	# Мӯй (Hair)
	var hair: MeshInstance3D = MeshInstance3D.new()
	hair.name = "Hair"
	var hair_mesh: SphereMesh = SphereMesh.new()
	hair_mesh.radius = 0.14
	hair_mesh.height = 0.14
	hair_mesh.radial_segments = 12
	hair_mesh.rings = 6
	hair.mesh = hair_mesh
	hair.scale = Vector3(1.0, 0.7, 1.0)
	hair.position = Vector3(0.0, 0.24, -0.01)
	hair.material_override = _mat(hair_color, 0.85, 0.0)
	head_pivot.add_child(hair)

	# Чашмҳо (Eyes)
	var left_eye: MeshInstance3D = MeshInstance3D.new()
	var eye_box: BoxMesh = BoxMesh.new()
	eye_box.size = Vector3(0.04, 0.03, 0.02)
	var eye_mat: StandardMaterial3D = _mat(Color(0.1, 0.15, 0.2), 0.2, 0.0)
	left_eye.mesh = eye_box
	left_eye.material_override = eye_mat
	left_eye.position = Vector3(-0.06, 0.16, -0.125)
	head_pivot.add_child(left_eye)

	var right_eye: MeshInstance3D = MeshInstance3D.new()
	right_eye.mesh = eye_box
	right_eye.material_override = eye_mat
	right_eye.position = Vector3(0.06, 0.16, -0.125)
	head_pivot.add_child(right_eye)

	# Рӯйи зинда: бинӣ, даҳон, абрӯ, гӯш, гардан
	var nose := MeshInstance3D.new()
	var nose_mesh := SphereMesh.new()
	nose_mesh.radius = 0.025
	nose_mesh.height = 0.06
	nose.mesh = nose_mesh
	nose.position = Vector3(0.0, 0.11, -0.135)
	nose.material_override = _mat(skin_color.darkened(0.08), 0.65, 0.02)
	head_pivot.add_child(nose)
	var mouth := MeshInstance3D.new()
	var mouth_mesh := BoxMesh.new()
	mouth_mesh.size = Vector3(0.055, 0.012, 0.01)
	mouth.mesh = mouth_mesh
	mouth.position = Vector3(0.0, 0.045, -0.125)
	mouth.material_override = _mat(Color(0.45, 0.22, 0.20), 0.6, 0.0)
	head_pivot.add_child(mouth)
	for sx in [-1.0, 1.0]:
		var brow := MeshInstance3D.new()
		var brow_mesh := BoxMesh.new()
		brow_mesh.size = Vector3(0.05, 0.012, 0.01)
		brow.mesh = brow_mesh
		brow.position = Vector3(sx * 0.06, 0.205, -0.125)
		brow.material_override = _mat(hair_color, 0.85, 0.0)
		head_pivot.add_child(brow)
		var ear := MeshInstance3D.new()
		var ear_mesh := SphereMesh.new()
		ear_mesh.radius = 0.03
		ear_mesh.height = 0.07
		ear.mesh = ear_mesh
		ear.position = Vector3(sx * 0.13, 0.13, 0.0)
		ear.material_override = _mat(skin_color, 0.65, 0.02)
		head_pivot.add_child(ear)
	var neck := MeshInstance3D.new()
	var neck_mesh := CylinderMesh.new()
	neck_mesh.top_radius = 0.05
	neck_mesh.bottom_radius = 0.06
	neck_mesh.height = 0.12
	neck.mesh = neck_mesh
	neck.position = Vector3(0.0, -0.02, 0.0)
	neck.material_override = _mat(skin_color, 0.65, 0.02)
	head_pivot.add_child(neck)
	# Мӯйи қафо
	var hair_back := MeshInstance3D.new()
	var hb_mesh := SphereMesh.new()
	hb_mesh.radius = 0.135
	hb_mesh.height = 0.24
	hair_back.mesh = hb_mesh
	hair_back.position = Vector3(0.0, 0.16, 0.035)
	hair_back.scale = Vector3(1.0, 1.0, 0.75)
	hair_back.material_override = _mat(hair_color, 0.85, 0.0)
	head_pivot.add_child(hair_back)
	# Камарбанд ва рахти курта
	var belt := MeshInstance3D.new()
	var belt_mesh := BoxMesh.new()
	belt_mesh.size = Vector3(0.38, 0.05, 0.26)
	belt.mesh = belt_mesh
	belt.position = Vector3(0.0, 0.06, 0.0)
	belt.material_override = _mat(Color(0.08, 0.06, 0.05), 0.5, 0.2)
	pelvis.add_child(belt)
	var stripe := MeshInstance3D.new()
	var stripe_mesh := BoxMesh.new()
	stripe_mesh.size = Vector3(0.05, 0.42, 0.02)
	stripe.mesh = stripe_mesh
	stripe.position = Vector3(0.0, 0.25, -0.205)
	stripe.material_override = _mat(Color(0.92, 0.92, 0.92), 0.6, 0.0)
	spine.add_child(stripe)

	# --- ДАСТИ ЧАП (Left Arm) ---
	var left_shoulder: Node3D = Node3D.new()
	left_shoulder.name = "LeftShoulder"
	left_shoulder.position = Vector3(-0.26, 0.44, 0.0)
	spine.add_child(left_shoulder)

	var left_upper_arm: MeshInstance3D = MeshInstance3D.new()
	var arm_mesh: CapsuleMesh = CapsuleMesh.new()
	arm_mesh.radius = 0.06
	arm_mesh.height = 0.28
	arm_mesh.radial_segments = 8
	left_upper_arm.mesh = arm_mesh
	left_upper_arm.position = Vector3(0.0, -0.13, 0.0)
	left_upper_arm.material_override = _mat(jacket_color, 0.45, 0.15)
	left_shoulder.add_child(left_upper_arm)

	var left_elbow: Node3D = Node3D.new()
	left_elbow.name = "LeftElbow"
	left_elbow.position = Vector3(0.0, -0.26, 0.0)
	left_shoulder.add_child(left_elbow)

	var left_forearm: MeshInstance3D = MeshInstance3D.new()
	var forearm_mesh: CapsuleMesh = CapsuleMesh.new()
	forearm_mesh.radius = 0.05
	forearm_mesh.height = 0.26
	forearm_mesh.radial_segments = 8
	left_forearm.mesh = forearm_mesh
	left_forearm.position = Vector3(0.0, -0.12, 0.0)
	left_forearm.material_override = _mat(skin_color, 0.65, 0.02)
	left_elbow.add_child(left_forearm)

	var left_hand: MeshInstance3D = MeshInstance3D.new()
	var hand_mesh: SphereMesh = SphereMesh.new()
	hand_mesh.radius = 0.05
	hand_mesh.height = 0.10
	hand_mesh.radial_segments = 8
	hand_mesh.rings = 6
	left_hand.mesh = hand_mesh
	left_hand.position = Vector3(0.0, -0.26, 0.0)
	left_hand.material_override = _mat(skin_color, 0.65, 0.02)
	left_elbow.add_child(left_hand)

	# --- ДАСТИ РОСТ (Right Arm) бо АСЛИҲА ---
	var right_shoulder: Node3D = Node3D.new()
	right_shoulder.name = "RightShoulder"
	right_shoulder.position = Vector3(0.26, 0.44, 0.0)
	spine.add_child(right_shoulder)

	var right_upper_arm: MeshInstance3D = MeshInstance3D.new()
	right_upper_arm.mesh = arm_mesh
	right_upper_arm.position = Vector3(0.0, -0.13, 0.0)
	right_upper_arm.material_override = _mat(jacket_color, 0.45, 0.15)
	right_shoulder.add_child(right_upper_arm)

	var right_elbow: Node3D = Node3D.new()
	right_elbow.name = "RightElbow"
	right_elbow.position = Vector3(0.0, -0.26, 0.0)
	right_shoulder.add_child(right_elbow)

	var right_forearm: MeshInstance3D = MeshInstance3D.new()
	right_forearm.mesh = forearm_mesh
	right_forearm.position = Vector3(0.0, -0.12, 0.0)
	right_forearm.material_override = _mat(skin_color, 0.65, 0.02)
	right_elbow.add_child(right_forearm)

	var right_hand: MeshInstance3D = MeshInstance3D.new()
	right_hand.name = "RightHand"
	right_hand.mesh = hand_mesh
	right_hand.position = Vector3(0.0, -0.26, 0.0)
	right_hand.material_override = _mat(skin_color, 0.65, 0.02)
	right_elbow.add_child(right_hand)

	# Аслиҳаҳои дасти рост (Weapons Arsenal)
	var weapons: Node3D = Node3D.new()
	weapons.name = "Weapons"
	right_hand.add_child(weapons)

	if is_player:
		var pistol: Node3D = _create_pistol_mesh()
		pistol.name = "Pistol"
		pistol.position = Vector3(0.0, -0.06, -0.10)
		pistol.rotation_degrees = Vector3(0.0, 180.0, 0.0)
		weapons.add_child(pistol)

		var ak47: Node3D = _create_ak47_mesh()
		ak47.name = "AK47"
		ak47.position = Vector3(0.0, -0.06, -0.15)
		ak47.rotation_degrees = Vector3(0.0, 180.0, 0.0)
		ak47.visible = false
		weapons.add_child(ak47)

		var shotgun: Node3D = _create_shotgun_mesh()
		shotgun.name = "Shotgun"
		shotgun.position = Vector3(0.0, -0.06, -0.18)
		shotgun.rotation_degrees = Vector3(0.0, 180.0, 0.0)
		shotgun.visible = false
		weapons.add_child(shotgun)
	elif has_pistol:
		var pistol: Node3D = _create_pistol_mesh()
		pistol.name = "Pistol"
		pistol.position = Vector3(0.0, -0.06, -0.10)
		pistol.rotation_degrees = Vector3(0.0, 180.0, 0.0)
		weapons.add_child(pistol)

	# --- ПОИ ЧАП (Left Leg) ---
	var left_hip: Node3D = Node3D.new()
	left_hip.name = "LeftHip"
	left_hip.position = Vector3(-0.12, -0.05, 0.0)
	pelvis.add_child(left_hip)

	var left_thigh: MeshInstance3D = MeshInstance3D.new()
	var leg_mesh: CapsuleMesh = CapsuleMesh.new()
	leg_mesh.radius = 0.07
	leg_mesh.height = 0.42
	leg_mesh.radial_segments = 8
	left_thigh.mesh = leg_mesh
	left_thigh.position = Vector3(0.0, -0.20, 0.0)
	left_thigh.material_override = _mat(pants_color, 0.6, 0.05)
	left_hip.add_child(left_thigh)

	var left_knee: Node3D = Node3D.new()
	left_knee.name = "LeftKnee"
	left_knee.position = Vector3(0.0, -0.40, 0.0)
	left_hip.add_child(left_knee)

	var left_shin: MeshInstance3D = MeshInstance3D.new()
	var shin_mesh: CapsuleMesh = CapsuleMesh.new()
	shin_mesh.radius = 0.06
	shin_mesh.height = 0.42
	shin_mesh.radial_segments = 8
	left_shin.mesh = shin_mesh
	left_shin.position = Vector3(0.0, -0.20, 0.0)
	left_shin.material_override = _mat(pants_color, 0.6, 0.05)
	left_knee.add_child(left_shin)

	var left_shoe: MeshInstance3D = MeshInstance3D.new()
	var shoe_mesh: BoxMesh = BoxMesh.new()
	shoe_mesh.size = Vector3(0.13, 0.10, 0.24)
	left_shoe.mesh = shoe_mesh
	left_shoe.position = Vector3(0.0, -0.42, -0.05)
	left_shoe.material_override = _mat(Color(0.10, 0.11, 0.13), 0.3, 0.1)
	left_knee.add_child(left_shoe)

	# --- ПОИ РОСТ (Right Leg) ---
	var right_hip: Node3D = Node3D.new()
	right_hip.name = "RightHip"
	right_hip.position = Vector3(0.12, -0.05, 0.0)
	pelvis.add_child(right_hip)

	var right_thigh: MeshInstance3D = MeshInstance3D.new()
	right_thigh.mesh = leg_mesh
	right_thigh.position = Vector3(0.0, -0.20, 0.0)
	right_thigh.material_override = _mat(pants_color, 0.6, 0.05)
	right_hip.add_child(right_thigh)

	var right_knee: Node3D = Node3D.new()
	right_knee.name = "RightKnee"
	right_knee.position = Vector3(0.0, -0.40, 0.0)
	right_hip.add_child(right_knee)

	var right_shin: MeshInstance3D = MeshInstance3D.new()
	right_shin.mesh = shin_mesh
	right_shin.position = Vector3(0.0, -0.20, 0.0)
	right_shin.material_override = _mat(pants_color, 0.6, 0.05)
	right_knee.add_child(right_shin)

	var right_shoe: MeshInstance3D = MeshInstance3D.new()
	right_shoe.mesh = shoe_mesh
	right_shoe.position = Vector3(0.0, -0.42, -0.05)
	right_shoe.material_override = _mat(Color(0.10, 0.11, 0.13), 0.3, 0.1)
	right_knee.add_child(right_shoe)

	# --- ANIMATION PLAYER & ANIMATIONS ---
	var anim_player: AnimationPlayer = AnimationPlayer.new()
	anim_player.name = "AnimationPlayer"
	root.add_child(anim_player)

	var anim_lib: AnimationLibrary = AnimationLibrary.new()

	# 1. IDLE Animation
	var anim_idle: Animation = Animation.new()
	anim_idle.length = 2.0
	anim_idle.loop_mode = Animation.LOOP_LINEAR
	_add_track_v3(anim_idle, "Pelvis:position", [
		Vector2(0.0, 0.92), Vector2(1.0, 0.94), Vector2(2.0, 0.92)
	])
	_add_track_rot(anim_idle, "Pelvis/Spine/LeftShoulder:rotation", [
		Vector2(0.0, 0.05), Vector2(1.0, 0.08), Vector2(2.0, 0.05)
	], "z")
	_add_track_rot(anim_idle, "Pelvis/Spine/RightShoulder:rotation", [
		Vector2(0.0, -0.05), Vector2(1.0, -0.08), Vector2(2.0, -0.05)
	], "z")
	anim_lib.add_animation("idle", anim_idle)

	# 2. WALK Animation
	var anim_walk: Animation = Animation.new()
	anim_walk.length = 0.8
	anim_walk.loop_mode = Animation.LOOP_LINEAR
	_add_track_rot(anim_walk, "Pelvis/LeftHip:rotation", [
		Vector2(0.0, 0.45), Vector2(0.4, -0.45), Vector2(0.8, 0.45)
	], "x")
	_add_track_rot(anim_walk, "Pelvis/RightHip:rotation", [
		Vector2(0.0, -0.45), Vector2(0.4, 0.45), Vector2(0.8, -0.45)
	], "x")
	_add_track_rot(anim_walk, "Pelvis/LeftHip/LeftKnee:rotation", [
		Vector2(0.0, 0.05), Vector2(0.2, 0.35), Vector2(0.4, 0.0), Vector2(0.8, 0.05)
	], "x")
	_add_track_rot(anim_walk, "Pelvis/RightHip/RightKnee:rotation", [
		Vector2(0.0, 0.0), Vector2(0.4, 0.05), Vector2(0.6, 0.35), Vector2(0.8, 0.0)
	], "x")
	_add_track_rot(anim_walk, "Pelvis/Spine/LeftShoulder:rotation", [
		Vector2(0.0, -0.35), Vector2(0.4, 0.35), Vector2(0.8, -0.35)
	], "x")
	_add_track_rot(anim_walk, "Pelvis/Spine/RightShoulder:rotation", [
		Vector2(0.0, 0.35), Vector2(0.4, -0.35), Vector2(0.8, 0.35)
	], "x")
	anim_lib.add_animation("walk", anim_walk)

	# 3. RUN Animation
	var anim_run: Animation = Animation.new()
	anim_run.length = 0.55
	anim_run.loop_mode = Animation.LOOP_LINEAR
	_add_track_rot(anim_run, "Pelvis/Spine:rotation", [
		Vector2(0.0, 0.16), Vector2(0.28, 0.14), Vector2(0.55, 0.16)
	], "x")
	_add_track_rot(anim_run, "Pelvis/LeftHip:rotation", [
		Vector2(0.0, 0.75), Vector2(0.275, -0.70), Vector2(0.55, 0.75)
	], "x")
	_add_track_rot(anim_run, "Pelvis/RightHip:rotation", [
		Vector2(0.0, -0.70), Vector2(0.275, 0.75), Vector2(0.55, -0.70)
	], "x")
	_add_track_rot(anim_run, "Pelvis/LeftHip/LeftKnee:rotation", [
		Vector2(0.0, 0.1), Vector2(0.14, 0.65), Vector2(0.275, 0.0), Vector2(0.55, 0.1)
	], "x")
	_add_track_rot(anim_run, "Pelvis/RightHip/RightKnee:rotation", [
		Vector2(0.0, 0.0), Vector2(0.275, 0.1), Vector2(0.41, 0.65), Vector2(0.55, 0.0)
	], "x")
	_add_track_rot(anim_run, "Pelvis/Spine/LeftShoulder:rotation", [
		Vector2(0.0, -0.65), Vector2(0.275, 0.65), Vector2(0.55, -0.65)
	], "x")
	_add_track_rot(anim_run, "Pelvis/Spine/RightShoulder:rotation", [
		Vector2(0.0, 0.65), Vector2(0.275, -0.65), Vector2(0.55, 0.65)
	], "x")
	anim_lib.add_animation("run", anim_run)

	# 4. JUMP Animation
	var anim_jump: Animation = Animation.new()
	anim_jump.length = 0.6
	anim_jump.loop_mode = Animation.LOOP_NONE
	_add_track_rot(anim_jump, "Pelvis/LeftHip:rotation", [Vector2(0.0, 0.4), Vector2(0.6, 0.4)], "x")
	_add_track_rot(anim_jump, "Pelvis/RightHip:rotation", [Vector2(0.0, 0.4), Vector2(0.6, 0.4)], "x")
	_add_track_rot(anim_jump, "Pelvis/LeftHip/LeftKnee:rotation", [Vector2(0.0, 0.6), Vector2(0.6, 0.6)], "x")
	_add_track_rot(anim_jump, "Pelvis/RightHip/RightKnee:rotation", [Vector2(0.0, 0.6), Vector2(0.6, 0.6)], "x")
	_add_track_rot(anim_jump, "Pelvis/Spine/LeftShoulder:rotation", [Vector2(0.0, -0.8), Vector2(0.6, -0.8)], "x")
	_add_track_rot(anim_jump, "Pelvis/Spine/RightShoulder:rotation", [Vector2(0.0, -0.8), Vector2(0.6, -0.8)], "x")
	anim_lib.add_animation("jump", anim_jump)

	# 5. CROUCH Animation
	var anim_crouch: Animation = Animation.new()
	anim_crouch.length = 0.5
	anim_crouch.loop_mode = Animation.LOOP_LINEAR
	_add_track_v3(anim_crouch, "Pelvis:position", [Vector2(0.0, 0.65), Vector2(0.5, 0.65)])
	_add_track_rot(anim_crouch, "Pelvis/LeftHip:rotation", [Vector2(0.0, 0.6), Vector2(0.5, 0.6)], "x")
	_add_track_rot(anim_crouch, "Pelvis/RightHip:rotation", [Vector2(0.0, 0.6), Vector2(0.5, 0.6)], "x")
	_add_track_rot(anim_crouch, "Pelvis/LeftHip/LeftKnee:rotation", [Vector2(0.0, 0.9), Vector2(0.5, 0.9)], "x")
	_add_track_rot(anim_crouch, "Pelvis/RightHip/RightKnee:rotation", [Vector2(0.0, 0.9), Vector2(0.5, 0.9)], "x")
	anim_lib.add_animation("crouch", anim_crouch)

	# 6. SHOOT / RECOIL Animation
	var anim_shoot: Animation = Animation.new()
	anim_shoot.length = 0.2
	anim_shoot.loop_mode = Animation.LOOP_NONE
	_add_track_rot(anim_shoot, "Pelvis/Spine/RightShoulder:rotation", [
		Vector2(0.0, -1.57), Vector2(0.05, -1.8), Vector2(0.2, -1.57)
	], "x")
	anim_lib.add_animation("shoot", anim_shoot)

	anim_player.add_animation_library("", anim_lib)
	anim_player.play("idle")

	return root

static func _create_pistol_mesh() -> Node3D:
	var gun: Node3D = Node3D.new()
	gun.name = "PistolMesh"

	# Slide / Barrel (Филизии сиёҳтоб)
	var slide: MeshInstance3D = MeshInstance3D.new()
	var slide_box: BoxMesh = BoxMesh.new()
	slide_box.size = Vector3(0.045, 0.055, 0.22)
	slide.mesh = slide_box
	slide.position = Vector3(0.0, 0.05, 0.04)
	slide.material_override = _mat(Color(0.12, 0.12, 0.14), 0.25, 0.85)
	gun.add_child(slide)

	# Grip / Дастаки таппонча
	var grip: MeshInstance3D = MeshInstance3D.new()
	var grip_box: BoxMesh = BoxMesh.new()
	grip_box.size = Vector3(0.04, 0.12, 0.06)
	grip.mesh = grip_box
	grip.position = Vector3(0.0, -0.03, -0.03)
	grip.rotation_degrees.x = -15.0
	grip.material_override = _mat(Color(0.20, 0.15, 0.12), 0.8, 0.1) # Қаҳваранг
	gun.add_child(grip)

	# Muzzle Flash Point (Барои эффекти тирпарронӣ)
	var flash_point: Node3D = Node3D.new()
	flash_point.name = "MuzzleFlashPoint"
	flash_point.position = Vector3(0.0, 0.05, 0.16)
	gun.add_child(flash_point)

	var muzzle_light: OmniLight3D = OmniLight3D.new()
	muzzle_light.name = "MuzzleLight"
	muzzle_light.light_color = Color(1.0, 0.85, 0.4)
	muzzle_light.light_energy = 3.5
	muzzle_light.omni_range = 8.0
	muzzle_light.visible = false
	flash_point.add_child(muzzle_light)

	return gun

static func _create_ak47_mesh() -> Node3D:
	var gun: Node3D = Node3D.new()
	gun.name = "AK47Mesh"

	var body: MeshInstance3D = MeshInstance3D.new()
	var b_box: BoxMesh = BoxMesh.new()
	b_box.size = Vector3(0.055, 0.08, 0.38)
	body.mesh = b_box
	body.position = Vector3(0.0, 0.05, 0.05)
	body.material_override = _mat(Color(0.14, 0.14, 0.16), 0.3, 0.8)
	gun.add_child(body)

	var stock: MeshInstance3D = MeshInstance3D.new()
	var s_box: BoxMesh = BoxMesh.new()
	s_box.size = Vector3(0.05, 0.10, 0.24)
	stock.mesh = s_box
	stock.position = Vector3(0.0, 0.03, -0.22)
	stock.material_override = _mat(Color(0.42, 0.22, 0.12), 0.7, 0.05)
	gun.add_child(stock)

	var guard: MeshInstance3D = MeshInstance3D.new()
	var g_box: BoxMesh = BoxMesh.new()
	g_box.size = Vector3(0.05, 0.07, 0.16)
	guard.mesh = g_box
	guard.position = Vector3(0.0, 0.05, 0.28)
	guard.material_override = _mat(Color(0.42, 0.22, 0.12), 0.7, 0.05)
	gun.add_child(guard)

	var barrel: MeshInstance3D = MeshInstance3D.new()
	var bar_box: BoxMesh = BoxMesh.new()
	bar_box.size = Vector3(0.03, 0.03, 0.35)
	barrel.mesh = bar_box
	barrel.position = Vector3(0.0, 0.06, 0.50)
	barrel.material_override = _mat(Color(0.12, 0.12, 0.14), 0.2, 0.9)
	gun.add_child(barrel)

	var mag: MeshInstance3D = MeshInstance3D.new()
	var m_box: BoxMesh = BoxMesh.new()
	m_box.size = Vector3(0.04, 0.18, 0.08)
	mag.mesh = m_box
	mag.position = Vector3(0.0, -0.07, 0.12)
	mag.rotation_degrees.x = -20.0
	mag.material_override = _mat(Color(0.18, 0.18, 0.20), 0.4, 0.7)
	gun.add_child(mag)

	var flash_point: Node3D = Node3D.new()
	flash_point.name = "MuzzleFlashPoint"
	flash_point.position = Vector3(0.0, 0.06, 0.68)
	gun.add_child(flash_point)

	var muzzle_light: OmniLight3D = OmniLight3D.new()
	muzzle_light.name = "MuzzleLight"
	muzzle_light.light_color = Color(1.0, 0.8, 0.3)
	muzzle_light.light_energy = 4.5
	muzzle_light.omni_range = 10.0
	muzzle_light.visible = false
	flash_point.add_child(muzzle_light)

	return gun

static func _create_shotgun_mesh() -> Node3D:
	var gun: Node3D = Node3D.new()
	gun.name = "ShotgunMesh"

	var barrel: MeshInstance3D = MeshInstance3D.new()
	var bar_box: BoxMesh = BoxMesh.new()
	bar_box.size = Vector3(0.055, 0.06, 0.65)
	barrel.mesh = bar_box
	barrel.position = Vector3(0.0, 0.05, 0.25)
	barrel.material_override = _mat(Color(0.12, 0.12, 0.14), 0.25, 0.85)
	gun.add_child(barrel)

	var pump: MeshInstance3D = MeshInstance3D.new()
	var p_box: BoxMesh = BoxMesh.new()
	p_box.size = Vector3(0.065, 0.07, 0.15)
	pump.mesh = p_box
	pump.position = Vector3(0.0, 0.04, 0.28)
	pump.material_override = _mat(Color(0.35, 0.20, 0.12), 0.75, 0.05)
	gun.add_child(pump)

	var stock: MeshInstance3D = MeshInstance3D.new()
	var s_box: BoxMesh = BoxMesh.new()
	s_box.size = Vector3(0.05, 0.11, 0.30)
	stock.mesh = s_box
	stock.position = Vector3(0.0, 0.01, -0.20)
	stock.material_override = _mat(Color(0.35, 0.20, 0.12), 0.75, 0.05)
	gun.add_child(stock)

	var flash_point: Node3D = Node3D.new()
	flash_point.name = "MuzzleFlashPoint"
	flash_point.position = Vector3(0.0, 0.05, 0.58)
	gun.add_child(flash_point)

	var muzzle_light: OmniLight3D = OmniLight3D.new()
	muzzle_light.name = "MuzzleLight"
	muzzle_light.light_color = Color(1.0, 0.7, 0.2)
	muzzle_light.light_energy = 5.5
	muzzle_light.omni_range = 12.0
	muzzle_light.visible = false
	flash_point.add_child(muzzle_light)

	return gun

static func _mat(color: Color, roughness: float, metallic: float) -> StandardMaterial3D:
	var m: StandardMaterial3D = StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = roughness
	m.metallic = metallic
	return m

static func _add_track_v3(anim: Animation, track_path: String, keyframes: Array) -> void:
	var idx: int = anim.add_track(Animation.TYPE_VALUE)
	anim.track_set_path(idx, track_path)
	for k in keyframes:
		var time: float = k.x
		var y_val: float = k.y
		anim.track_insert_key(idx, time, Vector3(0.0, y_val, 0.0))

static func _add_track_rot(anim: Animation, track_path: String, keyframes: Array, axis: String) -> void:
	var idx: int = anim.add_track(Animation.TYPE_VALUE)
	anim.track_set_path(idx, track_path)
	for k in keyframes:
		var time: float = k.x
		var val: float = k.y
		var rot: Vector3 = Vector3.ZERO
		if axis == "x":
			rot.x = val
		elif axis == "y":
			rot.y = val
		elif axis == "z":
			rot.z = val
		anim.track_insert_key(idx, time, rot)
