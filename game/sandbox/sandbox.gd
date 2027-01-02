extends Node3D
## The game on the screen: menu, garage, choice of track, career, free play, race and multiplayer, with input, cars and camera.
## The tracks are in TRACKS, the training ground in places/training.gd, what is drawn over them in hud.gd. Design: docs/design/menu.md
## In a race the player car drives itself only after the finish.

enum Mode { MENU, GARAGE, TRACKS, CAREER, DRIVE, RACE, GAMES, LOBBY }

const World := preload("res://sandbox/world.gd")
const Desert := preload("res://sandbox/places/desert.gd")
const TrainingWorld := preload("res://sandbox/places/training.gd")
const SkyView := preload("res://sandbox/sky.gd")
const CarModel := preload("res://sandbox/car_model.gd")
const GhostModel := preload("res://sandbox/ghost_model.gd")
const TyreMarks := preload("res://sandbox/tyre_marks.gd")
const ViewCamera := preload("res://sandbox/view_camera.gd")
const Controls := preload("res://sandbox/controls.gd")
const Hud := preload("res://sandbox/hud.gd")
const Network := preload("res://sandbox/network.gd")
const Rival := preload("res://sandbox/rival.gd")

## Where to race. The key is the name in texts.csv, and in small letters in the settings and the files of the ghosts.
const TRACKS: Dictionary[String, Dictionary] = {
	"VALLEY": { "world": World, "picture": preload("res://assets/valley.jpg"), "sandy": false },
	"DESERT": { "world": Desert, "picture": preload("res://assets/desert.jpg"), "sandy": true },
}
const CARS := 8
const CAREER_RACES := 5
const CAREER_PLACES := 3 # The first ones open the next race.
const TELL_EVERY := 4 # Steps between two messages to the other phones: 30 a second.
const PLACE_DELAY := 0.5 # Seconds a new place must last before it shows, so that a close race does not flicker.

var training := TrainingWorld.new() # The menu is here too.
var circuit: World # Built for its first race: it takes much longer. Only one at a time, they share the same ground.
var coming: World # The next circuit, while `builder` makes it.
var builder := Thread.new()
var loading := false
var world: World = training # The one with the player.
var track := world.track
var tunings: Array[Tuning] = []
var slots: Array[Vector2i] = [] # Car and paint of each one in the race, the player first.
var my_model := 0
var my_paints: Array[int] = [] # One for each car.
var shown_model := 0 # In the garage.
var slide := 0.0 # Metres from the pose of the car that enters the garage.
var mode := Mode.MENU
var autopilot := false # For the tests: the player's car drives itself and nothing it does is kept.
var yard := randi() % TrainingGround.STARTS.size() # Where the car waits; another one after every race.
var settings_path := "user://settings.cfg"
var language := "" # Empty until the player chooses one.
var race: Race # Only during a race.
var chosen := "VALLEY" # Of TRACKS.
var event := "" # What was chosen in the menu: SINGLE RACE, TIME TRIAL, CAREER or MULTIPLAYER.
var career_race := 1
var career_won: Dictionary[String, int] = {} # Races won in a row on each track; the next one is open too.
var ghost: Ghost # The player's best time trial on this track with any car, empty until there is one.
var ghost_model: GhostModel # Only in a time trial with a ghost.
var recording: Ghost
var network := Network.new()
var rivals: Array[Rival] = [] # Who drives each car, only in multiplayer. Null after they left.
var notice := "" # Why a game with others ended.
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
var best: Dictionary[String, float] = {} # Lap of the player with this car on each track, over all races.


func _ready() -> void:
	add_child(sky)
	training.build()
	add_child(training)
	add_child(tyre_marks)
	for i in CARS:
		var slot := Vector2i(i % Cars.LIST.size(), i)
		slots.append(slot)
		tunings.append(Cars.tuning(Cars.LIST[slot.x]))
		models.append(_build(slot))
	_load_settings()
	network.started.connect(_start_shared_race)
	network.heard.connect(_hear)
	network.left.connect(_say_goodbye)
	network.closed.connect(_lose_game)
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
	for place in TRACKS:
		career_won[place] = file.get_value("career", place.to_lower(), 0)
	my_paints.assign(Cars.LIST.map(func(c: Dictionary) -> int: return clampi(file.get_value("paint", c.model, 0), 0, CarModel.PAINTS.size() - 1)))
	_use(maxi(0, Cars.LIST.find_custom(func(c: Dictionary) -> bool: return c.model == car)))
	models[0].paint(CarModel.PAINTS[my_paints[my_model]])


