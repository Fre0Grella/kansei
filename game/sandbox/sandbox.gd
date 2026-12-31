extends Node3D
## Throwaway sandbox to try driving feel, camera, controls and art style on the phone.
## The player car drives itself until the screen is touched.

const CARS := 8
const LOOK_AHEAD := Vector3(0.26, 0, 0.16) # Seconds of travel, across and up the screen.
const CAMERA_OFFSET := Vector3(0, 45, 33)
const PAINTS: Array[Color] = [
	Color("8e1c17"), Color("b58a35"), Color("1f3f6b"), Color("c9c7c0"),
	Color("2b5344"), Color("4b4358"), Color("9c5330"), Color("2b2d31"),
]
const LEAVES: Array[Color] = [Color("5d6a35"), Color("6f7440"), Color("80693c"), Color("754e33")]
const VIVID := 1.15 # Saturation of every colour.
const SKIDS := 6000 # Enough for 8 cars; the oldest mark is replaced after it has faded.
const SKID_STEP := 1.5 # Metres.
const SKID_CLOCK := 240.0 # Birth times wrap here: the phone stores them with 16 bits.
const STATS: Array[Array] = [ # Label and how to read it from Tuning.
	["SPEED", "top_speed"], ["ACCEL", "acceleration"], ["TURN", "turn_rate"],
	["GRIP", "drift_grip"], ["BOOST", "boost_factor"], ["OFF-ROAD", "verge_factor"],
]
## Solid circles of each prop: x, z, radius. Props not listed are soft.
const SOLID := {
	"tree": [Vector3(0, 0, 0.5)], "pine": [Vector3(0, 0, 0.7)], "rock": [Vector3(0, 0, 1.0)],
	"container": [Vector3(-2, 0, 1.35), Vector3(0, 0, 1.35), Vector3(2, 0, 1.35)],
	"cabin": [Vector3(-1.8, 0, 2.7), Vector3(1.8, 0, 2.7), Vector3(1.4, 3.6, 1.3)],
}
const AMBER := Color("eab22f")
const RED := Color("d2452b")

var track := Track.new()
var tunings: Array[Tuning] = []
var my_model := 0
var show_stats := 8.0 # Seconds left.
var cars: Array[CarState] = []
var previous: Array[Vector4] = [] # x, height, z, heading one step ago
var nodes: Array[Dictionary] = []
var birds: Array[Node3D] = []
var leaves: GPUParticles3D
var skids := MultiMesh.new()
var next_skid := 0
var skid_material := ShaderMaterial.new()
var taken: Array[Vector3] = [] # x, z, radius of placed props
var camera := Camera3D.new()
var focus := Vector3.ZERO
var hud := Control.new()
var font := FontVariation.new()
var outline: PackedVector2Array # The track, for the map.

var touches := {}
var touched := false
var want_boost := false

var lap := 1
var lap_start := 0.0
var best := 0.0
var own_lap := true # False once the bot has driven part of this lap.


func _ready() -> void:
	_build_world()
	_build_skids()
	for i in CARS:
		_build_car(i)
	camera.fov = 40.0
	add_child(camera)
	focus = Vector3(cars[0].x, 0, cars[0].z)
	font.base_font = ThemeDB.fallback_font
	font.variation_embolden = 0.9
	for i in track.count + 1:
		outline.append(Vector2(track.xs[i % track.count], track.zs[i % track.count]))
	var layer := CanvasLayer.new()
	add_child(layer)
	hud.set_anchors_preset(Control.PRESET_FULL_RECT)
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.draw.connect(_draw_hud)
	layer.add_child(hud)


# ---------- World ----------

func _vivid(color: Color) -> Color:
	color.s = minf(1.0, color.s * VIVID)
	return color


