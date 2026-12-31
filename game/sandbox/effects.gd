extends RefCounted
## Makers of the low-poly particles: smoke, flames, scraps and bursts.

const World := preload("res://sandbox/world.gd")


## Solid puffs with flat faces. Each takes one of the colours, swells and shrinks away.
static func particles(parent: Node3D, colors: Array, amount: int, life: float, size: float, at: Vector3, speed := 2.0, spread := 60.0) -> GPUParticles3D:
	var process := ParticleProcessMaterial.new()
	process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	process.emission_box_extents = Vector3(0.8, 0.1, 0.1)
	process.direction = Vector3.UP
	process.spread = spread
	process.initial_velocity_min = speed * 0.25
	process.initial_velocity_max = speed
	process.gravity = Vector3(0, 0.25, 0)
	process.particle_flag_rotate_y = true
	process.angle_max = 360.0
	var grow := CurveTexture.new()
	grow.curve = Curve.new()
	for point: Vector2 in [Vector2(0, 0.4), Vector2(0.35, 1), Vector2(1, 0)]:
		grow.curve.add_point(point)
	process.scale_curve = grow
	var palette := GradientTexture1D.new()
	palette.gradient = Gradient.new()
	palette.gradient.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
	palette.gradient.offsets = PackedFloat32Array(range(colors.size()).map(func(k: int) -> float: return float(k) / colors.size()))
	palette.gradient.colors = PackedColorArray(colors)
	process.color_initial_ramp = palette
	var material := World._matte(Color.WHITE)
	material.vertex_color_is_srgb = false
	var puff := gem(Vector3.ONE * size, 6, 3)
	puff.surface_set_material(0, material)
	var particles := GPUParticles3D.new()
	particles.amount = amount
	particles.lifetime = life
	particles.process_material = process
	particles.draw_pass_1 = puff
	particles.position = at
	particles.emitting = false
	particles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(particles)
	return particles


## Ball with few flat faces.
static func gem(size: Vector3, sides: int, rings: int) -> ArrayMesh:
	var ball := SphereMesh.new()
	ball.radial_segments = sides
	ball.rings = rings
	ball.radius = 0.5
	ball.height = 1.0
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	for v in ball.get_faces():
		st.add_vertex(v * size)
	st.generate_normals()
	return st.commit()


## Makes puffs start solid and fade to nothing.
static func fading(particles: GPUParticles3D) -> GPUParticles3D:
	var fade := GradientTexture1D.new()
	fade.gradient = Gradient.new()
	fade.gradient.offsets = PackedFloat32Array([0.0, 0.15, 0.6, 1.0])
	fade.gradient.colors = PackedColorArray([Color.WHITE, Color.WHITE, Color(1, 1, 1, 0.3), Color(1, 1, 1, 0)])
	particles.process_material.color_ramp = fade
	var material: StandardMaterial3D = particles.draw_pass_1.surface_get_material(0)
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_ALWAYS # Puffs hide those behind them, so that a group does not add up to white.
	material.render_priority = 1 # After the tyre marks, or it would cut holes in them.
	return particles


## Long shards out of the exhausts, yellow then red, that move with the car.
static func flames(parent: Node3D, at: Vector3) -> GPUParticles3D:
	var particles := particles(parent, [Color.WHITE], 16, 0.2, 1.0, at, 12.0, 7.0)
	particles.local_coords = true
	var process: ParticleProcessMaterial = particles.process_material
	process.direction = Vector3.FORWARD # The car looks along +z.
	process.initial_velocity_min = 7.0
	process.emission_box_extents = Vector3(0.45, 0.05, 0.05)
	process.particle_flag_rotate_y = false
	process.color_ramp = GradientTexture1D.new()
	process.color_ramp.gradient = Gradient.new()
	process.color_ramp.gradient.offsets = PackedFloat32Array([0.0, 0.35, 1.0])
	process.color_ramp.gradient.colors = PackedColorArray([Color("fff0a0"), Color("ff9d2a"), Color("d8401f")])
	var material: StandardMaterial3D = particles.draw_pass_1.surface_get_material(0)
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	particles.draw_pass_1 = gem(Vector3(0.55, 0.55, 1.7), 4, 1)
	particles.draw_pass_1.surface_set_material(0, material)
	return particles


## Flat scraps that spin and fall.
static func flakes(parent: Node3D, colors: Array, amount: int, life: float, size: float, at: Vector3, speed: float) -> GPUParticles3D:
	var particles := particles(parent, colors, amount, life, size, at, speed)
	var process: ParticleProcessMaterial = particles.process_material
	process.gravity = Vector3(0, -9, 0)
	process.scale_curve = null
	process.particle_flag_rotate_y = false
	process.angle_max = 360.0
	process.angular_velocity_min = -500.0
	process.angular_velocity_max = 500.0
	var scrap := PrismMesh.new()
	scrap.size = Vector3(size, size, 0.01)
	scrap.material = particles.draw_pass_1.surface_get_material(0)
	scrap.material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	scrap.material.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	particles.draw_pass_1 = scrap
	return particles


static func burst(particles: GPUParticles3D) -> GPUParticles3D:
	particles.one_shot = true
	particles.explosiveness = 1.0
	particles.emitting = false
	return particles