func _save_settings() -> void:
	var file := ConfigFile.new()
	file.set_value("player", "language", language)
	file.set_value("player", "car", Cars.LIST[my_model].model)
	for place in TRACKS:
		file.set_value("career", place.to_lower(), career_won[place])
	for n in Cars.LIST.size():
		file.set_value("paint", Cars.LIST[n].model, my_paints[n])
	file.save(settings_path)


## One file for each track and car.
func _ghost_path(car: int) -> String:
	return "%s_%s_%s.ghost" % [settings_path.get_basename(), chosen.to_lower(), Cars.LIST[car].model]


## The fastest of all cars.
func _load_ghost() -> void:
	ghost = Ghost.new()
	for car in Cars.LIST.size():
		var file := FileAccess.open(_ghost_path(car), FileAccess.READ)
		var saved: Variant = file.get_var() if file else null
		if saved is Dictionary and saved.get("time") is float and saved.get("poses") is PackedVector4Array and saved.poses and saved.time < ghost.time: # Not cut short.
			ghost.car = car
			ghost.time = saved.time
			ghost.poses = saved.poses
			ghost.laps = saved.get("laps", PackedFloat64Array()) # Files of older versions have neither laps nor boosts.
			ghost.boosts = saved.get("boosts", PackedByteArray())


func _save_ghost() -> void:
	var file := FileAccess.open(_ghost_path(my_model), FileAccess.WRITE)
	if file:
		file.store_var({ "time": recording.time, "poses": recording.poses, "laps": recording.laps, "boosts": recording.boosts })


# ---------- Menu, garage and free play ----------

func _open_menu() -> void:
	mode = Mode.MENU
	race = null
	rivals.clear()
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
	previous.assign([car.pose()])
	models[0].stop_marks()
	camera.focus = Vector3(car.x, car.height, car.z)


func _enter(place: World, sandy := false) -> void:
	world = place
	track = place.track
	sky.change(sandy)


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
	previous[0] = car.pose()


## Another car drives into the garage as the present one leaves: forwards for the next, backwards for the one before.
func _show_car(model: int, way := 0) -> void:
	shown_model = posmod(model, Cars.LIST.size())
	var old := models[0]
	models[0] = _build(Vector2i(shown_model, my_paints[shown_model]))
	slide = -14.0 * way
	if way == 0:
		old.queue_free()
		return
	var leave := create_tween()
	leave.tween_property(old, "position", old.position + old.basis.z.normalized() * 16.0 * way, 0.35).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	leave.tween_callback(old.queue_free)


## Makes it the player's car; the best times start again.
func _use(model: int) -> void:
	if model != my_model:
		best.clear()
	my_model = model
	tunings[0] = Cars.tuning(Cars.LIST[model])
	if shown_model != model:
		_show_car(model)


## Of the car shown in the garage.
func _paint(color: int) -> void:
	my_paints[shown_model] = color
	models[0].paint(CarModel.PAINTS[color])
	_save_settings()


# ---------- Cars ----------

func _build(slot: Vector2i) -> CarModel:
	var model := CarModel.new(Cars.LIST[slot.x], CarModel.PAINTS[slot.y])
	add_child(model)
	return model


func _my_slot() -> Vector2i:
	return Vector2i(my_model, my_paints[my_model])


## Gives a place in the race, not the player's, to a car.
func _fill(i: int, slot: Vector2i) -> void:
	if slots[i] == slot:
		return
	slots[i] = slot
	tunings[i] = Cars.tuning(Cars.LIST[slot.x])
	models[i].queue_free()
	models[i] = _build(slot)


