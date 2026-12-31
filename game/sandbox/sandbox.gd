extends Node3D
## The race on the screen: input, cars, camera. The valley is in world.gd, what is drawn over it in hud.gd.
## The player car drives itself until the screen is touched, and again after the finish.

const World := preload("res://sandbox/world.gd")
const Effects := preload("res://sandbox/effects.gd")
const Hud := preload("res://sandbox/hud.gd")

const CARS := 8
const LOOK_AHEAD := Vector3(0.26, 0, 0.16) # Seconds of travel, across and up the screen.
const CAMERA_OFFSET := Vector3(0, 45, 33)
const PAINTS: Array[Color] = [
	Color("8e1c17"), Color("b58a35"), Color("1f3f6b"), Color("c9c7c0"),
	Color("2b5344"), Color("4b4358"), Color("9c5330"), Color("2b2d31"),
]
const SKIDS := 6000 # Enough for 8 cars; the oldest mark is replaced after it has faded.
const SKID_STEP := 1.5 # Metres.
const SKID_CLOCK := 240.0 # Birth times wrap here: the phone stores them with 16 bits.
const PLACE_DELAY := 0.5 # Seconds a new place must last before it shows, so that a close race does not flicker.

var world := World.new()
var track := world.track
var tunings: Array[Tuning] = []
var my_model := 0
var show_stats := 8.0 # Seconds left.
var race: Race
var paused := false
var shown_place := 0
var place_age := 0.0 # Seconds since the real place differs from the shown one.
var clock := 0.0 # Seconds shown; stands still during a pause.
var cars: Array[CarState] = []
var previous: Array[Vector4] = [] # x, height, z, heading one step ago
var nodes: Array[Dictionary] = []
var leaves: GPUParticles3D
var skids := MultiMesh.new()
var next_skid := 0
var skid_material := ShaderMaterial.new()
var camera := Camera3D.new()
var focus := Vector3.ZERO
var hud := Hud.new()

var touches := {}
var touched := false
var want_boost := false

var best := INF # Lap of the player with this car, over all races. Laps of the autopilot do not count.
var car_changed := false # During this lap.


func _ready() -> void:
	add_child(world)
	_build_falling_leaves()
	_build_skids()
	for i in CARS:
		tunings.append(Cars.tuning(Cars.LIST[i % Cars.LIST.size()]))
		nodes.append(_build_model(Cars.LIST[i % Cars.LIST.size()], PAINTS[i]))
	_start_race()
	camera.fov = 40.0
	add_child(camera)
	var layer := CanvasLayer.new()
	add_child(layer)
	hud.set_anchors_preset(Control.PRESET_FULL_RECT)
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.game = self
	layer.add_child(hud)


# ---------- Cars ----------

func _start_race() -> void:
	cars.assign(tunings.map(func(tuning: Tuning) -> CarState: return CarState.new(track, tuning)))
	race = Race.new(cars, track)
	previous.assign(cars.map(func(car: CarState) -> Vector4: return Vector4(car.x, car.height, car.z, car.heading)))
	for node in nodes:
		node.marks = [Vector3.INF, Vector3.INF]
		for effect: Variant in node.values(): # Left on by the race before.
			if effect is GPUParticles3D:
				effect.emitting = false
	shown_place = race.order(cars, track).find(0)
	place_age = 0.0
	_warm_up(true)
	focus = Vector3(cars[0].x, cars[0].height, cars[0].z)
	touches.clear()
	touched = false
	car_changed = false
	want_boost = false
	_pause(false)


## Runs every effect once with nothing to see, or the phone stops at the first drift to build its shaders.
func _warm_up(on: bool) -> void:
	for effect: Variant in nodes[0].values():
		if effect is GPUParticles3D:
			effect.amount_ratio = 0.0 if on else 1.0
			effect.emitting = on


func _pause(on: bool) -> void:
	paused = on
	Engine.time_scale = 0.0 if on else 1.0 # Holds the simulation, the particles and the water.


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED and race and not race.has_finished(0): # A call, or another app.
		_pause(true)
	elif what == NOTIFICATION_WM_GO_BACK_REQUEST: # A swipe from the edge, where the thumbs are, must not end a race.
		if paused or race.has_finished(0):
			get_tree().quit()
		else:
			_pause(true)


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
		"smoke": Effects.fading(Effects.particles(root, [Color("9c9a97"), Color("868482")], 15, 0.7, 2.1, Vector3(0, 0.3, -2.5))),
		"jet": Effects.fading(Effects.particles(root, [Color("9a9794"), Color("6f6c6b")], 8, 0.45, 1.2, Vector3(0, 0.5, -3.4))),
		"flame": Effects.flames(root, Vector3(0, 0.5, -2.1)),
		"dirt": Effects.flakes(root, [Color("4c5a2b"), Color("6b5a45"), Color("4d4033")], 50, 0.7, 0.55, Vector3(0, 0.2, -1.5), 5.0),
		"sparks": Effects.burst(Effects.flakes(root, [Color("fff3b0"), Color("ffb02e")], 22, 0.45, 0.28, Vector3(0, 0.6, 1.4), 11.0)),
		"landing": Effects.burst(Effects.fading(Effects.particles(root, [Color("a89a82"), Color("8f836e")], 18, 0.6, 1.2, Vector3(0, 0.2, 0), 7.0, 85.0))),
		"confetti": Effects.burst(Effects.flakes(root, PAINTS.slice(0, 7), 90, 1.8, 0.45, Vector3(0, 1.0, 2.0), 13.0)),
	}


