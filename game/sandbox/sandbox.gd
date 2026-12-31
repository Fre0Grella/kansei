extends Node3D
## Throwaway sandbox to try driving feel, camera, controls and art style on the phone.
## The player car drives itself until the screen is touched.

const CARS := 8
const LOOK_AHEAD := Vector3(0.26, 0, 0.16) # Seconds of travel, across and up the screen.
const CAMERA_OFFSET := Vector3(0, 38, 28)
const PAINTS: Array[Color] = [
	Color("8e1c17"), Color("b58a35"), Color("1f3f6b"), Color("c9c7c0"),
	Color("2b5344"), Color("4b4358"), Color("9c5330"), Color("2b2d31"),
]
const LEAVES: Array[Color] = [Color("5d6a35"), Color("6f7440"), Color("80693c"), Color("754e33")]
const PAD := 58.0

var track := Track.new()
var tuning := Tuning.new()
var cars: Array[CarState] = []
var previous: Array[Vector4] = [] # x, height, z, heading one step ago
var nodes: Array[Dictionary] = []
var birds: Array[Node3D] = []
var leaves: GPUParticles3D
var taken: Array[Vector3] = [] # x, z, radius of placed props
var camera := Camera3D.new()
var focus := Vector3.ZERO
var hud := Control.new()

var touches := {}
var touched := false
var want_boost := false

var lap := 1
var lap_start := 0.0
var best := 0.0
var own_lap := true # False once the bot has driven part of this lap.


func _ready() -> void:
	_build_world()
	for i in CARS:
		_build_car(i)
	camera.fov = 40.0
	add_child(camera)
	focus = Vector3(cars[0].x, 0, cars[0].z)
	var layer := CanvasLayer.new()
	add_child(layer)
	hud.set_anchors_preset(Control.PRESET_FULL_RECT)
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.draw.connect(_draw_hud)
	layer.add_child(hud)


# ---------- World ----------