func _load_circuit() -> void:
	if circuit and circuit.get_script() == TRACKS[chosen].world:
		return
	loading = true
	if circuit:
		circuit.free() # First, or a phone would hold both.
	builder.start(_build_circuit.bind(TRACKS[chosen].world))
	while builder.is_alive():
		await get_tree().process_frame
	circuit = builder.wait_to_finish()
	add_child(circuit)
	await hud.cover()
	coming = null
	loading = false


## In a thread, so that the loading screen keeps moving.
func _build_circuit(script: GDScript) -> World:
	var place: World = script.new()
	set_deferred("coming", place) # From here on the loading screen knows the track.
	place.build()
	return place


## Against seven bots, or alone against the clock and the ghost.
func _start_race() -> void:
	if event == "MULTIPLAYER":
		network.start()
		return
	await _load_circuit()
	for i in range(1, CARS): # The bot with the player's paint takes the one the player left.
		_fill(i, Vector2i(i % Cars.LIST.size(), 0 if i == my_paints[my_model] else i))
	rivals.clear()
	_line_up(1 if event == "TIME TRIAL" else CARS)


## The host said go. On every phone its own player is the first car.
func _start_shared_race(ids: Array[int]) -> void:
	var others := ids.filter(func(id: int) -> bool: return id != network.me())
	rivals.assign(([network.me()] + others).map(func(id: int) -> Rival: return Rival.new(id)))
	for i in range(1, rivals.size()):
		_fill(i, network.players[rivals[i].id])
	var grid: Array[int] = []
	grid.assign(rivals.map(func(rival: Rival) -> int: return ids.find(rival.id)))
	_line_up(rivals.size(), grid)


func _line_up(count: int, grid: Array[int] = []) -> void:
	mode = Mode.RACE
	_enter(circuit, TRACKS[chosen].sandy)
	slots[0] = _my_slot()
	cars.assign(tunings.slice(0, count).map(func(tuning: Tuning) -> CarState: return CarState.new(track, tuning)))
	race = Race.new(cars, track, grid)
	previous.assign(cars.map(func(car: CarState) -> Vector4: return car.pose()))
	_stop_effects()
	_call_ghost(event == "TIME TRIAL")
	shown_place = race.order(cars, track).find(0)
	place_age = 0.0
	models[0].warm_up(true)
	camera.focus = Vector3(cars[0].x, cars[0].height, cars[0].z)
	controls.release()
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
		ghost_model = GhostModel.new(Cars.LIST[ghost.car])
		add_child(ghost_model)


## Keeps the best time trial and the way through the career.
func _keep_result() -> void:
	if autopilot:
		return
	if event == "TIME TRIAL" and race.finishes[0] < ghost.time:
		recording.time = race.finishes[0]
		_save_ghost()
	elif event == "CAREER" and career_race > career_won[chosen] and race.order(cars, track).find(0) < CAREER_PLACES:
		career_won[chosen] = career_race
		_save_settings()


## Ends what the drive before left on, and hides the cars that do not take part.
func _stop_effects() -> void:
	for i in CARS:
		models[i].visible = i < cars.size()
		models[i].stop()


func _pause(on: bool) -> void:
	paused = on
	if on and rivals.is_empty():
		previous.assign(cars.map(func(car: CarState) -> Vector4: return car.pose())) # Or they shake between two steps.
	Engine.time_scale = 0.0 if on and rivals.is_empty() else 1.0 # Holds the particles and the water. The others do not wait.


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED and race and not race.has_finished(0): # A call, or another app.
		_pause(true)
	elif what == NOTIFICATION_WM_GO_BACK_REQUEST:
		_go_back()
	elif what == NOTIFICATION_EXIT_TREE and builder.is_started():
		while builder.is_alive(): # It may itself wait for the renderer, which runs here.
			RenderingServer.force_sync()
		builder.wait_to_finish().free()


func _go_back() -> void:
	if loading:
		return
	if mode == Mode.MENU:
		get_tree().quit()
	elif mode == Mode.RACE and not paused and not race.has_finished(0): # A swipe from the edge, where the thumbs are, must not end a race.
		_pause(true)
	else:
		_press("MENU")


# ---------- Simulation ----------

