extends Node3D
class_name TrafficLight

# GTA-BOKHTAR
# Gameplay/Traffic/TrafficLight.gd
# Светофор: сабз 6с -> зард 2с -> сурх 8с (кундаланг баръакс, зард якҷоя не)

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

func _update_state() -> void:
	var t: float = fposmod(timer, 16.0)
	var new_state: String = "green"
	if t >= 6.0 and t < 8.0:
		new_state = "yellow"
	elif t >= 8.0:
		new_state = "red"
	if new_state != state or red_mesh == null:
		state = new_state
		_apply_colors()

func _apply_colors() -> void:
	if red_mesh == null:
		return
	red_mesh.material_override = _lamp_material(Color(1.0, 0.1, 0.1), state == "red")
	yellow_mesh.material_override = _lamp_material(Color(1.0, 0.8, 0.1), state == "yellow")
	green_mesh.material_override = _lamp_material(Color(0.1, 1.0, 0.3), state == "green")

func _lamp_material(color: Color, on: bool) -> StandardMaterial3D:
	var material: StandardMaterial3D = StandardMaterial3D.new()
	material.albedo_color = color if on else color.darkened(0.75)
	if on:
		material.emission_enabled = true
		material.emission = color
		material.emission_energy_multiplier = 2.5
	return material

func _build() -> void:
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
