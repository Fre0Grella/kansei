extends Node3D
## The game on the screen: menu, garage, choice of track, career, free play and race, with input, cars and camera.
## The valley is in world.gd, the training ground in places/training.gd, what is drawn over them in hud.gd. Design: docs/design/menu.md
## In a race the player car drives itself until the screen is touched, and again after the finish.

enum Mode { MENU, GARAGE, TRACKS, CAREER, DRIVE, RACE }

const World := preload("res://sandbox/world.gd")
const TrainingWorld := preload("res://sandbox/places/training.gd")
const SkyView := preload("res://sandbox/sky.gd")
const CarModel := preload("res://sandbox/car_model.gd")
const GhostModel := preload("res://sandbox/ghost_model.gd")
const TyreMarks := preload("res://sandbox/tyre_marks.gd")
const ViewCamera := preload("res://sandbox/view_camera.gd")
const Controls := preload("res://sandbox/controls.gd")
const Hud := preload("res://sandbox/hud.gd")

const CARS := 8
const CAREER_RACES := 5
const CAREER_PLACES := 3 # The first ones open the next race.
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
var yard := randi() % TrainingGround.STARTS.size() # Where the car waits; another one after every race.
var settings_path := "user://settings.cfg"
var language := "" # Empty until the player chooses one.
var race: Race # Only during a race.
var event := "" # What was chosen in the menu: SINGLE RACE, TIME TRIAL or CAREER.
var career_race := 1
var career_won := 0 # Races won in a row; the next one is open too.
var ghost: Ghost # The best time trial with this car, empty until there is one.
var ghost_model: GhostModel # Only in a time trial with a ghost.
var recording: Ghost
var paused := false
var shown_place := 0
var place_age := 0.0 # Seconds since the real place differs from the shown one.
var cars: Array[CarState] = []
var previous: Array[Vector4] = [] # x, height, z, heading one step ago
var models: Array[CarModel] = []
var sky := SkyView.new()
var tyre_marks := TyreMarks.new()
var camera := ViewCamera.new()
var controls := Controls.new()
var hud := Hud.new()
var best := INF # Lap of the player with this car, over all races. Laps of the autopilot do not count.


func _ready() -> void:
	add_child(sky)
	add_child(training)
	add_child(tyre_marks)
	for i in CARS:
		tunings.append(Cars.tuning(Cars.LIST[i % Cars.LIST.size()]))
		models.append(CarModel.new(Cars.LIST[i % Cars.LIST.size()], CarModel.PAINTS[i]))
		add_child(models[i])
	_load_settings()
	_park_in_yard()
	_open_menu()
	add_child(camera)
	controls.game = self
	add_child(controls)
	var layer := CanvasLayer.new()
	add_child(layer)
	hud.set_anchors_preset(Control.PRESET_FULL_RECT)
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.game = self
	layer.add_child(hud)


# ---------- Settings ----------

func _load_settings() -> void:
	var file := ConfigFile.new()
	file.load(settings_path) # Empty at the first launch.
	language = file.get_value("player", "language", "")
	var known := TranslationServer.get_loaded_locales()
	var phone := OS.get_locale_language()
	TranslationServer.set_locale(language if language in known else phone if phone in known else "en")
	var car: String = file.get_value("player", "car", "")
	career_won = file.get_value("career", "valley", 0)
	_use(maxi(0, Cars.LIST.find_custom(func(c: Dictionary) -> bool: return c.model == car)))


func _save_settings() -> void:
	var file := ConfigFile.new()
	file.set_value("player", "language", language)
	file.set_value("player", "car", Cars.LIST[my_model].model)
	file.set_value("career", "valley", career_won)
	file.save(settings_path)


## One file for each car.
func _ghost_path() -> String:
	return "%s_valley_%s.ghost" % [settings_path.get_basename(), Cars.LIST[my_model].model]


func _load_ghost() -> void:
	ghost = Ghost.new()
	var file := FileAccess.open(_ghost_path(), FileAccess.READ)
	var saved: Variant = file.get_var() if file else null
	if saved is Dictionary and saved.get("time") is float and saved.get("poses") is PackedVector4Array and saved.poses: # Not cut short.
		ghost.time = saved.time
		ghost.poses = saved.poses


func _save_ghost() -> void:
	var file := FileAccess.open(_ghost_path(), FileAccess.WRITE)
	if file:
		file.store_var({ "time": recording.time, "poses": recording.poses })


# ---------- Menu, garage and free play ----------

func _open_menu() -> void:
	mode = Mode.MENU
	race = null
	_call_ghost(false)
	_pause(false)
	cars.resize(1)
	_stop_effects()
	models[0].warm_up(true)
	camera.face(cars[0], track)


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
	models[0].stop_marks()
	camera.focus = Vector3(car.x, car.height, car.z)


func _enter(place: World) -> void:
	world = place
	track = place.track


func _start_drive() -> void:
	mode = Mode.DRIVE
	models[0].warm_up(false)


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


## Another car drives into the garage as the present one leaves: forwards for the next, backwards for the one before.
func _show_car(model: int, way := 0) -> void:
	shown_model = posmod(model, Cars.LIST.size())
	var old := models[0]
	models[0] = CarModel.new(Cars.LIST[shown_model], CarModel.PAINTS[0])
	add_child(models[0])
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