func _matte(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.roughness = 1.0
	m.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


## Car paint, glass and rims: they mirror the sky.
func _glossy(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.metallic = 0.35
	m.roughness = 0.32
	return m


func _noise(frequency: float) -> FastNoiseLite:
	var noise := FastNoiseLite.new()
	noise.frequency = frequency
	return noise


func _add_mesh(mesh: Mesh, material: Material, shadow := false) -> void:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = material
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)


func _side(i: int, offset: float, y: float) -> Vector3:
	var a := (i - 1 + track.count) % track.count
	var b := (i + 1) % track.count
	var along := Vector2(track.xs[b] - track.xs[a], track.zs[b] - track.zs[a]).normalized()
	return Vector3(track.xs[i] - along.y * offset, y, track.zs[i] + along.x * offset)


## Like _side, but on the inside of a tight corner the edge stops where it would fold over itself.
func _edge(i: int, offset: float) -> float:
	while true:
		var p := _side(i, offset, 0.0)
		track.nearest(p.x, p.z, i)
		if track.near_distance > absf(offset) - 0.15:
			break
		offset *= 0.95
	return offset


func _is_corner(i: int) -> bool:
	var before := track.direction((i - 3 + track.count) % track.count)
	return absf(wrapf(track.direction((i + 3) % track.count) - before, -PI, PI)) > 0.3


## A band that follows the track between two edges, each given as (offset, height).
## Stripes alternate along it. UV is metres across and along the track.
func _band(left: Vector2, right: Vector2, stripes: Array[Color] = [Color.WHITE], corners_only := false) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var metres := 0.0
	for i in track.count:
		var j := (i + 1) % track.count
		var start := metres
		metres += Vector2(track.xs[j] - track.xs[i], track.zs[j] - track.zs[i]).length()
		if corners_only and not _is_corner(i):
			continue
		if left.x == right.x and _edge(i, left.x) != left.x: # A fence leaves the fold open.
			continue
		var corners: Array = []
		for at: Array in [[i, left, start], [i, right, start], [j, right, metres], [j, left, metres]]:
			var offset := _edge(at[0], at[1].x)
			corners.append([_side(at[0], offset, at[1].y), Vector2(offset, at[2])])
		st.set_color(stripes[i % stripes.size()])
		for k: int in [0, 2, 1, 0, 3, 2]:
			st.set_uv(corners[k][1])
			st.add_vertex(corners[k][0])
	st.generate_normals()
	return st.commit()


func _build_world() -> void:
	var env := Environment.new()
	var sky := ProceduralSkyMaterial.new()
	sky.sky_top_color = Color("6f8fb3")
	sky.sky_horizon_color = Color("c3ccd2")
	sky.ground_horizon_color = Color("8f8b7c")
	sky.ground_bottom_color = Color("4b4a3c")
	env.sky = Sky.new()
	env.sky.sky_material = sky
	env.background_mode = Environment.BG_SKY
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_sky_contribution = 1.0
	env.ambient_light_energy = 0.55
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_white = 4.0
	var world := WorldEnvironment.new()
	world.environment = env
	add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-42, 48, 0)
	sun.light_color = Color("fff0dc")
	sun.light_energy = 0.9
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 95.0
	add_child(sun)

	_add_mesh(_meadow(), _matte(Color.WHITE))
	var half := Track.WIDTH / 2.0
	_add_mesh(_band(Vector2(-half - 1.4, 0.02), Vector2(half + 1.4, 0.02)), _matte(Color("7f7460")))
	var road := ShaderMaterial.new()
	road.shader = preload("res://sandbox/road.gdshader")
	road.set_shader_parameter("half_width", half)
	var grain := NoiseTexture2D.new()
	grain.noise = _noise(0.02)
	grain.seamless = true
	grain.generate_mipmaps = true
	road.set_shader_parameter("noise", grain)
	_add_mesh(_band(Vector2(-half, 0.05), Vector2(half, 0.05)), road)
	for s: float in [-1.0, 1.0]:
		var kerb := [Vector2(s * (half - 0.2), 0.08), Vector2(s * (half + 1.3), 0.08)]
		if s < 0.0:
			kerb.reverse()
		_add_mesh(_band(kerb[0], kerb[1], [Color("7a3229"), Color("948f84")], true), _matte(Color.WHITE))
		var edge := s * (Track.LIMIT + 1.0)
		for y: float in [0.35, 0.85]:
			_add_mesh(_band(Vector2(edge, y), Vector2(edge, y + 0.28)), _matte(Color("6a5c4c")), true)
	for ramp in Track.RAMPS:
		_build_ramp(ramp)

	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	for color: Color in [Color("7c3a2e"), Color("3c566b"), Color("8d7440")]:
		_scatter("container", 5, rng, 1.0, 1.0, 7.0, color)
	_scatter("cabin", 12, rng, 1.0, 1.25, 8.0)
	for color in LEAVES:
		_scatter("tree", 55, rng, 0.8, 1.5, 3.5, color)
	_scatter("pine", 140, rng, 0.8, 1.5, 3.5, Color("37482f"))
	_scatter("rock", 100, rng, 0.5, 1.9, 2.5)
	_scatter("tuft", 420, rng, 0.8, 1.6, 0.0, Color("5b6634"))
	for i in 7:
		_build_bird(rng)
	_build_falling_leaves()


