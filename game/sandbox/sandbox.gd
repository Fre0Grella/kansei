extends Node3D
## The game on the screen: menu, garage, free play and race, with input, cars and camera.
## The valley is in world.gd, the training ground in places/training.gd, what is drawn over them in hud.gd. Design: docs/design/menu.md
## In a race the player car drives itself until the screen is touched, and again after the finish.

enum Mode { MENU, GARAGE, DRIVE, RACE }

const World := preload("res://sandbox/world.gd")
const TrainingWorld := preload("res://sandbox/places/training.gd")
const Effects := preload("res://sandbox/effects.gd")
const Hud := preload("res://sandbox/hud.gd")

const CARS := 8
const LOOK_AHEAD := Vector3(0.26, 0, 0.16) # Seconds of travel, across and up the screen.
## Camera around the car: turn, angle above it, metres away, metres to the side.
const DRIVING_VIEW := Vector4(0, 0.938, 55.8, 0)
const MENU_VIEW := Vector4(0.65, 0.2, 10.5, -1.7)
const SWIPE := 60.0 # Pixels.
const PAINTS: Array[Color] = [
	Color("8e1c17"), Color("b58a35"), Color("1f3f6b"), Color("c9c7c0"),
	Color("2b5344"), Color("4b4358"), Color("9c5330"), Color("2b2d31"),
]
const SKIDS := 6000 # Enough for 8 cars; the oldest mark is replaced after it has faded.
const SKID_STEP := 1.5 # Metres.
const SKID_CLOCK := 240.0 # Birth times wrap here: the phone stores them with 16 bits.
const PLACE_DELAY := 0.5 # Seconds a new place must last before it shows, so that a close race does not flicker.

var training := TrainingWorld.new() # The menu is here too.
var valley: World # Built for the first race: it takes much longer.
var loading := false
var world: World = training # The one with the player.
var track := world.track
var tunings: Array[Tuning] = []
var my_model := 0
var shown_model := 0 # In the garage.
var slide := 0.0 # Metres from the pose of the car that enters the garage.
var mode := Mode.MENU
var view := DRIVING_VIEW
var yard := randi() % TrainingGround.STARTS.size() # Where the car waits; another one after every race.
var menu_turn := MENU_VIEW.x # Changed with a finger, or by itself.
var menu_spin := 0.12 # Radians per second: once around in 52 s.
var settings_path := "user://settings.cfg"
var language := "" # Empty until the player chooses one.
var race: Race # Only during a race.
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
var swipe_from := {} # Finger -> where it touched the garage.
var touched := false
var want_boost := false

var best := INF # Lap of the player with this car, over all races. Laps of the autopilot do not count.


func _ready() -> void:
	_build_sky()
	add_child(training)
	_build_falling_leaves()
	_build_skids()
	for i in CARS:
		tunings.append(Cars.tuning(Cars.LIST[i % Cars.LIST.size()]))
		nodes.append(_build_model(Cars.LIST[i % Cars.LIST.size()], PAINTS[i]))
	_load_settings()
	_park_in_yard()
	_open_menu()
	view = MENU_VIEW
	camera.fov = 40.0
	camera.far = 1000.0 # The other map is further away.
	add_child(camera)
	var layer := CanvasLayer.new()
	add_child(layer)
	hud.set_anchors_preset(Control.PRESET_FULL_RECT)
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.game = self
	layer.add_child(hud)


## Sky and sun, the same for both maps.
func _build_sky() -> void:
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


# ---------- Settings ----------

func _load_settings() -> void:
	var file := ConfigFile.new()
	file.load(settings_path) # Empty at the first launch.
	language = file.get_value("player", "language", "")
	var known := TranslationServer.get_loaded_locales()
	var phone := OS.get_locale_language()
	TranslationServer.set_locale(language if language in known else phone if phone in known else "en")
	var car: String = file.get_value("player", "car", "")
	_use(maxi(0, Cars.LIST.find_custom(func(c: Dictionary) -> bool: return c.model == car)))