## Against seven bots, or alone against the clock and the ghost.
func _start_race() -> void:
	var alone := event == "TIME TRIAL"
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
	_call_ghost(alone)
	shown_place = race.order(cars, track).find(0)
	place_age = 0.0
	models[0].warm_up(true)
	camera.focus = Vector3(cars[0].x, cars[0].height, cars[0].z)
	controls.release()
	controls.touched = false
	_pause(false)


## Before each time trial. Anywhere else it only sends the last one away.
func _call_ghost(on: bool) -> void:
	if ghost_model:
		ghost_model.queue_free()
		ghost_model = null
	if not on:
		return
	recording = Ghost.new()
	_load_ghost()
	if ghost.poses:
		ghost_model = GhostModel.new(Cars.LIST[my_model])
		add_child(ghost_model)


## Keeps the best time trial and the way through the career. Drives of the autopilot do not count.
func _keep_result() -> void:
	if not controls.touched:
		return
	if event == "TIME TRIAL" and race.finishes[0] < ghost.time:
		recording.time = race.finishes[0]
		_save_ghost()
	elif event == "CAREER" and career_race > career_won and race.order(cars, track).find(0) < CAREER_PLACES:
		career_won = career_race
		_save_settings()


## Ends what the drive before left on, and hides the cars that do not take part.
func _stop_effects() -> void:
	for i in CARS:
		models[i].visible = i < cars.size()
		models[i].stop()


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


# ---------- Simulation ----------

func _physics_process(delta: float) -> void:
	if mode == Mode.RACE:
		var waiting := not race.has_started()
		race.tick(delta)
		if not race.has_started():
			return
		if waiting:
			models[0].warm_up(false)
	elif mode != Mode.DRIVE:
		return
	for i in cars.size():
		var car := cars[i]
		previous[i] = Vector4(car.x, car.height, car.z, car.heading)
		var wish: Vector2 # Steering, nitro.
		if mode == Mode.DRIVE or i == 0 and controls.touched and not race.has_finished(0):
			wish = Vector2(controls.steering(), float(controls.take_boost()))
		else:
			wish = Bot.follow(car, track, i)
			if Driving.needs_respawn(car):
				Driving.respawn(car, track)
		Driving.step(car, wish.x, wish.y > 0.0, track, tunings[i])
		if CarState.Event.HIT in car.events:
			models[i].burst(models[i].sparks)
		if CarState.Event.LAND in car.events:
			models[i].burst(models[i].landing)
		if CarState.Event.LAP in car.events and i == 0 and mode == Mode.RACE:
			models[i].burst(models[i].confetti)
	if mode == Mode.DRIVE:
		return
	Driving.touch(cars, track)
	if CarState.Event.LAP in cars[0].events and not race.has_finished(0):
		if controls.touched:
			best = minf(best, race.lap_time(0))
	var racing := not race.has_finished(0)
	race.close_laps(cars, track)
	if event == "TIME TRIAL" and racing:
		recording.record(race.time, Vector4(cars[0].x, cars[0].height, cars[0].z, cars[0].heading))
	if racing and race.has_finished(0):
		_keep_result()
	var place := race.order(cars, track).find(0)
	place_age = 0.0 if place == shown_place else place_age + delta
	if place_age > PLACE_DELAY:
		shown_place = place


# ---------- Buttons ----------

func _press(button: String) -> void:
	match button:
		"PAUSE": _pause(true)
		"RESUME": _pause(false)
		"RESTART", "RACE AGAIN": _start_race()
		"WAY BACK" when mode == Mode.RACE: Driving.respawn(cars[0], track)
		"SINGLE RACE", "TIME TRIAL", "CAREER":
			event = button
			mode = Mode.TRACKS
		"VALLEY" when event == "CAREER": mode = Mode.CAREER
		"VALLEY": _start_race()
		"NEXT RACE":
			career_race += 1
			_start_race()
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
		_ when button.is_valid_int(): # On the career page.
			career_race = button.to_int()
			_start_race()
	if button != "WAY BACK": # A finger that steers goes on steering.
		controls.release()


# ---------- Drawing ----------

func _process(delta: float) -> void:
	var f := Engine.get_physics_interpolation_fraction()
	var rolled := slide
	slide *= exp(-7.0 * delta)
	for i in cars.size():
		var car := cars[i]
		models[i].pose(car, previous[i].lerp(Vector4(car.x, car.height, car.z, car.heading), f), delta)
		if mode == Mode.DRIVE or mode == Mode.RACE and race.has_started():
			models[i].drive(car, cars, tyre_marks)
	if mode == Mode.GARAGE:
		models[0].position += models[0].basis.z.normalized() * slide
		models[0].roll(slide - rolled)
	if ghost_model:
		ghost_model.haunt(ghost, race.time, models[0].position)
	if mode != Mode.DRIVE and mode != Mode.RACE:
		if controls.swipe_from.is_empty(): # No finger on the screen.
			camera.go_round(cars[0], track, delta)
		camera.show_off(cars[0], mode == Mode.MENU, track, delta)
	else:
		camera.follow(cars[0], models[0].position, track, delta)
	sky.leaves.position = camera.focus + Vector3(0, 16, 0)