func _matte(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = _vivid(color)
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.roughness = 1.0
	m.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


## Car paint, glass and rims: they mirror the sky.
func _glossy(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = _vivid(color)
	m.metallic = 0.15
	m.roughness = 0.5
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
		st.set_color(_vivid(stripes[i % stripes.size()]))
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
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("a9b1cf") # Bluish, so shaded sides and shadows are not black.
	env.ambient_light_energy = 0.75
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_white = 4.0
	var world := WorldEnvironment.new()
	world.environment = env
	add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-58, 145, 0) # High, from the far right: short shadows fall towards the viewer.
	sun.light_color = Color("fff0dc")
	sun.light_energy = 0.9
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 95.0
	sun.shadow_opacity = 0.75
	add_child(sun)

	_add_mesh(_meadow(), _matte(Color.WHITE))
	var half := Track.WIDTH / 2.0
	_add_mesh(_band(Vector2(-half - 1.4, 0.02), Vector2(half + 1.4, 0.02)), _matte(Color("7f7460")))
	var road := ShaderMaterial.new()
	road.shader = preload("res://sandbox/road.gdshader")
	road.set_shader_parameter("half_width", half)
	_add_mesh(_band(Vector2(-half, 0.05), Vector2(half, 0.05)), road)
	for s: float in [-1.0, 1.0]:
		var kerb := [Vector2(s * (half - 0.2), 0.08), Vector2(s * (half + 1.3), 0.08)]
		if s < 0.0:
			kerb.reverse()
		_add_mesh(_band(kerb[0], kerb[1], [Color("7a3229"), Color("948f84")], true), _matte(Color.WHITE))
	for i in Track.KEY_GATES:
		for s: float in [-1.0, 1.0]:
			_build_flag(_side(i, s * (half + 2.5), 0.0))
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
	_border(rng)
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
					st.set_color(_vivid(Color("525e33").lerp(Color("7a724d"), clampf(0.4 + dryness.get_noise_2d(v.x, v.z), 0, 1))))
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
## each; 0 marks a soft prop that may stand on the verge.
func _scatter(prop: String, amount: int, rng: RandomNumberGenerator, small: float, large: float, room: float, leaf := Color.TRANSPARENT) -> void:
	var spots: Array[Transform3D] = []
	var closest := Track.WIDTH / 2.0 + (6.0 + room if room > 0.0 else 2.0)
	while spots.size() < amount:
		var i := rng.randi_range(0, track.count - 1)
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
			spots.append(_spot(at, rng, small, large))
	_place(prop, spots, leaf)


func _spot(at: Vector3, rng: RandomNumberGenerator, small: float, large: float) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(small, large)), at)


## A thick wood around the world, instead of a fence.
func _border(rng: RandomNumberGenerator) -> void:
	const SPACING := 3.6
	var spots: Array[Transform3D] = []
	var area := Track.BOUNDS.grow(-4.0)
	for k in int(area.size.x / SPACING) + 1:
		for z: float in [area.position.y, area.end.y]:
			spots.append(_spot(Vector3(area.position.x + k * SPACING, 0, z), rng, 1.3, 1.9))
	for k in range(1, int(area.size.y / SPACING) + 1):
		for x: float in [area.position.x, area.end.x]:
			spots.append(_spot(Vector3(x, 0, area.position.y + k * SPACING), rng, 1.3, 1.9))
	_place("pine", spots, Color("37482f"))


## Draws a prop at every spot and makes it solid. `leaf` repaints its "leaf" parts.
func _place(prop: String, spots: Array[Transform3D], leaf: Color) -> void:
	for spot in spots:
		for circle: Vector3 in SOLID.get(prop, []):
			var at := spot * Vector3(circle.x, 0, circle.y)
			track.add_obstacle(at.x, at.z, circle.z * spot.basis.get_scale().x)
	var model: Node3D = load("res://assets/props/%s.glb" % prop).instantiate()
	for part: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		var copies := MultiMesh.new()
		copies.transform_format = MultiMesh.TRANSFORM_3D
		copies.mesh = part.mesh
		copies.instance_count = spots.size()
		for i in spots.size():
			copies.set_instance_transform(i, spots[i] * _within(model, part))
		var source: BaseMaterial3D = part.mesh.surface_get_material(0)
		var node := MultiMeshInstance3D.new()
		node.multimesh = copies
		node.material_override = _matte(leaf if leaf.a > 0.0 and source.resource_name.begins_with("leaf") else source.albedo_color)
		add_child(node)
	model.free()