func _physics_process(delta: float) -> void:
	var waiting := race != null and not race.has_started()
	network.poll()
	if paused and rivals.is_empty(): # Godot goes on with the steps, of no time.
		return
	if mode == Mode.RACE:
		race.tick(delta)
		if rivals and Engine.get_physics_frames() % TELL_EVERY == 0:
			network.tell(Rival.write(race, controls.steering(), cars[0]))
		if not race.has_started():
			return
		if waiting:
			models[0].warm_up(false)
	elif mode != Mode.DRIVE:
		return
	for i in cars.size():
		var car := cars[i]
		previous[i] = car.pose()
		var wish: Vector2 # Steering, nitro.
		if mode == Mode.DRIVE or i == 0 and not autopilot and not race.has_finished(0):
			wish = Vector2(controls.steering(), float(controls.take_boost()))
		elif i > 0 and rivals and rivals[i]:
			wish = Vector2(rivals[i].steer, 0.0)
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
		if not autopilot:
			best[chosen] = minf(best.get(chosen, INF), race.lap_time(0))
	var racing := not race.has_finished(0)
	race.close_laps(cars.slice(0, 1) if rivals else cars, track) # The other phones count their own.
	if event == "TIME TRIAL" and racing:
		recording.record(race.time, cars[0].pose(), cars[0].boost_left > 0.0)
		if CarState.Event.LAP in cars[0].events:
			recording.laps.append(race.time)
	if racing and race.has_finished(0):
		_keep_result()
	var place := race.order(cars, track).find(0)
	place_age = 0.0 if place == shown_place else place_age + delta
	if place_age > PLACE_DELAY:
		shown_place = place


# ---------- Other phones ----------

## Races with others are in the valley. It is built before anyone meets, so that a race starts on all phones at once.
func _open_games() -> void:
	mode = Mode.GAMES
	event = "MULTIPLAYER"
	chosen = "VALLEY"
	await _load_circuit()
	if mode == Mode.GAMES:
		network.look_for_games()


func _enter_lobby(open: bool) -> void:
	notice = "" if open else "NO GAME"
	if open:
		mode = Mode.LOBBY
	else:
		network.look_for_games()


func _hear(id: int, state: PackedFloat64Array) -> void:
	var i := rivals.find_custom(func(rival: Rival) -> bool: return rival != null and rival.id == id)
	if i < 1 or not Rival.is_state(state):
		return
	if id == Network.HOST:
		race.agree(state[0] + network.delay())
	var before := cars[i].pose()
	rivals[i].hear(state, i, race, cars[i], track, tunings[i])
	previous[i] += cars[i].pose() - before


## After the finish the car goes on by itself, like all the others; before it, it leaves the race.
func _say_goodbye(id: int) -> void:
	var i := rivals.find_custom(func(rival: Rival) -> bool: return rival != null and rival.id == id)
	if i < 1:
		return
	if race.has_finished(i):
		rivals[i] = null
		return
	race.withdraw(i)
	models[i].visible = false
	models[i].stop()
	for list: Array in [cars, previous, rivals]:
		list.remove_at(i)
	for list: Array in [models, tunings, slots]: # The place stays, at the end.
		list.append(list.pop_at(i))


func _lose_game() -> void:
	_press("MENU")
	notice = "GAME CLOSED"
	_open_games()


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
		"NEXT RACE":
			career_race += 1
			_start_race()
		"MULTIPLAYER": _open_games()
		"CREATE GAME": _enter_lobby(network.create(_my_slot()))
		"START RACE": network.start()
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
			network.leave()
			notice = ""
			_open_menu()
		_ when button.begins_with("PAINT "): _paint(button.to_int())
		_ when button.begins_with("GAME "): _enter_lobby(network.join(network.games[button.to_int()].address, _my_slot()))
		_ when button in TRACKS:
			chosen = button
			if event == "CAREER":
				mode = Mode.CAREER
			else:
				_start_race()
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
		var at := previous[i].lerp(car.pose(), f)
		if rivals and rivals[i]:
			at += rivals[i].fade(delta)
		models[i].pose(car, at, delta)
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
	sky.position = camera.focus + Vector3(0, 16, 0)