func _save_settings() -> void:
	var file := ConfigFile.new()
	file.set_value("player", "language", language)
	file.set_value("player", "car", Cars.LIST[my_model].model)
	file.save(settings_path)


# ---------- Menu, garage and free play ----------

func _open_menu() -> void:
	mode = Mode.MENU
	race = null
	_pause(false)
	cars.resize(1)
	_stop_effects()
	_warm_up(true)
	menu_turn = _clear_turn()


## A new car standing at the chosen start of the training ground.
func _park_in_yard() -> void:
	var car := CarState.new(track, tunings[0])
	var place := TrainingGround.STARTS[yard]
	var at := TrainingGround.MIDDLE + Vector2(place.x, place.y)
	car.index = 0
	car.x = at.x
	car.z = at.y
	car.rest_x = at.x
	car.rest_z = at.y
	car.heading = deg_to_rad(place.z)
	car.height = track.ground(at.x, at.y)
	cars.assign([car])
	previous.assign([Vector4(car.x, car.height, car.z, car.heading)])
	nodes[0].marks = [Vector3.INF, Vector3.INF]
	focus = Vector3(car.x, car.height, car.z)


func _enter(place: World) -> void:
	world = place
	track = place.track


func _start_drive() -> void:
	mode = Mode.DRIVE
	_warm_up(false)


## Stops the car where it is, on the ground, for the menu.
func _stop_car() -> void:
	var car := cars[0]
	if car.in_air:
		car.height = track.ground(car.x, car.z, car.height)
		car.in_air = false
		if track.is_lost(car.x, car.z, car.height): # Over the river.
			Driving.respawn(car, track)
	car.vx = 0.0
	car.vz = 0.0
	car.climb = 0.0
	car.slip = 0.0
	car.turn = 0.0
	car.boost_left = 0.0
	car.rest_time = 0.0
	previous[0] = Vector4(car.x, car.height, car.z, car.heading)


## The usual turn of the camera, or the next one with nothing solid between it and the car.
func _clear_turn() -> float:
	for k: int in [0, 1, -1, 2, -2, 3, -3, 4]:
		if _is_clear(MENU_VIEW.x + k * PI / 4.0):
			return MENU_VIEW.x + k * PI / 4.0
	return MENU_VIEW.x


func _is_clear(turn: float) -> bool:
	var car := cars[0]
	for metres in range(3, int(MENU_VIEW.z) + 2):
		var at := Vector2(car.x + sin(turn) * metres, car.z + cos(turn) * metres)
		if track.ground(at.x, at.y) >= car.height + 1.0 + metres * 0.15:
			return false
		for thing: Vector3 in track.obstacles_near(at.x, at.y):
			if at.distance_to(Vector2(thing.x, thing.y)) <= thing.z + 1.0:
				return false
	return true


## Round the car, slowly, and back again where something solid is in the way.
func _turn_menu(delta: float) -> void:
	var next := menu_turn + menu_spin * delta
	if _is_clear(menu_turn) and not _is_clear(next):
		menu_spin = -menu_spin
	else:
		menu_turn = next


## Another car drives into the garage as the present one leaves: forwards for the next, backwards for the one before.
func _show_car(model: int, way := 0) -> void:
	shown_model = posmod(model, Cars.LIST.size())
	var old: Node3D = nodes[0].root
	nodes[0] = _build_model(Cars.LIST[shown_model], PAINTS[0])
	slide = -14.0 * way
	if way == 0:
		old.queue_free()
		return
	var leave := create_tween()
	leave.tween_property(old, "position", old.position + old.basis.z.normalized() * 16.0 * way, 0.35).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	leave.tween_callback(old.queue_free)


## Makes it the player's car; the best time starts again.
func _use(model: int) -> void:
	if model != my_model:
		best = INF
	my_model = model
	tunings[0] = Cars.tuning(Cars.LIST[model])
	if shown_model != model:
		_show_car(model)


# ---------- Cars ----------

