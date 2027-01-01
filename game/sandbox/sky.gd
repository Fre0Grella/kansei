extends Node3D
## Sky, sun and what the wind carries: leaves, or sand in the desert. It moves with the camera.

const World := preload("res://sandbox/world.gd")
const Effects := preload("res://sandbox/effects.gd")

var sun := DirectionalLight3D.new()
var leaves := _build_drift(World.LEAVES, 0.6, Vector3(0.35, -0.5, 0.2))
var sand := _build_drift([Color("c9a06c"), Color("b98a58"), Color("d3b283")], 0.28, Vector3(1.6, -0.25, 0.4))


func _init() -> void:
	_build_light()
	change(false)


func _build_light() -> void:
	var env := Environment.new()
	var sky := ProceduralSkyMaterial.new()
	sky.sky_top_color = Color("6f8fb3")
	sky.sky_horizon_color = Color("c3ccd2")
	sky.ground_horizon_color = Color("8f8b7c")
	sky.ground_bottom_color = Color("4b4a3c")
	env.sky = Sky.new()
	env.sky.sky_material = sky
	env.background_mode = Environment.BG_SKY
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("a9b1cf") # Bluish, so shaded sides and shadows are not black.
	env.ambient_light_energy = 0.75
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_white = 4.0
	var node := WorldEnvironment.new()
	node.environment = env
	add_child(node)
	sun.rotation_degrees = Vector3(-58, 145, 0) # High, from the far right: short shadows fall towards the viewer.
	sun.light_energy = 0.9
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 95.0
	sun.shadow_opacity = 0.75
	add_child(sun)


func change(sandy: bool) -> void:
	leaves.visible = not sandy
	sand.visible = sandy
	sun.light_color = Color("ffead0") if sandy else Color("fff0dc")


## Scraps that drift around the camera.
func _build_drift(colors: Array, size: float, wind: Vector3) -> GPUParticles3D:
	var drift := Effects.flakes(self, colors, 45, 7.0, size, Vector3.ZERO, 1.0)
	var process: ParticleProcessMaterial = drift.process_material
	process.emission_box_extents = Vector3(45, 1, 30)
	process.gravity = wind
	process.angular_velocity_min = -90.0
	process.angular_velocity_max = 90.0
	drift.visibility_aabb = AABB(Vector3(-60, -20, -45), Vector3(120, 30, 90))
	drift.preprocess = 6.0
	drift.emitting = true
	return drift
