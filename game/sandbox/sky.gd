extends Node3D
## Sky, sun and falling leaves, the same for both maps.

const World := preload("res://sandbox/world.gd")
const Effects := preload("res://sandbox/effects.gd")

var leaves: GPUParticles3D


func _init() -> void:
	_build_light()
	_build_leaves()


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
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-58, 145, 0) # High, from the far right: short shadows fall towards the viewer.
	sun.light_color = Color("fff0dc")
	sun.light_energy = 0.9
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 95.0
	sun.shadow_opacity = 0.75
	add_child(sun)


## Leaves drifting down around the camera.
func _build_leaves() -> void:
	leaves = Effects.flakes(self, World.LEAVES, 45, 7.0, 0.6, Vector3.ZERO, 1.0)
	var process: ParticleProcessMaterial = leaves.process_material
	process.emission_box_extents = Vector3(45, 1, 30)
	process.gravity = Vector3(0.35, -0.5, 0.2)
	process.angular_velocity_min = -90.0
	process.angular_velocity_max = 90.0
	leaves.visibility_aabb = AABB(Vector3(-60, -20, -45), Vector3(120, 30, 90))
	leaves.preprocess = 6.0
	leaves.emitting = true
