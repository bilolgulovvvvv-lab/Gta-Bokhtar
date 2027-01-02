extends RefCounted
class_name GraphicsQuality

# GTA-BOKHTAR — City/GraphicsQuality.gd
# Low / Medium / High барои телефонҳои гуногун (фармони Geniye 2027-01-02):
# соя (андоза/қабат/масофа), миқёси 3D, bloom ва инъикос ҷудо танзим мешаванд.
# Пешфарз Medium аст, то телефони заиф гарм/лаг нашавад.
# SSAO/SSR дар Mobile renderer нест — ба ҷояш ReflectionProbe-и сабук
# (UPDATE_ONCE, бе соя) барои шишаи бино ва кузови мошин инъикоси атроф медиҳад.

const SETTINGS_PATH: String = "user://settings.cfg"
const DEFAULT_PRESET: String = "medium"

const PRESETS: Dictionary = {
	"low": {
		"label": "Low — телефони заиф",
		"shadow_size": 1024,
		"shadow_mode": 0, # SHADOW_ORTHOGONAL, 1 қабат
		"shadow_distance": 70.0,
		"shadow_blur": 1.0,
		"soft_quality": 1,
		"scale_3d": 0.70,
		"msaa": 0,
		"bloom": false,
		"probes": false,
		"probe_intensity": 0.0,
		"radiance_size": 0, # RADIANCE_SIZE_32
	},
	"medium": {
		"label": "Medium — пешфарз",
		"shadow_size": 2048,
		"shadow_mode": 1, # SHADOW_PARALLEL_2_SPLITS
		"shadow_distance": 120.0,
		"shadow_blur": 1.2,
		"soft_quality": 2,
		"scale_3d": 0.85,
		"msaa": 1, # MSAA_2X
		"bloom": true,
		"probes": true,
		"probe_intensity": 0.75,
		"radiance_size": 1, # RADIANCE_SIZE_64
	},
	"high": {
		"label": "High — телефони қавӣ",
		"shadow_size": 4096,
		"shadow_mode": 2, # SHADOW_PARALLEL_4_SPLITS
		"shadow_distance": 170.0,
		"shadow_blur": 1.3,
		"soft_quality": 3,
		"scale_3d": 1.0,
		"msaa": 2, # MSAA_4X
		"bloom": true,
		"probes": true,
		"probe_intensity": 1.0,
		"radiance_size": 2, # RADIANCE_SIZE_128
	},
}

# Probe-ҳо: маркази маҳаллӣ, шарқи муосир ва Дубай (3-то, сабук).
const PROBE_SPOTS: Array = [
	["ReflectionProbeCentre", Vector3(26.0, 16.0, -20.0), Vector3(110.0, 48.0, 230.0)],
	["ReflectionProbeEast", Vector3(82.0, 18.0, 0.0), Vector3(90.0, 56.0, 200.0)],
	["ReflectionProbeDubai", Vector3(620.0, 16.0, 0.0), Vector3(140.0, 48.0, 140.0)],
]


static func preset_name() -> String:
	var config := ConfigFile.new()
	if config.load(SETTINGS_PATH) != OK:
		return DEFAULT_PRESET
	var value: String = String(config.get_value("settings", "graphics_quality", DEFAULT_PRESET)).to_lower()
	return value if PRESETS.has(value) else DEFAULT_PRESET


static func preset() -> Dictionary:
	return PRESETS[preset_name()]


static func is_ultra() -> bool:
	# ACES/PBR дар Medium ва High; Low сабук мемонад.
	return preset_name() != "low"


static func apply_viewport(viewport: Viewport) -> void:
	if viewport == null:
		return
	var p: Dictionary = preset()
	viewport.scaling_3d_scale = float(p["scale_3d"])
	viewport.msaa_3d = int(p["msaa"]) as Viewport.MSAA


static func apply_environment(environment: Environment) -> void:
	if environment == null:
		return
	var p: Dictionary = preset()
	environment.glow_enabled = bool(p["bloom"])
	# SSAO/SSR танҳо Forward+; дар Mobile худкор гузашта мешавад, лаг нест.
	environment.ssao_enabled = preset_name() == "high"
	environment.ssr_enabled = preset_name() == "high"
	if environment.sky != null:
		environment.sky.radiance_size = int(p["radiance_size"]) as Sky.RadianceSize
	environment.reflected_light_source = Environment.REFLECTION_SOURCE_SKY


static func apply_sun(sun: DirectionalLight3D) -> void:
	if sun == null:
		return
	var p: Dictionary = preset()
	RenderingServer.directional_shadow_atlas_set_size(int(p["shadow_size"]), false)
	RenderingServer.directional_soft_shadow_filter_set_quality(
		int(p["soft_quality"]) as RenderingServer.ShadowQuality)
	sun.directional_shadow_mode = int(p["shadow_mode"]) as DirectionalLight3D.ShadowMode
	sun.directional_shadow_max_distance = float(p["shadow_distance"])
	sun.directional_shadow_blend_splits = preset_name() != "low"
	sun.directional_shadow_fade_start = 0.85
	sun.shadow_blur = float(p["shadow_blur"])
	# Сояи наздик аниқтар: bias-и хурд, то соя аз пой ҷудо нашавад.
	sun.shadow_bias = 0.03
	sun.shadow_normal_bias = 0.6


static func create_probes(parent: Node) -> int:
	var p: Dictionary = preset()
	var count: int = 0
	for spot in PROBE_SPOTS:
		var probe := ReflectionProbe.new()
		probe.name = String(spot[0])
		probe.position = spot[1]
		probe.size = spot[2]
		probe.update_mode = ReflectionProbe.UPDATE_ONCE # пешакӣ, барои телефон сабук
		probe.box_projection = true
		probe.enable_shadows = false
		probe.interior = false
		probe.intensity = float(p["probe_intensity"])
		probe.max_distance = 260.0
		probe.ambient_mode = ReflectionProbe.AMBIENT_DISABLED
		probe.visible = bool(p["probes"])
		probe.add_to_group("reflection_probe")
		parent.add_child(probe)
		count += 1
	print("REFLECTION_PROBES ", count, " preset=", preset_name(),
		" visible=", bool(p["probes"]))
	return count


# Баъди ивази preset дар настройкаи таваққуф — бе аз нав сар кардани бозӣ.
static func apply_live(tree: SceneTree) -> void:
	if tree == null:
		return
	apply_viewport(tree.root)
	for node in tree.root.find_children("*", "WorldEnvironment", true, false):
		apply_environment((node as WorldEnvironment).environment)
	for node in tree.root.find_children("*", "DirectionalLight3D", true, false):
		if String(node.name) == "Sun":
			apply_sun(node as DirectionalLight3D)
	var p: Dictionary = preset()
	for node in tree.get_nodes_in_group("reflection_probe"):
		var probe := node as ReflectionProbe
		if probe != null:
			probe.visible = bool(p["probes"])
			probe.intensity = float(p["probe_intensity"])
			if probe.visible:
				probe.update_mode = ReflectionProbe.UPDATE_ONCE
	print("GRAPHICS_PRESET_APPLIED ", preset_name())