## Marks a key gate. Cars drive through it.
func _build_flag(at: Vector3) -> void:
	for part: Array in [[Vector3(0.12, 4.4, 0.12), Vector3(0, 2.2, 0), Color("b9b6ad")], [Vector3(1.5, 0.9, 0.06), Vector3(0.8, 3.8, 0), RED]]:
		var box := BoxMesh.new()
		box.size = part[0]
		var node := MeshInstance3D.new()
		node.mesh = box
		node.material_override = _matte(part[2])
		node.position = at + part[1]
		add_child(node)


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
	tunings.append(Cars.tuning(Cars.LIST[i % Cars.LIST.size()]))
	var car := CarState.new(track, tunings[i])
	var normal := Vector2(-sin(car.heading), cos(car.heading))
	var back := Vector2(cos(car.heading), sin(car.heading)) * -7.0 * (i / 2)
	var side := normal * (3.0 if i % 2 else -3.0)
	car.x += back.x + side.x
	car.z += back.y + side.y
	track.nearest(car.x, car.z, car.index)
	car.index = track.near_index
	if i > 1:
		car.progress = -1 # Starts behind the finish line.
	cars.append(car)
	previous.append(Vector4(car.x, 0, car.z, car.heading))

	nodes.append(_build_model(Cars.LIST[i % Cars.LIST.size()], PAINTS[i]))


func _build_model(model: Dictionary, paint: Color) -> Dictionary:
	var root := Node3D.new()
	add_child(root)
	var middle: float = (model.axles.x + model.axles.y) / 2.0
	var body: Node3D = load("res://assets/cars/%s.glb" % model.model).instantiate()
	body.position.z = -middle
	root.add_child(body)
	_repaint(body, paint)
	var wheels: Array[Node3D] = []
	for axle: float in [model.axles.x, model.axles.y]:
		for x: float in [-0.83, 0.83]:
			var hub := Node3D.new()
			hub.position = Vector3(x, model.wheel, axle - middle)
			root.add_child(hub)
			var wheel: Node3D = load("res://assets/cars/wheel.glb").instantiate()
			wheel.rotation.y = PI if x < 0 else 0.0
			wheel.scale = Vector3.ONE * model.wheel / 0.34
			_repaint(wheel, paint)
			hub.add_child(wheel)
			wheels.append(hub)
	return {
		"root": root, "wheels": wheels, "marks": [Vector3.INF, Vector3.INF], "radius": model.wheel,
		"smoke": _particles(root, [Color(0.85, 0.85, 0.85, 0.42)], 60, 1.0, 1.9, Vector3(0, 0.3, -1.6)),
		"jet": _particles(root, [Color(0.55, 0.72, 0.85, 0.7)], 36, 0.35, 0.8, Vector3(0, 0.45, -middle - 0.2)),
		"flame": _particles(root, [Color("fff3b0"), Color("ff9a2e")], 24, 0.16, 0.6, Vector3(0, 0.45, -middle - 0.1)),
		"dirt": _flakes(root, [Color("4c5a2b"), Color("6b5a45"), Color("4d4033")], 50, 0.7, 0.55, Vector3(0, 0.2, -1.5), 5.0),
		"sparks": _burst(_flakes(root, [Color("fff3b0"), Color("ffb02e")], 22, 0.45, 0.28, Vector3(0, 0.6, 1.4), 11.0)),
		"landing": _burst(_particles(root, [Color(0.58, 0.54, 0.47, 0.45)], 26, 0.7, 1.7, Vector3(0, 0.2, 0), 7.0, 85.0)),
		"confetti": _burst(_flakes(root, PAINTS.slice(0, 7), 90, 1.8, 0.45, Vector3(0, 1.0, 2.0), 13.0)),
	}


## The player's next car. It keeps its place on the track; the best time starts again.
func _change_car() -> void:
	my_model = (my_model + 1) % Cars.LIST.size()
	nodes[0].root.queue_free()
	nodes[0] = _build_model(Cars.LIST[my_model], PAINTS[0])
	tunings[0] = Cars.tuning(Cars.LIST[my_model])
	best = 0.0
	own_lap = false
	show_stats = 6.0


