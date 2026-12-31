extends Node3D
## Throwaway performance spike for risk R1: 8 cars, shadows, smoke and trails.
## The player car drives itself until the screen is touched. Results go to the log
## as KANSEI_BENCH lines, once a minute.

const CARS := 8
const LOOK_AHEAD := 0.35
const SMOKE_DROP := 0.25
const PAINTS: Array[Color] = [
	Color("d9291a"), Color("f0b429"), Color("2f6fde"), Color("e8e6df"),
	Color("1f9e7a"), Color("7b4fd1"), Color("e8751a"), Color("30343f"),
]

var track := Track.new()
var tuning := Tuning.new()
var cars: Array[CarState] = []
var previous: Array[Vector4] = [] # x, height, z, heading one step ago
var nodes: Array[Dictionary] = []
var camera := Camera3D.new()
var focus := Vector3.ZERO
var hud := Control.new()
var label := Label.new()

var touches := {}
var touched := false
var want_boost := false

var frame_ms := PackedFloat32Array()
var last_usec := 0
var minute_start := 0.0
var minutes := 0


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
	label.position = Vector2(24, 16)
	label.add_theme_font_size_override("font_size", 26)
	label.add_theme_color_override("font_outline_color", Color("23252d"))
	label.add_theme_constant_override("outline_size", 8)
	layer.add_child(label)
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	print("KANSEI_BENCH start ", JSON.stringify({
		"method": RenderingServer.get_current_rendering_method(),
		"gpu": RenderingServer.get_video_adapter_name(),
		"screen_hz": DisplayServer.screen_get_refresh_rate(),
		"size": str(DisplayServer.window_get_size()),
	}))


# ---------- World ----------

func _material(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = 0.95
	return m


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


## A band that follows the track between two edges, each given as (offset, height).
func _band(left: Vector2, right: Vector2) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in track.count:
		var j := (i + 1) % track.count
		var a := _side(i, left.x, left.y)
		var b := _side(i, right.x, right.y)
		var c := _side(j, right.x, right.y)
		var d := _side(j, left.x, left.y)
		for v: Vector3 in [a, c, b, a, d, c]:
			st.add_vertex(v)
	st.generate_normals()
	return st.commit()


func _build_world() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("cdb98a")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("bfd0ea")
	env.ambient_light_energy = 0.55
	var world := WorldEnvironment.new()
	world.environment = env
	add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-52, 38, 0)
	sun.light_color = Color("fff1d6")
	sun.light_energy = 1.25
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sun.directional_shadow_max_distance = 130.0
	add_child(sun)

	var ground := PlaneMesh.new()
	ground.size = Vector2(900, 700)
	var ground_node := MeshInstance3D.new()
	ground_node.mesh = ground
	ground_node.material_override = _material(Color("a8946a"))
	ground_node.position = Vector3(150, -0.12, 110)
	add_child(ground_node)
	var half := Track.WIDTH / 2.0
	_add_mesh(_band(Vector2(-Track.LIMIT - 1, -0.06), Vector2(Track.LIMIT + 1, -0.06)), _material(Color("cdbb8d")))
	_add_mesh(_band(Vector2(-half - 0.6, -0.03), Vector2(half + 0.6, -0.03)), _material(Color("efe9da")))
	_add_mesh(_band(Vector2(-half, 0), Vector2(half, 0)), _material(Color("4b4e59")))
	var wall := _material(Color("d1573f"))
	wall.cull_mode = BaseMaterial3D.CULL_DISABLED
	for s: float in [-1.0, 1.0]:
		var edge := s * (Track.LIMIT + 1.0)
		_add_mesh(_band(Vector2(edge, 0), Vector2(edge, 0.9)), wall, true)
		_add_mesh(_band(Vector2(edge - 0.3, 0.9), Vector2(edge + 0.3, 0.9)), _material(Color("efe9da")))

	var ramp := PrismMesh.new()
	ramp.left_to_right = 1.0
	ramp.size = Vector3(4.6, 0.6, Track.WIDTH)
	var ramp_node := MeshInstance3D.new()
	ramp_node.mesh = ramp
	ramp_node.material_override = _material(Color("f0b429"))
	var heading := track.direction(Track.RAMP)
	ramp_node.position = Vector3(track.xs[Track.RAMP], 0.3, track.zs[Track.RAMP]) - Vector3(cos(heading), 0, sin(heading)) * 2.3
	ramp_node.rotation.y = -heading
	add_child(ramp_node)

	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var spots: Array[Transform3D] = []
	while spots.size() < 160:
		var x := rng.randf_range(-60, 360)
		var z := rng.randf_range(-50, 270)
		var clear := true
		for i in range(0, track.count, 4):
			if Vector2(track.xs[i] - x, track.zs[i] - z).length() < Track.LIMIT + 6:
				clear = false
				break
		if clear:
			var size := rng.randf_range(1.5, 4.0)
			spots.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3(size, size * 0.8, size)), Vector3(x, 0.2, z)))
	var rock := SphereMesh.new()
	rock.radial_segments = 7
	rock.rings = 3
	var rocks := MultiMesh.new()
	rocks.transform_format = MultiMesh.TRANSFORM_3D
	rocks.mesh = rock
	rocks.instance_count = spots.size()
	for i in spots.size():
		rocks.set_instance_transform(i, spots[i])
	var rocks_node := MultiMeshInstance3D.new()
	rocks_node.multimesh = rocks
	rocks_node.material_override = _material(Color("8f7a52"))
	add_child(rocks_node)