## Against seven bots, or alone against the clock.
func _start_race(alone := false) -> void:
	if valley == null:
		loading = true
		for n in 2: # Shows it before the work starts.
			await get_tree().process_frame
		valley = World.new()
		add_child(valley)
		loading = false
	mode = Mode.RACE
	_enter(valley)
	cars.assign(tunings.slice(0, 1 if alone else CARS).map(func(tuning: Tuning) -> CarState: return CarState.new(track, tuning)))
	race = Race.new(cars, track)
	previous.assign(cars.map(func(car: CarState) -> Vector4: return Vector4(car.x, car.height, car.z, car.heading)))
	_stop_effects()
	shown_place = race.order(cars, track).find(0)
	place_age = 0.0
	_warm_up(true)
	focus = Vector3(cars[0].x, cars[0].height, cars[0].z)
	touches.clear()
	touched = false
	want_boost = false
	_pause(false)


## Ends what the drive before left on, and hides the cars that do not take part.
func _stop_effects() -> void:
	for i in CARS:
		nodes[i].root.visible = i < cars.size()
		nodes[i].marks = [Vector3.INF, Vector3.INF]
		for effect: Variant in nodes[i].values():
			if effect is GPUParticles3D:
				effect.emitting = false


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
	elif what == NOTIFICATION_WM_GO_BACK_REQUEST:
		_go_back()


func _go_back() -> void:
	if mode == Mode.MENU:
		get_tree().quit()
	elif mode == Mode.RACE and not paused and not race.has_finished(0): # A swipe from the edge, where the thumbs are, must not end a race.
		_pause(true)
	else:
		_press("MENU")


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
	node.custom_aabb = AABB(Vector3(-50, -10, -50), Vector3(2550, 60, 700)) # Both maps.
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
	if mode == Mode.RACE:
		var waiting := not race.has_started()
		race.tick(delta)
		if not race.has_started():
			return
		if waiting:
			_warm_up(false)
	elif mode != Mode.DRIVE:
		return
	for i in cars.size():
		var car := cars[i]
		previous[i] = Vector4(car.x, car.height, car.z, car.heading)
		var steer: float
		var boost: bool
		if mode == Mode.DRIVE or i == 0 and touched and not race.has_finished(0):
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
			if effect == "confetti" and (i > 0 or mode == Mode.DRIVE):
				continue
			if effect and not nodes[i][effect].emitting: # A long scrape reports a hit at every step.
				nodes[i][effect].restart()
	if mode == Mode.DRIVE:
		return
	Driving.touch(cars, track)
	if CarState.Event.LAP in cars[0].events and not race.has_finished(0):
		if touched:
			best = minf(best, race.lap_time(0))
	race.close_laps(cars, track)
	var place := race.order(cars, track).find(0)
	place_age = 0.0 if place == shown_place else place_age + delta
	if place_age > PLACE_DELAY:
		shown_place = place


# ---------- Touch: steering at the bottom, nitro above it, on both sides ----------

## True when the player steers.
func _is_driving() -> bool:
	return mode == Mode.DRIVE or mode == Mode.RACE and not paused and not race.has_finished(0)


## Stuck in free play, or also off the route in a race.
func _needs_way_back() -> bool:
	return cars[0].rest_time > Driving.STUCK_TIME if mode == Mode.DRIVE else Driving.needs_respawn(cars[0])


func _zone(at: Vector2) -> String:
	var size := hud.size
	if not _is_driving() or at.y < size.y * 0.2:
		return ""
	var side := "L" if at.x < size.x * 0.4 else "R" if at.x > size.x * 0.6 else ""
	if side == "":
		return ""
	return side if at.y > size.y * 0.68 else "N" + side