## The player's next car. It keeps its place on the track; the best time starts again.
func _change_car() -> void:
	my_model = (my_model + 1) % Cars.LIST.size()
	nodes[0].root.queue_free()
	nodes[0] = _build_model(Cars.LIST[my_model], PAINTS[0])
	tunings[0] = Cars.tuning(Cars.LIST[my_model])
	best = INF
	car_changed = true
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
	node.custom_aabb = AABB(Vector3(-50, -10, -50), Vector3(950, 60, 700))
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)


## Lays tyre marks behind the rear wheels, one straight piece at a time.
func _mark(node: Dictionary, drifting: bool) -> void:
	for w in 2:
		if not drifting:
			node.marks[w] = Vector3.INF
			continue
		var at: Vector3 = node.wheels[w].global_position + Vector3.UP * (0.05 - node.radius)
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
	return fmod(clock, SKID_CLOCK)


## Parts named "paint" take the car's colour.
func _repaint(model: Node3D, paint: Color) -> void:
	for part: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		var source: BaseMaterial3D = part.mesh.surface_get_material(0)
		if not source.emission_enabled:
			part.material_override = World._glossy(paint if source.resource_name.begins_with("paint") else source.albedo_color)


## Leaves drifting down around the camera.
func _build_falling_leaves() -> void:
	leaves = Effects.flakes(self, World.LEAVES, 45, 7.0, 0.6, Vector3.ZERO, 1.0)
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
	var lane := (i % 4 - 1.5) * 2.2
	var h := track.direction(goal)
	var aim := atan2(track.zs[goal] + cos(h) * lane - car.z, track.xs[goal] - sin(h) * lane - car.x)
	var travel := atan2(car.vz, car.vx) if car.speed() > 0.1 else car.heading
	var error := wrapf(aim - travel - car.slip * 0.5, -PI, PI)
	return Vector2(signf(error) if absf(error) > 0.08 else 0.0, 1.0 if absf(error) < 0.2 else 0.0)


func _physics_process(delta: float) -> void:
	var waiting := not race.has_started()
	race.tick(delta)
	if not race.has_started():
		return
	if waiting:
		_warm_up(false)
	for i in CARS:
		var car := cars[i]
		previous[i] = Vector4(car.x, car.height, car.z, car.heading)
		var steer: float
		var boost: bool
		if i == 0 and touched and not race.has_finished(0):
			steer = float(_pressed("R")) - float(_pressed("L"))
			boost = want_boost
			want_boost = false
		else:
			var bot := _bot(i)
			steer = bot.x
			boost = bot.y > 0.0
			if Driving.needs_respawn(car):
				Driving.respawn(car, track)
		Driving.step(car, steer, boost, track, tunings[i])
		for event in car.events:
			var effect: String = { CarState.Event.HIT: "sparks", CarState.Event.LAND: "landing", CarState.Event.LAP: "confetti" }.get(event, "")
			if effect == "confetti" and i > 0:
				continue
			if effect and not nodes[i][effect].emitting: # A long scrape reports a hit at every step.
				nodes[i][effect].restart()
	Driving.touch(cars, track)
	if CarState.Event.LAP in cars[0].events and not race.has_finished(0):
		if touched and not car_changed:
			best = minf(best, race.lap_time(0))
		car_changed = false
	race.close_laps(cars, track)
	var place := race.order(cars, track).find(0)
	place_age = 0.0 if place == shown_place else place_age + delta
	if place_age > PLACE_DELAY:
		shown_place = place


# ---------- Touch: steering at the bottom, nitro above it, on both sides ----------

func _zone(at: Vector2) -> String:
	var size := hud.size
	if paused or race.has_finished(0) or at.y < size.y * 0.2:
		return ""
	var side := "L" if at.x < size.x * 0.4 else "R" if at.x > size.x * 0.6 else ""
	if side == "":
		return ""
	return side if at.y > size.y * 0.68 else "N" + side