# ---------- Cars ----------

func _build_car(i: int) -> void:
	var car := CarState.new(track)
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
	for mesh: MeshInstance3D in body.find_children("*", "MeshInstance3D", true, false):
		for s in mesh.mesh.get_surface_count():
			var m: Material = mesh.mesh.surface_get_material(s)
			if m is StandardMaterial3D and m.resource_name.begins_with("paint"):
				m = m.duplicate()
				m.albedo_color = PAINTS[i]
				mesh.set_surface_override_material(s, m)
	var wheels: Array[Node3D] = []
	for z: float in [-1.38, 1.28]:
		for x: float in [-0.83, 0.83]:
			var hub := Node3D.new()
			hub.position = Vector3(x, 0.34, z)
			root.add_child(hub)
			var wheel: Node3D = load("res://assets/cars/wheel.glb").instantiate()
			wheel.rotation.y = PI if x < 0 else 0.0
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
		"smoke": _particles(root, Color(0.92, 0.92, 0.95, 0.5), 40, 0.8, 1.6, Vector3(0, 0.3, -1.6)),
		"jet": _particles(root, Color(0.25, 0.82, 0.9, 0.8), 30, 0.35, 0.7, Vector3(0, 0.4, -2.4)),
	})


func _particles(parent: Node3D, color: Color, amount: int, life: float, size: float, at: Vector3) -> GPUParticles3D:
	var process := ParticleProcessMaterial.new()
	process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	process.emission_box_extents = Vector3(0.8, 0.1, 0.1)
	process.direction = Vector3.UP
	process.spread = 60.0
	process.initial_velocity_min = 0.5
	process.initial_velocity_max = 2.0
	process.gravity = Vector3(0, SMOKE_DROP, 0)
	var grow := CurveTexture.new()
	grow.curve = Curve.new()
	grow.curve.add_point(Vector2(0, 0.35))
	grow.curve.add_point(Vector2(1, 1))
	process.scale_curve = grow
	var fade := GradientTexture1D.new()
	fade.gradient = Gradient.new()
	fade.gradient.colors = PackedColorArray([color, Color(color, 0)])
	process.color_ramp = fade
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
	_measure()
	var f := Engine.get_physics_interpolation_fraction()
	for i in CARS:
		var car := cars[i]
		var p := previous[i].lerp(Vector4(car.x, car.height, car.z, car.heading), f)
		var node := nodes[i]
		var root: Node3D = node.root
		root.position = Vector3(p.x, p.y, p.z)
		root.rotation = Vector3(0, PI / 2.0 - p.w, clampf(-car.slip * 0.12, -0.08, 0.08))
		for w in 4:
			var hub: Node3D = node.wheels[w]
			hub.rotation = Vector3(hub.rotation.x + car.speed() * delta / 0.34, -clampf(car.turn * 0.15, -0.5, 0.5) if w > 1 else 0.0, 0)
		var drifting := car.height == 0.0 and absf(car.slip) > 0.15 and car.speed() > 12.0
		node.smoke.emitting = drifting
		node.jet.emitting = car.boost_left > 0.0
		for trail: Trail3D in node.trails:
			trail.emitting = drifting
	var me := cars[0]
	var target: Vector3 = nodes[0].root.position * Vector3(1, 0, 1) + Vector3(me.vx, 0, me.vz) * LOOK_AHEAD
	focus = focus.lerp(target, 1.0 - exp(-5.0 * delta))
	camera.position = focus + Vector3(0, 66, 38)
	camera.look_at(focus)
	hud.queue_redraw()