## Grass in flat facets. Colour changes slowly from green to dry; the facets differ only
## by how a gently rolling ground would catch the sun. The mesh itself stays level.
func _meadow() -> ArrayMesh:
	const CELL := 10.0
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var dryness := _noise(0.012)
	var relief := _noise(0.02)
	var points := {}
	for i in 64:
		for j in 53:
			points[Vector2i(i, j)] = Vector3(-140 + i * CELL + rng.randf_range(-3, 3), 0, -130 + j * CELL + rng.randf_range(-3, 3))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 63:
		for j in 52:
			var a: Vector3 = points[Vector2i(i, j)]
			var b: Vector3 = points[Vector2i(i + 1, j)]
			var c: Vector3 = points[Vector2i(i + 1, j + 1)]
			var d: Vector3 = points[Vector2i(i, j + 1)]
			for face: Array in [[a, b, c], [a, c, d]]:
				var raised := face.map(func(v: Vector3) -> Vector3: return v + Vector3.UP * 3.0 * relief.get_noise_2d(v.x, v.z))
				st.set_normal((raised[2] - raised[0]).cross(raised[1] - raised[0]).normalized())
				for v: Vector3 in face:
					st.set_color(Color("525e33").lerp(Color("7a724d"), clampf(0.4 + dryness.get_noise_2d(v.x, v.z), 0, 1)))
					st.add_vertex(v)
	return st.commit()


## Same shape as Track.ground(): rises along the track, ends in a drop, sloped sides.
func _build_ramp(ramp: Dictionary) -> void:
	var a := track.direction(ramp.index)
	var forward := Vector3(cos(a), 0, sin(a))
	var side := Vector3(-sin(a), 0, cos(a))
	var start: Vector3 = Vector3(track.xs[ramp.index], 0.06, track.zs[ramp.index]) + side * ramp.offset
	var end: Vector3 = start + forward * ramp.length
	var outer: Vector3 = side * ramp.width / 2.0
	var inner: Vector3 = side * (ramp.width / 2.0 - Track.RAMP_SIDE)
	var up: Vector3 = Vector3.UP * ramp.height
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for v: Vector3 in [
		start - inner, end - inner + up, end + inner + up, start - inner, end + inner + up, start + inner,
		start - outer, end - outer, end - inner + up, start - outer, end - inner + up, start - inner,
		start + outer, end + inner + up, end + outer, start + outer, start + inner, end + inner + up,
		end - outer, end + inner + up, end - inner + up, end - outer, end + outer, end + inner + up,
	]:
		st.add_vertex(v)
	st.generate_normals()
	_add_mesh(st.commit(), _matte(Color("6b604f")), true)


## Scatters copies of a prop, denser near the track. `room` is the free radius around
## each; 0 marks a soft prop that may stand on the verge. `leaf` repaints its "leaf" parts.
func _scatter(prop: String, amount: int, rng: RandomNumberGenerator, small: float, large: float, room: float, leaf := Color.TRANSPARENT) -> void:
	var spots: Array[Transform3D] = []
	while spots.size() < amount:
		var i := rng.randi_range(0, track.count - 1)
		var closest := Track.LIMIT + 1.5 + room if room > 0.0 else Track.WIDTH / 2.0 + 2.0
		var out := closest + 40.0 * rng.randf() * rng.randf()
		var at := _side(i, out if rng.randf() < 0.5 else -out, 0.0)
		var clear := true
		for k in range(0, track.count, 2):
			if Vector2(track.xs[k] - at.x, track.zs[k] - at.z).length() < closest - 0.5:
				clear = false
				break
		for other in taken:
			if clear and room > 0.0 and Vector2(other.x - at.x, other.y - at.z).length() < room * 0.7 + other.z * 0.7:
				clear = false
		if clear:
			if room > 0.0:
				taken.append(Vector3(at.x, at.z, room))
			var turned := Basis(Vector3.UP, rng.randf() * TAU)
			spots.append(Transform3D(turned.scaled(Vector3.ONE * rng.randf_range(small, large)), at))
	var model: Node3D = load("res://assets/props/%s.glb" % prop).instantiate()
	for part: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		var copies := MultiMesh.new()
		copies.transform_format = MultiMesh.TRANSFORM_3D
		copies.mesh = part.mesh
		copies.instance_count = amount
		for i in amount:
			copies.set_instance_transform(i, spots[i] * _within(model, part))
		var source: BaseMaterial3D = part.mesh.surface_get_material(0)
		var node := MultiMeshInstance3D.new()
		node.multimesh = copies
		node.material_override = _matte(leaf if leaf.a > 0.0 and source.resource_name.begins_with("leaf") else source.albedo_color)
		add_child(node)
	model.free()