func _build_skids() -> void:
	skid_material.shader = preload("res://sandbox/skid.gdshader")
	skid_material.set_shader_parameter("clock", SKID_CLOCK)
	var piece := PlaneMesh.new()
	piece.size = Vector2.ONE
	piece.material = skid_material
	skids.transform_format = MultiMesh.TRANSFORM_3D
	skids.use_custom_data = true
	skids.mesh = piece
	skids.instance_count = SKIDS
	for i in SKIDS: # Hidden until used.
		skids.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ZERO), Vector3.ZERO))
	var node := MultiMeshInstance3D.new()
	node.multimesh = skids
	node.custom_aabb = AABB(Vector3(-200, -10, -200), Vector3(700, 40, 700))
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)


## Lays tyre marks behind the rear wheels, one straight piece at a time.
func _mark(node: Dictionary, drifting: bool) -> void:
	for w in 2:
		if not drifting:
			node.marks[w] = Vector3.INF
			continue
		var at: Vector3 = node.wheels[w].global_position + Vector3.UP * (0.07 - node.radius)
		var from: Vector3 = node.marks[w]
		if from == Vector3.INF:
			node.marks[w] = at
		elif from.distance_to(at) >= SKID_STEP:
			var along := at - from
			var across := along.cross(Vector3.UP).normalized() * 0.26
			skids.set_instance_transform(next_skid, Transform3D(Basis(across, Vector3.UP, along), (from + at) / 2.0))
			skids.set_instance_custom_data(next_skid, Color(_skid_time(), 0, 0))
			next_skid = (next_skid + 1) % SKIDS
			node.marks[w] = at


func _skid_time() -> float:
	return fmod(Time.get_ticks_msec() / 1000.0, SKID_CLOCK)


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
		Driving.step(car, steer, boost, track, tunings[i])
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
	if at.y < size.y * 0.2:
		return "" if side else "CAR" if at.y < 60.0 else "BACK" if cars[0].missed else ""
	if side == "":
		return ""
	return side if at.y > size.y * 0.68 else "N" + side


func _pressed(zone: String) -> bool:
	return zone in touches.values()


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch and not event.pressed:
		touches.erase(event.index)
	elif event is InputEventScreenTouch or event is InputEventScreenDrag:
		var zone := _zone(event.position)
		if zone in ["CAR", "BACK"]:
			if event is InputEventScreenTouch:
				if zone == "CAR":
					_change_car()
				else:
					Driving.respawn(cars[0], track)
			return
		touched = true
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
			hub.rotation = Vector3(hub.rotation.x + car.speed() * delta / node.radius, clampf(car.slip * 0.6, -0.5, 0.5) if w > 1 else 0.0, 0)
		var drifting := not car.in_air and absf(car.slip) > 0.15 and car.speed() > 12.0
		node.smoke.emitting = drifting
		node.jet.emitting = car.boost_left > 0.0
		node.flame.emitting = car.boost_left > 0.0
		node.dirt.emitting = car.off_road and not car.in_air and car.speed() > 10.0
		_mark(node, drifting)
	skid_material.set_shader_parameter("now", _skid_time())
	show_stats -= delta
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