## What can be tapped now, and where.
func _buttons() -> Dictionary[String, Rect2]:
	var middle := hud.size / 2.0
	if paused:
		return { "RESUME": Rect2(middle.x - 130, middle.y - 30, 260, 64), "RESTART": Rect2(middle.x - 130, middle.y + 50, 260, 64) }
	if race.has_finished(0):
		return { "RACE AGAIN": Rect2(middle.x - 130, hud.size.y - 92, 260, 64) }
	var buttons: Dictionary[String, Rect2] = { "PAUSE": Rect2(hud.size.x - 128, 20, 64, 64), "CAR": Rect2(middle.x - 90, 20, 180, 36) }
	if Driving.needs_respawn(cars[0]):
		buttons["BACK"] = Rect2(middle.x - 150, 64, 300, 56)
	return buttons


func _press(button: String) -> void:
	match button:
		"PAUSE": _pause(true)
		"RESUME": _pause(false)
		"RESTART", "RACE AGAIN": _start_race()
		"CAR": _change_car()
		"BACK": Driving.respawn(cars[0], track)


func _pressed(zone: String) -> bool:
	return zone in touches.values()


func _input(event: InputEvent) -> void:
	if event is InputEventKey and not event.echo:
		_key(event.keycode, event.pressed)
	elif event is InputEventScreenTouch and not event.pressed:
		touches.erase(event.index)
	elif event is InputEventScreenTouch or event is InputEventScreenDrag:
		if event is InputEventScreenTouch:
			var buttons := _buttons()
			for button in buttons:
				if buttons[button].grow(10).has_point(event.position):
					_press(button)
					return
		var zone := _zone(event.position)
		if zone == "":
			touches.erase(event.index)
			return
		touched = true
		if zone.begins_with("N") and not str(touches.get(event.index, "")).begins_with("N"):
			want_boost = true
		touches[event.index] = zone


## The same controls on a computer: arrows or A and D, space for nitro, C car, R way back,
## P or Escape pause, Enter for the big button on the screen.
func _key(key: Key, down: bool) -> void:
	var side: String = { KEY_LEFT: "L", KEY_A: "L", KEY_RIGHT: "R", KEY_D: "R" }.get(key, "")
	if side != "":
		touched = true
		if down:
			touches[key] = side
		else:
			touches.erase(key)
	elif down and key == KEY_SPACE:
		touched = true
		want_boost = true
	elif down:
		var buttons := _buttons()
		for button: String in { KEY_C: ["CAR"], KEY_R: ["BACK"], KEY_P: ["PAUSE", "RESUME"], KEY_ESCAPE: ["PAUSE", "RESUME"], KEY_ENTER: ["RESUME", "RACE AGAIN"] }.get(key, []):
			if buttons.has(button):
				_press(button)
				return


# ---------- Drawing ----------

func _process(delta: float) -> void:
	clock += delta
	var f := Engine.get_physics_interpolation_fraction()
	for i in CARS:
		var car := cars[i]
		var p := previous[i].lerp(Vector4(car.x, car.height, car.z, car.heading), f)
		var node := nodes[i]
		var root: Node3D = node.root
		root.position = Vector3(p.x, p.y + 0.1, p.z)
		var pitch := lerpf(root.rotation.x, -atan2(car.climb, maxf(car.speed(), 10.0)), 1.0 - exp(-14.0 * delta))
		root.rotation = Vector3(pitch, PI / 2.0 - p.w, clampf(-car.slip * 0.14, -0.1, 0.1))
		for w in 4:
			var hub: Node3D = node.wheels[w]
			hub.rotation = Vector3(hub.rotation.x + car.speed() * delta / node.radius, clampf(car.slip * 0.6, -0.5, 0.5) if w > 1 else 0.0, 0)
		var drifting := not car.in_air and absf(car.slip) > 0.15 and car.speed() > 12.0
		if not race.has_started():
			continue
		node.smoke.emitting = drifting
		var crowd := 0.0 # Cars close by: their smoke adds up, so each puff lives shorter.
		for other in cars:
			crowd += clampf(1.5 - Vector2(other.x - car.x, other.z - car.z).length() / 20.0, 0.0, 1.0)
		node.smoke.speed_scale = minf(1.0 + 0.4 * (crowd - 1.0), 2.2) # The car itself counts as 1.
		node.smoke.amount_ratio = 1.0 / node.smoke.speed_scale
		node.jet.emitting = car.boost_left > 0.0
		node.flame.emitting = car.boost_left > 0.0
		node.dirt.emitting = car.off_road and not car.in_air and car.speed() > 10.0
		_mark(node, drifting)
	skid_material.set_shader_parameter("now", _skid_time())
	show_stats -= delta
	var me := cars[0]
	var target: Vector3 = nodes[0].root.position + Vector3(me.vx, 0, me.vz) * LOOK_AHEAD
	focus = focus.lerp(target, 1.0 - exp(-5.0 * delta))
	camera.position = focus + CAMERA_OFFSET
	camera.look_at(focus)
	leaves.position = focus + Vector3(0, 16, 0)