func _within(root: Node3D, node: Node3D) -> Transform3D:
	var t := node.transform
	while node.get_parent() != root and node != root:
		node = node.get_parent()
		t = node.transform * t
	return t


func _build_bird(rng: RandomNumberGenerator) -> void:
	var bird := Node3D.new()
	bird.set_meta("circle", Vector4(rng.randf_range(0, 300), rng.randf_range(20, 210), rng.randf_range(25, 60), rng.randf() * TAU))
	for s: float in [-1.0, 1.0]:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for v: Vector3 in [Vector3(0, 0, 0.9), Vector3(s * 1.7, 0.1, -0.5), Vector3(0, 0, -0.6)]:
			st.add_vertex(v)
		for v: Vector3 in [Vector3(0, 0, 1.3), Vector3(0, 0.35, -0.2), Vector3(0, 0, -1.2)]:
			st.add_vertex(v)
		st.generate_normals()
		var wing := MeshInstance3D.new()
		wing.mesh = st.commit()
		wing.material_override = _matte(Color("d8d6cf"))
		bird.add_child(wing)
	add_child(bird)
	birds.append(bird)


# ---------- Cars ----------

func _build_car(i: int) -> void:
	var car := CarState.new(track, tuning)
	var normal := Vector2(-sin(car.heading), cos(car.heading))
	var back := Vector2(cos(car.heading), sin(car.heading)) * -7.0 * (i / 2)
	var side := normal * (3.0 if i % 2 else -3.0)
	car.x += back.x + side.x
	car.z += back.y + side.y
	track.nearest(car.x, car.z, car.index)
	car.index = track.near_index
	car.sector = track.sector(car.index)
	cars.append(car)
	previous.append(Vector4(car.x, 0, car.z, car.heading))

	var root := Node3D.new()
	add_child(root)
	var body: Node3D = load("res://assets/cars/coupe.glb").instantiate()
	body.position.z = -2.2
	root.add_child(body)
	_repaint(body, PAINTS[i])
	var wheels: Array[Node3D] = []
	for z: float in [-1.38, 1.28]:
		for x: float in [-0.83, 0.83]:
			var hub := Node3D.new()
			hub.position = Vector3(x, 0.34, z)
			root.add_child(hub)
			var wheel: Node3D = load("res://assets/cars/wheel.glb").instantiate()
			wheel.rotation.y = PI if x < 0 else 0.0
			_repaint(wheel, PAINTS[i])
			hub.add_child(wheel)
			wheels.append(hub)

	var trails: Array[Node3D] = []
	for x: float in [-0.83, 0.83]:
		var trail := Trail3D.new()
		trail.position = Vector3(x, 0.03, -1.38)
		trail.lifetime = 2.5
		trail.width = 0.26
		trail.color = Color(0.08, 0.08, 0.1, 0.6)
		trail.emitting = false
		root.add_child(trail)
		trails.append(trail)
	nodes.append({
		"root": root, "wheels": wheels, "trails": trails,
		"smoke": _particles(root, [Color(0.72, 0.72, 0.72, 0.32)], 60, 1.0, 1.9, Vector3(0, 0.3, -1.6)),
		"jet": _particles(root, [Color(0.55, 0.72, 0.85, 0.7)], 36, 0.35, 0.8, Vector3(0, 0.4, -2.4)),
		"flame": _particles(root, [Color("fff3b0"), Color("ff9a2e")], 24, 0.16, 0.6, Vector3(0, 0.4, -2.3)),
		"dirt": _flakes(root, [Color("4c5a2b"), Color("6b5a45"), Color("4d4033")], 50, 0.7, 0.55, Vector3(0, 0.2, -1.5), 5.0),
		"sparks": _burst(_flakes(root, [Color("fff3b0"), Color("ffb02e")], 22, 0.45, 0.28, Vector3(0, 0.6, 1.4), 11.0)),
		"landing": _burst(_particles(root, [Color(0.58, 0.54, 0.47, 0.45)], 26, 0.7, 1.7, Vector3(0, 0.2, 0), 7.0, 85.0)),
		"confetti": _burst(_flakes(root, PAINTS.slice(0, 7), 90, 1.8, 0.45, Vector3(0, 1.0, 2.0), 13.0)),
	})