func _draw_hud() -> void:
	var size := hud.size
	var car := cars[0]
	for n in 3:
		var fill := clampf(car.nitro - n, 0, 1)
		var at := Vector2(size.x / 2 - 130 + n * 90, size.y - 44)
		hud.draw_rect(Rect2(at, Vector2(80, 20)), Color("23252d"))
		hud.draw_rect(Rect2(at, Vector2(80 * fill, 20)), Color("3fd0e0") if fill == 1.0 else Color("f2593d"))
	var font := ThemeDB.fallback_font
	for side in ["L", "R"]:
		var x := 100.0 if side == "L" else size.x - 100.0
		var ready := car.nitro >= 1.0 and car.boost_left == 0.0
		hud.draw_circle(Vector2(x, size.y - 100), 62, Color("23252d", 0.85 if _pressed(side) else 0.45))
		hud.draw_circle(Vector2(x, size.y - 270), 62, Color("3fd0e0", 0.85) if ready else Color("23252d", 0.45))
		hud.draw_string(font, Vector2(x - 40, size.y - 82), "<" if side == "L" else ">", HORIZONTAL_ALIGNMENT_CENTER, 80, 54)
		hud.draw_string(font, Vector2(x - 40, size.y - 255), "N", HORIZONTAL_ALIGNMENT_CENTER, 80, 44)


# ---------- Measurement ----------

func _measure() -> void:
	var now := Time.get_ticks_usec()
	if last_usec:
		frame_ms.append((now - last_usec) / 1000.0)
	last_usec = now
	if frame_ms.size() % 30 == 0:
		label.text = "%d FPS  %s" % [Engine.get_frames_per_second(), RenderingServer.get_current_rendering_method()]
	if minute_start == 0.0:
		minute_start = now
	if now - minute_start < 60e6:
		return
	var sorted := frame_ms.duplicate()
	sorted.sort()
	var slow := 0
	for ms in sorted:
		slow += int(ms > 20.0)
	var rid := get_viewport().get_viewport_rid()
	minutes += 1
	print("KANSEI_BENCH ", JSON.stringify({
		"minute": minutes,
		"fps": snappedf(sorted.size() / ((now - minute_start) / 1e6), 0.1),
		"over_20ms_percent": snappedf(100.0 * slow / sorted.size(), 0.01),
		"median_ms": snappedf(sorted[sorted.size() / 2], 0.01),
		"p99_ms": snappedf(sorted[int(sorted.size() * 0.99)], 0.01),
		"worst_ms": snappedf(sorted[-1], 0.1),
		"step_ms": snappedf(Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0, 0.01),
		"gpu_ms": snappedf(RenderingServer.viewport_get_measured_render_time_gpu(rid), 0.01),
		"draw_calls": Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
		"triangles": Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME),
	}))
	frame_ms.clear()
	minute_start = now