## Faint arrows and nitro buttons that light up when touched, plus lap, times, map and boost.
func _draw_hud() -> void:
	var size := hud.size
	var car := cars[0]
	var ready := car.nitro >= 1.0 and car.boost_left == 0.0
	for side: String in ["L", "R"]:
		var d := -1.0 if side == "L" else 1.0
		var at := Vector2(size.x / 2 + d * (size.x / 2 - 110), size.y - 95)
		var arrow: PackedVector2Array = [Vector2(40, 0), Vector2(2, -34), Vector2(2, -14), Vector2(-34, -14), Vector2(-34, 14), Vector2(2, 14), Vector2(2, 34)]
		hud.draw_colored_polygon(Transform2D(0, Vector2(d, 1), 0, at) * arrow, Color(1, 1, 1, 0.65 if _pressed(side) else 0.25))
		var nitro := at - Vector2(0, 165)
		var tone := Color(AMBER, 0.75) if ready else Color(1, 1, 1, 0.25)
		if _pressed("N" + side):
			tone.a = 1.0
		hud.draw_circle(nitro, 36, Color(tone, tone.a * 0.3))
		hud.draw_arc(nitro, 36, 0, TAU, 40, tone, 4.0, true)
		_text("N", nitro + Vector2(-13, 13), 36, tone)

	# Boost: full segments are amber, the one that is charging is red.
	for n in 3:
		var corner := Vector2(size.x / 2 - 159 + n * 108, size.y - 36)
		var fill := clampf(car.nitro - n, 0.0, 1.0)
		_pill(corner, 102, Color(1, 1, 1, 0.3))
		if fill > 0.12: # Shorter than its own round ends otherwise.
			_pill(corner, 102 * fill, AMBER if fill == 1.0 else RED)

	hud.draw_rect(Rect2(64, 20, 84, 84), RED)
	_text("LAP", Vector2(84, 44), 20)
	_text(str(lap), Vector2(106 - 13 * str(lap).length(), 94), 46)
	hud.draw_rect(Rect2(148, 20, 178, 52), Color(0.1, 0.11, 0.14, 0.6))
	_text(_clock(car.time - lap_start), Vector2(162, 58), 34)
	hud.draw_rect(Rect2(148, 72, 178, 32), Color(0.1, 0.11, 0.14, 0.42))
	_text("BEST " + (_clock(best) if best > 0.0 else "-:--.--"), Vector2(162, 95), 20)

	# Tap the name to change car; its values show for a while.
	var middle := size.x / 2
	var tuning := tunings[0]
	hud.draw_rect(Rect2(middle - 90, 20, 180, 36), Color(0.1, 0.11, 0.14, 0.6))
	_text(Cars.LIST[my_model].name, Vector2(middle - 78, 46), 22)
	hud.draw_colored_polygon([Vector2(middle + 66, 28), Vector2(middle + 78, 38), Vector2(middle + 66, 48)], AMBER)
	if car.missed:
		hud.draw_rect(Rect2(middle - 150, 64, 300, 56), RED)
		_text("CHECKPOINT MISSED", Vector2(middle - 126, 88), 22)
		_text("tap here to go back", Vector2(middle - 78, 110), 16)
	elif show_stats > 0.0:
		hud.draw_rect(Rect2(middle - 90, 56, 180, 8 + 20 * STATS.size()), Color(0.1, 0.11, 0.14, 0.42))
		for n in STATS.size():
			var values := Cars.LIST.map(func(c: Dictionary) -> float: return Cars.tuning(c).get(STATS[n][1]))
			var part: float = 0.25 + 0.75 * inverse_lerp(values.min(), values.max(), tuning.get(STATS[n][1]))
			_text(STATS[n][0], Vector2(middle - 78, 76 + n * 20), 13)
			hud.draw_rect(Rect2(middle, 66 + n * 20, 78, 8), Color(1, 1, 1, 0.25))
			hud.draw_rect(Rect2(middle, 66 + n * 20, 78 * part, 8), AMBER)

	# The whole track with every car on it, top right.
	var to_map := Transform2D(0, Vector2.ONE * 0.6, 0, Vector2(size.x - 250, 14))
	hud.draw_polyline(to_map * outline, Color(0.1, 0.11, 0.14, 0.5), 9.0, true)
	hud.draw_polyline(to_map * outline, Color(1, 1, 1, 0.8), 4.0, true)
	var next := Track.GATES.find_custom(func(i: int) -> bool: return i in Track.KEY_GATES and i > Track.GATES[posmod(car.progress, Track.GATES.size())])
	var gate := Track.GATES[maxi(next, 0)] # The next key gate, or the finish.
	var across := Vector2.from_angle(track.direction(gate) + PI / 2.0) * 9.0
	var on_map := to_map * outline[gate]
	hud.draw_line(on_map - across, on_map + across, AMBER, 9.0 if car.missed else 5.0)
	for i in range(CARS - 1, -1, -1):
		var spot := to_map * Vector2(cars[i].x, cars[i].z)
		hud.draw_circle(spot, 8.0 if i == 0 else 5.0, Color.WHITE)
		hud.draw_circle(spot, 6.0 if i == 0 else 3.5, PAINTS[i])


func _pill(corner: Vector2, width: float, color: Color) -> void:
	var box := StyleBoxFlat.new()
	box.bg_color = color
	box.set_corner_radius_all(8)
	hud.draw_style_box(box, Rect2(corner, Vector2(width, 16)))


func _text(text: String, at: Vector2, font_size: int, color := Color.WHITE) -> void:
	hud.draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)


func _clock(seconds: float) -> String:
	return "%d:%05.2f" % [int(seconds) / 60, fmod(seconds, 60.0)]