## Parts named "paint" take the car's colour.
func _repaint(model: Node3D, paint: Color) -> void:
	for part: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		var source: BaseMaterial3D = part.mesh.surface_get_material(0)
		if not source.emission_enabled:
			part.material_override = _glossy(paint if source.resource_name.begins_with("paint") else source.albedo_color)


## Soft round puffs. Each takes one of the colours and fades out.
func _particles(parent: Node3D, colors: Array, amount: int, life: float, size: float, at: Vector3, speed := 2.0, spread := 60.0) -> GPUParticles3D:
	var process := ParticleProcessMaterial.new()
	process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	process.emission_box_extents = Vector3(0.8, 0.1, 0.1)
	process.direction = Vector3.UP
	process.spread = spread
	process.initial_velocity_min = speed * 0.25
	process.initial_velocity_max = speed
	process.gravity = Vector3(0, 0.25, 0)
	var grow := CurveTexture.new()
	grow.curve = Curve.new()
	grow.curve.add_point(Vector2(0, 0.35))
	grow.curve.add_point(Vector2(1, 1))
	process.scale_curve = grow
	var fade := GradientTexture1D.new()
	fade.gradient = Gradient.new()
	fade.gradient.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0)])
	process.color_ramp = fade
	var palette := GradientTexture1D.new()
	palette.gradient = Gradient.new()
	palette.gradient.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
	palette.gradient.offsets = PackedFloat32Array(range(colors.size()).map(func(k: int) -> float: return float(k) / colors.size()))
	palette.gradient.colors = PackedColorArray(colors)
	process.color_initial_ramp = palette
	var puff := SphereMesh.new()
	puff.radial_segments = 6
	puff.rings = 3
	puff.radius = size / 2.0
	puff.height = size
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.vertex_color_use_as_albedo = true
	puff.material = material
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


## Flat scraps that spin and fall.
func _flakes(parent: Node3D, colors: Array, amount: int, life: float, size: float, at: Vector3, speed: float) -> GPUParticles3D:
	var particles := _particles(parent, colors, amount, life, size, at, speed)
	var process: ParticleProcessMaterial = particles.process_material
	process.gravity = Vector3(0, -9, 0)
	process.scale_curve = null
	process.angle_max = 360.0
	process.angular_velocity_min = -500.0
	process.angular_velocity_max = 500.0
	var scrap := PrismMesh.new()
	scrap.size = Vector3(size, size, 0.01)
	scrap.material = particles.draw_pass_1.material
	scrap.material.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	particles.draw_pass_1 = scrap
	return particles


func _burst(particles: GPUParticles3D) -> GPUParticles3D:
	particles.one_shot = true
	particles.explosiveness = 1.0
	particles.emitting = false
	return particles


## Leaves drifting down around the camera.
func _build_falling_leaves() -> void:
	leaves = _flakes(self, LEAVES, 45, 7.0, 0.6, Vector3.ZERO, 1.0)
	var process: ParticleProcessMaterial = leaves.process_material
	process.emission_box_extents = Vector3(45, 1, 30)
	process.gravity = Vector3(0.35, -0.5, 0.2)
	process.angular_velocity_min = -90.0
	process.angular_velocity_max = 90.0
	leaves.visibility_aabb = AABB(Vector3(-60, -20, -45), Vector3(120, 30, 90))
	leaves.preprocess = 6.0
	leaves.emitting = true