## What can be tapped now, and where.
func _buttons() -> Dictionary[String, Rect2]:
	var middle := hud.size / 2.0
	var end := hud.size
	if loading:
		return {}
	if mode == Mode.MENU:
		return {
			"SINGLE RACE": Rect2(64, middle.y - 176, 340, 76), "TIME TRIAL": Rect2(64, middle.y - 84, 340, 76),
			"FREE PLAY": Rect2(64, middle.y + 8, 340, 76), "GARAGE": Rect2(64, middle.y + 100, 340, 76),
			"LANGUAGE": Rect2(end.x - 64 - 72 * TranslationServer.get_loaded_locales().size(), 20, 72 * TranslationServer.get_loaded_locales().size(), 56),
		}
	if mode == Mode.GARAGE:
		return {
			"MENU": Rect2(64, 20, 180, 56), "PREVIOUS": Rect2(64, middle.y - 48, 72, 96), "NEXT": Rect2(end.x - 136, middle.y - 48, 72, 96),
			"USE": Rect2(end.x - 344, end.y - 132, 280, 92),
		}
	if paused:
		return { "RESUME": Rect2(middle.x - 130, middle.y - 30, 260, 64), "RESTART": Rect2(middle.x - 130, middle.y + 50, 260, 64), "MENU": Rect2(middle.x - 130, middle.y + 130, 260, 64) }
	if mode == Mode.RACE and race.has_finished(0):
		return { "MENU": Rect2(middle.x - 270, end.y - 92, 260, 64), "RACE AGAIN": Rect2(middle.x + 10, end.y - 92, 260, 64) }
	var buttons: Dictionary[String, Rect2] = { "PAUSE": Rect2(end.x - 128, 20, 64, 64) }
	if mode == Mode.DRIVE:
		buttons = { "MENU": Rect2(64, 20, 140, 56), "YARD": Rect2(216, 20, 330, 56) }
	if _needs_way_back():
		buttons["WAY BACK"] = Rect2(middle.x - 150, 88, 300, 56)
	return buttons


func _press(button: String) -> void:
	match button:
		"PAUSE": _pause(true)
		"RESUME": _pause(false)
		"RESTART", "RACE AGAIN": _start_race(cars.size() == 1)
		"WAY BACK" when mode == Mode.RACE: Driving.respawn(cars[0], track)
		"SINGLE RACE": _start_race()
		"TIME TRIAL": _start_race(true)
		"FREE PLAY": _start_drive()
		"YARD", "WAY BACK": _park_in_yard()
		"GARAGE": mode = Mode.GARAGE
		"PREVIOUS": _show_car(shown_model - 1, -1)
		"NEXT": _show_car(shown_model + 1, 1)
		"USE":
			_use(shown_model)
			_save_settings()
		"LANGUAGE":
			var known := TranslationServer.get_loaded_locales()
			language = known[(known.find(TranslationServer.get_locale()) + 1) % known.size()]
			TranslationServer.set_locale(language)
			_save_settings()
		"MENU":
			if mode == Mode.RACE:
				_enter(training)
				yard = randi() % TrainingGround.STARTS.size()
				_park_in_yard()
			elif mode == Mode.DRIVE:
				_stop_car()
			else:
				_use(my_model) # Puts back the car that was only looked at.
			_open_menu()
	if button != "WAY BACK": # A finger that steers goes on steering.
		touches.clear()
		want_boost = false


func _pressed(zone: String) -> bool:
	return zone in touches.values()


func _input(event: InputEvent) -> void:
	if event is InputEventKey and not event.echo:
		_key(event.keycode, event.pressed)
	elif event is InputEventScreenTouch and not event.pressed:
		touches.erase(event.index)
		var way: float = event.position.x - swipe_from.get(event.index, event.position).x
		swipe_from.erase(event.index)
		if mode == Mode.GARAGE and absf(way) > SWIPE:
			_press("PREVIOUS" if way > 0.0 else "NEXT")
	elif event is InputEventScreenTouch or event is InputEventScreenDrag:
		if event is InputEventScreenTouch:
			var buttons := _buttons()
			for button in buttons:
				if buttons[button].grow(10).has_point(event.position):
					_press(button)
					return
			swipe_from[event.index] = event.position
		elif mode == Mode.MENU:
			menu_turn -= event.relative.x * 0.006
		var zone := _zone(event.position)
		if zone == "":
			touches.erase(event.index)
			return
		touched = true
		if zone.begins_with("N") and not str(touches.get(event.index, "")).begins_with("N"):
			want_boost = true
		touches[event.index] = zone


