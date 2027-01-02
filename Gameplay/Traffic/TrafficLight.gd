extends Node3D
class_name TrafficLight

# GTA-BOKHTAR
# Gameplay/Traffic/TrafficLight.gd
# Светофори реалии GLB-и Geniye: сабз 15с -> зард 5с -> сурх 10с (давр 30с)

@export var phase_offset: float = 0.0

var timer: float = 0.0
var state: String = "green"
var red_mesh: MeshInstance3D
var yellow_mesh: MeshInstance3D
var green_mesh: MeshInstance3D

func _ready() -> void:
	add_to_group("traffic_lights")
	timer = phase_offset
	_build()
	_update_state()

func is_red() -> bool:
	return state == "red"

func _process(delta: float) -> void:
	timer += delta
	_update_state()

const GREEN_SECONDS: float = 15.0
const YELLOW_SECONDS: float = 5.0
const RED_SECONDS: float = 10.0

func _update_state() -> void:
	var t: float = fposmod(timer, GREEN_SECONDS + YELLOW_SECONDS + RED_SECONDS)
	var new_state: String = "green"
	if t >= GREEN_SECONDS and t < GREEN_SECONDS + YELLOW_SECONDS:
		new_state = "yellow"
	elif t >= GREEN_SECONDS + YELLOW_SECONDS:
		new_state = "red"
	if new_state != state or red_mesh == null:
		state = new_state
		_apply_colors()

func _apply_colors() -> void:
	if red_mesh == null:
		return
	_set_lens(red_mesh, Color(1.0, 0.08, 0.05), state == "red")
	_set_lens(yellow_mesh, Color(1.0, 0.72, 0.08), state == "yellow")
	_set_lens(green_mesh, Color(0.08, 0.95, 0.30), state == "green")

func _set_lens(mesh: MeshInstance3D, color: Color, on: bool) -> void:
	if mesh == null:
		return
	var mat := mesh.material_override as StandardMaterial3D
	if mat == null:
		mat = _lamp_material(color, on)
		mesh.material_override = mat
		return
	mat.albedo_color = color if on else color.darkened(0.72)
	mat.emission_enabled = on
	if on:
		mat.emission = color
		mat.emission_energy_multiplier = 3.0

func _lamp_material(color: Color, on: bool) -> StandardMaterial3D:
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = color if on else color.darkened(0.75)
	if on:
		material.emission_enabled = true
		material.emission = color
		material.emission_energy_multiplier = 2.5
	return material

func _build() -> void:
	# GLB-и реалии Geniye айнан: корпус + линзаҳои ҷудои сурх/зард/сабз
	if ResourceLoader.exists("res://City/Objects/traffic_light.glb"):
		var packed: PackedScene = load("res://City/Objects/traffic_light.glb")
		if packed != null:
			var inst: Node = packed.instantiate()
			inst.name = "TrafficLightGLB"
			(inst as Node3D).scale = Vector3(1.15, 1.15, 1.15) # баландӣ ~4.0 м, поён ба замин
			add_child(inst)
			for node in inst.find_children("*", "MeshInstance3D", true, false):
				var mi := node as MeshInstance3D
				mi.visibility_range_end = 300.0
				var n: String = String(mi.name).to_lower()
				if n.contains("lens_red"):
					red_mesh = mi
				elif n.contains("lens_yellow"):
					yellow_mesh = mi
				elif n.contains("lens_green"):
					green_mesh = mi
				# Материали линза ҷудо шавад, то ҳар светофор ранги худро дошта бошад
				if n.contains("lens_") and mi.mesh != null and mi.mesh.get_surface_count() > 0:
					var src: Material = mi.mesh.surface_get_material(0)
					if src != null:
						mi.material_override = src.duplicate()
			if red_mesh != null and yellow_mesh != null and green_mesh != null:
				return
			inst.queue_free()
			red_mesh = null
			yellow_mesh = null
			green_mesh = null
	# Fallback танҳо агар GLB дар телефон набошад (binary git push лозим)
	var pole: MeshInstance3D = MeshInstance3D.new()
	pole.name = "Pole"
	var pole_mesh: CylinderMesh = CylinderMesh.new()
	pole_mesh.top_radius = 0.09
	pole_mesh.bottom_radius = 0.09
	pole_mesh.height = 4.2
	pole.mesh = pole_mesh
	pole.position.y = 2.1
	pole.material_override = _lamp_material(Color(0.25, 0.25, 0.28), false)
	pole.visibility_range_end = 300.0
	add_child(pole)

	var head: MeshInstance3D = MeshInstance3D.new()
	head.name = "Head"
	var head_mesh: BoxMesh = BoxMesh.new()
	head_mesh.size = Vector3(0.40, 1.08, 0.28)
	head.mesh = head_mesh
	head.position.y = 4.35
	head.material_override = _lamp_material(Color(0.16, 0.20, 0.19), false) # корпуси хокистарӣ-сабз, на сиёҳи калон
	head.visibility_range_end = 300.0
	add_child(head)

	red_mesh = _make_lamp("Red", 4.68)
	yellow_mesh = _make_lamp("Yellow", 4.35)
	green_mesh = _make_lamp("Green", 4.02)

func _make_lamp(lamp_name: String, y: float) -> MeshInstance3D:
	var lamp: MeshInstance3D = MeshInstance3D.new()
	lamp.name = lamp_name
	var sphere: SphereMesh = SphereMesh.new()
	sphere.radius = 0.135
	sphere.height = 0.27
	lamp.mesh = sphere
	lamp.position = Vector3(0.0, y, 0.15)
	lamp.visibility_range_end = 300.0
	add_child(lamp)
	# Козирёки ҳақиқии светофор болои чароғ
	var visor: MeshInstance3D = MeshInstance3D.new()
	var visor_mesh: BoxMesh = BoxMesh.new()
	visor_mesh.size = Vector3(0.34, 0.05, 0.30)
	visor.mesh = visor_mesh
	visor.position = Vector3(0.0, y + 0.16, 0.24)
	visor.rotation.x = -0.35
	visor.visibility_range_end = 300.0
	visor.material_override = _lamp_material(Color(0.16, 0.20, 0.19), false)
	add_child(visor)
	return lamp