# ---------- Simulation ----------

func _bot(i: int) -> Vector2: # steer, boost
	var car := cars[i]
	var goal := (car.index + 7) % track.count
	var lane := (i % 4 - 1.5) * 2.5
	var h := track.direction(goal)
	var aim := atan2(track.zs[goal] + cos(h) * lane - car.z, track.xs[goal] - sin(h) * lane - car.x)
	var travel := atan2(car.vz, car.vx) if car.speed() > 0.1 else car.heading
	var error := wrapf(aim - travel - car.slip * 0.5, -PI, PI)
	return Vector2(signf(error) if absf(error) > 0.08 else 0.0, 1.0 if absf(error) < 0.2 else 0.0)


func _physics_process(_delta: float) -> void:
	for i in CARS:
		var car := cars[i]
		previous[i] = Vector4(car.x, car.height, car.z, car.heading)
		var steer: float
		var boost: bool
		if i == 0 and touched:
			steer = float(_pressed("R")) - float(_pressed("L"))
			boost = want_boost
			want_boost = false
		else:
			var bot := _bot(i)
			steer = bot.x
			boost = bot.y > 0.0
		Driving.step(car, steer, boost, track, tuning)
		for event in car.events:
			var effect: String = { CarState.Event.HIT: "sparks", CarState.Event.LAND: "landing", CarState.Event.LAP: "confetti" }.get(event, "")
			if effect == "confetti" and i > 0:
				continue
			if effect and not nodes[i][effect].emitting: # A long scrape reports a hit at every step.
				nodes[i][effect].restart()
	own_lap = own_lap and touched
	if CarState.Event.LAP in cars[0].events:
		var seconds := cars[0].time - lap_start
		if own_lap and (best == 0.0 or seconds < best):
			best = seconds
		lap += 1
		lap_start = cars[0].time
		own_lap = true


# ---------- Touch: steering at the bottom, nitro above it, on both sides ----------

func _zone(at: Vector2) -> String:
	var size := hud.size
	var side := "L" if at.x < size.x * 0.4 else "R" if at.x > size.x * 0.6 else ""
	if side == "" or at.y < size.y * 0.2:
		return ""
	return side if at.y > size.y * 0.68 else "N" + side


func _pressed(zone: String) -> bool:
	return zone in touches.values()


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch and not event.pressed:
		touches.erase(event.index)
	elif event is InputEventScreenTouch or event is InputEventScreenDrag:
		touched = true
		var zone := _zone(event.position)
		if zone.begins_with("N") and not str(touches.get(event.index, "")).begins_with("N"):
			want_boost = true
		touches[event.index] = zone


# ---------- Drawing ----------