## The same controls on a computer: arrows or A and D, space for nitro, R way back, P pause,
## Escape as the Android back button, Enter for the big button on the screen.
func _key(key: Key, down: bool) -> void:
	var side: String = { KEY_LEFT: "L", KEY_A: "L", KEY_RIGHT: "R", KEY_D: "R" }.get(key, "")
	if not down:
		touches.erase(key)
	elif key == KEY_ESCAPE:
		_go_back()
	elif side != "" and _is_driving():
		touched = true
		touches[key] = side
	elif key == KEY_SPACE and _is_driving():
		touched = true
		want_boost = true
	else:
		var buttons := _buttons()
		for button: String in { KEY_LEFT: ["PREVIOUS"], KEY_RIGHT: ["NEXT"], KEY_R: ["WAY BACK"], KEY_P: ["PAUSE", "RESUME"], KEY_ENTER: ["RESUME", "RACE AGAIN", "SINGLE RACE", "USE"] }.get(key, []):
			if buttons.has(button):
				_press(button)
				return


# ---------- Drawing ----------

func _process(delta: float) -> void:
	clock += delta
	var f := Engine.get_physics_interpolation_fraction()
	var rolled := slide
	slide *= exp(-7.0 * delta)
	rolled = slide - rolled
	for i in cars.size():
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
		if i == 0 and mode == Mode.GARAGE:
			root.position += root.basis.z.normalized() * slide
			for hub: Node3D in node.wheels:
				hub.rotation.x += rolled / node.radius
		if mode != Mode.DRIVE and not (mode == Mode.RACE and race.has_started()):
			continue
		node.smoke.emitting = drifting
		var crowd := 0.0 # Cars close by: their smoke adds up, so each puff lives shorter.
		for other in cars:
			crowd += clampf(1.5 - Vector2(other.x - car.x, other.z - car.z).length() / 20.0, 0.0, 1.0)
		node.smoke.speed_scale = minf(1.0 + 0.4 * (crowd - 1.0), 2.2) # The car itself counts as 1.
		node.smoke.amount_ratio = 1.0 / node.smoke.speed_scale
		node.jet.emitting = car.boost_left > 0.0
		node.flame.emitting = car.boost_left > 0.0
		node.dirt.emitting = (car.off_road or car.on_dirt) and not car.in_air and car.speed() > 10.0
		_mark(node, drifting)
	skid_material.set_shader_parameter("now", _skid_time())
	var me := cars[0]
	var on_menu := mode == Mode.MENU or mode == Mode.GARAGE
	var target: Vector3 = Vector3(me.x, me.height + 0.7, me.z) if on_menu else nodes[0].root.position + Vector3(me.vx, 0, me.vz) * LOOK_AHEAD
	focus = focus.lerp(target, 1.0 - exp(-5.0 * delta))
	var wanted := DRIVING_VIEW
	if on_menu:
		if swipe_from.is_empty(): # No finger on the screen.
			_turn_menu(delta)
		wanted = Vector4(menu_turn, MENU_VIEW.y, MENU_VIEW.z, MENU_VIEW.w if mode == Mode.MENU else 0.0)
	else:
		view.x = wrapf(view.x, -PI, PI) # The short way back after turns with a finger.
	view = view.lerp(wanted, 1.0 - exp(-(8.0 if on_menu and view.z < 15.0 else 3.0) * delta))
	camera.position = focus + Basis.from_euler(Vector3(-view.y, view.x, 0)) * Vector3(0, 0, view.z)
	camera.position.y = maxf(camera.position.y, track.terrain(camera.position.x, camera.position.z) + 0.8)
	camera.look_at(focus)
	camera.h_offset = view.w
	leaves.position = focus + Vector3(0, 16, 0)