func _process(delta: float) -> void:
	var f := Engine.get_physics_interpolation_fraction()
	for i in CARS:
		var car := cars[i]
		var p := previous[i].lerp(Vector4(car.x, car.height, car.z, car.heading), f)
		var node := nodes[i]
		var root: Node3D = node.root
		root.position = Vector3(p.x, p.y + 0.05, p.z)
		var pitch := lerpf(root.rotation.x, -atan2(car.climb, maxf(car.speed(), 10.0)), 1.0 - exp(-14.0 * delta))
		root.rotation = Vector3(pitch, PI / 2.0 - p.w, clampf(-car.slip * 0.14, -0.1, 0.1))
		for w in 4:
			var hub: Node3D = node.wheels[w]
			hub.rotation = Vector3(hub.rotation.x + car.speed() * delta / 0.34, clampf(car.slip * 0.6, -0.5, 0.5) if w > 1 else 0.0, 0)
		var drifting := not car.in_air and absf(car.slip) > 0.15 and car.speed() > 12.0
		node.smoke.emitting = drifting
		node.jet.emitting = car.boost_left > 0.0
		node.flame.emitting = car.boost_left > 0.0
		node.dirt.emitting = car.off_road and not car.in_air and car.speed() > 10.0
		for trail: Trail3D in node.trails:
			trail.emitting = drifting
	for bird in birds:
		var c: Vector4 = bird.get_meta("circle")
		var a := c.w + Time.get_ticks_msec() * 0.00025
		bird.position = Vector3(c.x + cos(a) * c.z, 13, c.y + sin(a) * c.z)
		bird.rotation.y = -a
		var flap := sin(Time.get_ticks_msec() * 0.009 + c.w) * 0.5
		bird.get_child(0).rotation.z = -flap
		bird.get_child(1).rotation.z = flap
	var me := cars[0]
	var target: Vector3 = nodes[0].root.position * Vector3(1, 0, 1) + Vector3(me.vx, 0, me.vz) * LOOK_AHEAD
	focus = focus.lerp(target, 1.0 - exp(-5.0 * delta))
	camera.position = focus + CAMERA_OFFSET
	camera.look_at(focus)
	leaves.position = focus + Vector3(0, 16, 0)
	hud.queue_redraw()


## Thin rings, barely visible until touched, plus lap, time and boost.
func _draw_hud() -> void:
	var size := hud.size
	var car := cars[0]
	for side: String in ["L", "R"]:
		var d := -1.0 if side == "L" else 1.0
		var steer := Vector2(size.x / 2 + d * (size.x / 2 - 110), size.y - 105)
		var alpha := 0.6 if _pressed(side) else 0.2
		hud.draw_arc(steer, PAD, 0, TAU, 48, Color(1, 1, 1, alpha), 2.5, true)
		var tip := steer + Vector2(d * 12, 0)
		hud.draw_polyline([tip - Vector2(d * 18, 20), tip, tip - Vector2(d * 18, -20)], Color(1, 1, 1, alpha), 4.0, true)

		var nitro := steer - Vector2(0, 165)
		var ready := car.nitro >= 1.0 and car.boost_left == 0.0
		hud.draw_arc(nitro, PAD - 6, 0, TAU, 48, Color(1, 1, 1, 0.6 if _pressed("N" + side) else 0.2), 2.5, true)
		hud.draw_string(ThemeDB.fallback_font, nitro + Vector2(-30, 12), "N", HORIZONTAL_ALIGNMENT_CENTER, 60, 34, Color(1, 1, 1, 0.7 if ready else 0.2))

	# Boost bar: three slanted segments, bottom centre.
	for n in 3:
		var corner := Vector2(size.x / 2 - 186 + n * 126, size.y - 28)
		var fill := clampf(car.nitro - n, 0.0, 1.0)
		hud.draw_colored_polygon(_slanted(corner, 120), Color(0, 0, 0, 0.28))
		if fill > 0.0:
			hud.draw_colored_polygon(_slanted(corner, 120 * fill), Color("9fd3dc", 0.95 if fill == 1.0 else 0.5))

	_text("LAP %d" % lap, 52, 30)
	_text(_clock(car.time - lap_start), 88, 34)
	if best > 0.0:
		_text("BEST " + _clock(best), 116, 20)


func _slanted(corner: Vector2, width: float) -> PackedVector2Array:
	return [corner, corner + Vector2(10, -22), corner + Vector2(10 + width, -22), corner + Vector2(width, 0)]


func _text(text: String, y: float, font_size: int) -> void:
	hud.draw_string_outline(ThemeDB.fallback_font, Vector2(76, y), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, 6, Color(0, 0, 0, 0.35))
	hud.draw_string(ThemeDB.fallback_font, Vector2(76, y), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color(1, 1, 1, 0.9))


func _clock(seconds: float) -> String:
	return "%d:%05.2f" % [int(seconds) / 60, fmod(seconds, 60.0)]
