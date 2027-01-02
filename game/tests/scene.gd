extends SceneTree
## A whole race of eight bots in the real scene, with every prop solid, then a restart, the menu,
## the garage and free play. With "desert" the race is there, and then what each track keeps for itself.
## Run: godot --headless --fixed-fps 30 --path game -s tests/scene.gd [-- desert]

var _failures := 0
const SETTINGS := "user://test_settings.cfg" # Not those of the player.

var _desert := "desert" in OS.get_cmdline_user_args()
var _steps := 0
var _restarted_at := 0
var _start := Vector2.ZERO # Of the free play.
var _game: Node3D


func _init() -> void:
	_game = load("res://sandbox/sandbox.tscn").instantiate()
	DirAccess.remove_absolute(SETTINGS)
	_game.settings_path = SETTINGS
	_game.autopilot = true
	root.add_child(_game)


func _check(ok: bool, message: String) -> void:
	if not ok:
		_failures += 1
		printerr("FAIL: " + message)


func _physics_process(_delta: float) -> bool:
	if _game.cars.is_empty() or _game.loading: # The steps of the race count.
		return false
	_steps += 1
	if _steps == 1:
		_check(_game.mode == _game.Mode.MENU and _game.track is TrainingGround and _game.circuit == null, "every launch should open the menu, on the training ground")
		_game._press("SINGLE RACE")
		_check(_game.mode == _game.Mode.TRACKS and "VALLEY" in _game.controls.buttons() and "DESERT" in _game.controls.buttons(), "a race should start from the choice of track")
		_game.controls._key(KEY_RIGHT, true)
		_check(_game.chosen == "DESERT", "an arrow should choose the next track")
		if not _desert:
			_game.controls._key(KEY_RIGHT, true)
		_game.controls._key(KEY_ENTER, true)
		_check(_game.loading and _game.controls.buttons().is_empty(), "the first race should say that it is loading")
	if _game.race == null and _restarted_at == 0:
		return false
	if _restarted_at == 0:
		var times: Array[float] = _game.race.finishes
		if times.max() == INF and _steps < 120 * 170:
			return false
		_check((_game.track is DesertTrack) == _desert, "the race should be on the chosen track")
		print("Finish times: ", times.map(func(t: float) -> float: return snappedf(t, 0.01)))
		_check(times.max() < times.min() * 1.09, "no bot should need over 9% longer than another")
		_check(_game.best.is_empty(), "laps of the autopilot should not be the player's best")
		_check(_game.hud._clock(59.996) == "1:00.00" and _game.hud._clock(35.2) == "0:35.20", "times should round to whole minutes")
		_restarted_at = _steps
		if _desert:
			_test_finish_gap()
			_test_own_progress()
		else:
			_game._start_race()
	elif _desert:
		return false # _test_own_progress() goes on by itself.
	elif _steps == _restarted_at + 60:
		for i in range(1, _game.CARS): # The player's own effects are warming up, unseen.
			for effect: String in ["smoke", "flame", "jet", "dirt"]:
				_check(not _game.models[i][effect].emitting, "a car on the grid should not make " + effect)
		_check(_game.shown_place == _game.CARS - 1, "the player should start last again")
		_game.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
		_check(_game.paused, "back should pause a race, not close the game")
		_game.race.time = 1.0
		var driven: float = _game.cars[1].time
		_game._physics_process(0.0)
		_check(_game.cars[1].time == driven, "no car should drive in a pause")
		_test_texts()
		_back()
		_check(_game.mode == _game.Mode.MENU and not _game.paused and _game.cars.size() == 1, "back on the pause should open the menu")
		_test_starts()
		_test_menu_camera()
		_test_garage()
		_game._press("FREE PLAY")
		_start = Vector2(_game.cars[0].x, _game.cars[0].z)
	elif _steps == _restarted_at + 360:
		var car: CarState = _game.cars[0]
		var at := Vector2(car.x, car.z)
		_check(at.distance_to(_start) > 30.0 and not car.missed, "the car should drive freely")
		car.height += 5.0
		car.in_air = true
		_back()
		_check(_game.mode == _game.Mode.MENU and at == Vector2(car.x, car.z) and car.speed() == 0.0 and not car.in_air, "the menu should leave the car where it is, on the ground")
		_check(_game.race == null and _game.best.is_empty(), "free play should record nothing")
		_game._press("FREE PLAY")
		_game._press("YARD")
		_check(_start == Vector2(_game.cars[0].x, _game.cars[0].z), "the car should go back to the yard")
		_back()
		_game._press("TIME TRIAL")
		_game._press("VALLEY")
		_check(not _game.track is TrainingGround and _game.cars.size() == 1 and _game.shown_place == 0, "a time trial should be alone in the valley")
		_game._press("RESTART")
		_check(_game.cars.size() == 1, "a time trial should start again alone")
		_test_ghost()
		_game._press("MENU")
		_check(_game.track is TrainingGround, "the menu should be on the training ground")
		_test_career()
		_game._press("SINGLE RACE")
		_game._press("VALLEY")
		_check(_game.cars.size() == _game.CARS, "a race should have all the cars")
		var paints: Dictionary[int, bool] = {}
		for slot: Vector2i in _game.slots:
			paints[slot.y] = true
		_check(_game.slots[0].y == 3 and paints.size() == _game.CARS, "no bot should have the player's paint")
		_end()
	return false


func _end() -> void:
	DirAccess.remove_absolute(SETTINGS)
	print("FAILED: %d" % _failures if _failures else "All scene tests passed")
	quit(1 if _failures else 0)


## Between the petrol station and the water tower a car gets from the lake to the finish: nothing stands in the way, and the lap counts.
func _test_finish_gap() -> void:
	const FROM := 720
	var track: Track = _game.track
	var line: Array[Vector2] = [Vector2(142, 305), Vector2(188, 348), Vector2(212, 363)]
	var times: Array[float] = []
	for cut: bool in [false, true]:
		var car := CarState.new(track, Tuning.new())
		car.index = FROM
		car.x = track.xs[FROM]
		car.z = track.zs[FROM]
		car.height = track.heights[FROM]
		car.heading = track.direction(FROM)
		car.vx = cos(car.heading) * 50.0
		car.vz = sin(car.heading) * 50.0
		car.progress = track.gates.find_custom(func(i: int) -> bool: return i > FROM) - 1
		var next := 0 if cut else line.size()
		while car.time < 15.0 and CarState.Event.LAP not in car.events:
			var wish := Bot.follow(car, track, 1)
			if next < line.size() and car.index >= 740:
				wish = Bot.towards(car, line[next])
				next += int(line[next].distance_to(Vector2(car.x, car.z)) < 9.0)
			Driving.step(car, wish.x, false, track, Tuning.new())
			_check(not cut or CarState.Event.HIT not in car.events, "the gap before the finish should be free")
		times.append(car.time)
	print("Gap before the finish: road %.2f s, cut %.2f s" % times)
	_check(times[1] < times[0] - 1.0, "the gap before the finish should save time and count as a lap")


## Ghost and career of the desert leave those of the valley alone. Then the race goes back there.
func _test_own_progress() -> void:
	_game.event = "TIME TRIAL"
	_test_ghost()
	var path: String = _game._ghost_path(0)
	_game.chosen = "VALLEY"
	_check(path == "user://test_settings_desert_coupe.ghost" and _game._ghost_path(0) == "user://test_settings_valley_coupe.ghost", "each track should have its own ghost, the valley's where it always was")
	_game.chosen = "DESERT"
	_game._press("MENU")
	_game.career_won["VALLEY"] = 2
	_test_career()
	var file := ConfigFile.new()
	file.load(SETTINGS)
	_check(file.get_value("career", "valley") == 2 and file.get_value("career", "desert") == 1, "each track should have its own career")
	for button: String in ["SINGLE RACE", "VALLEY"]: # With a finger: the stripes come first.
		_finger(_game.controls.buttons()[button].get_center(), true)
		_check(not _game.loading and _game.mode != (_game.Mode.TRACKS if button == "SINGLE RACE" else _game.Mode.RACE), "a page should change behind the stripes")
		while _game.hud.is_closing():
			await process_frame
		await process_frame
	_check(_game.loading, "a finger should start the race")
	_back()
	while _game.loading:
		await process_frame
	_check(_game.coming == null and _game.circuit.built > 0.5, "the loading screen should follow the work")
	_check(not _game.track is DesertTrack and _game.cars.size() == _game.CARS, "the other track should take the place of the first")
	_end()


## Ends the race now, with the player in front.
func _finish(seconds: float) -> void:
	_game.race.finishes[0] = seconds
	_game._keep_result()


## The best drive of the player comes back, also after a restart; the autopilot's and slower ones do not.
func _test_ghost() -> void:
	var car: int = _game.my_model
	_game._press("RESTART")
	var driver: CarState = _game.cars[0]
	driver.index = _game.track.count - 3 # Just before the line.
	driver.x = _game.track.xs[driver.index]
	driver.z = _game.track.zs[driver.index]
	driver.vx = cos(driver.heading) * 40.0
	driver.vz = sin(driver.heading) * 40.0
	driver.progress = _game.track.gates.size() - 1
	_game.race.time = 30.0
	for n in 120:
		_game._physics_process(Driving.DT)
	_check(_game.recording.laps.size() == 1 and _game.recording.laps[0] == _game.race.best_laps[0], "the end of a lap should be kept for the ghost")
	for drive: Array in [[false, 40.0, INF], [true, 50.0, 50.0], [true, 60.0, 50.0], [true, 45.0, 45.0]]:
		_game._press("RESTART")
		_game.autopilot = not drive[0]
		_game.recording.record(0.0, Vector4(1, 2, 3, 4), true)
		_game.recording.laps.append_array([20.0, 41.0])
		_finish(drive[1])
		_game._press("RACE AGAIN")
		_check(_game.ghost.time == drive[2] and (_game.ghost_model != null) == (drive[2] < INF), "after a drive of %d s the ghost should be of %s s" % [drive[1], drive[2]])
	_check(_game.ghost.at(0.0) == Vector4(1, 2, 3, 4), "the ghost should drive as the player did")
	_check(_game.ghost.is_boosting(0.0) and _game.hud._gap(20.5, _game.ghost.laps[0]) == "+0.50" and _game.hud._gap(20.0, _game.hud._lap_time(_game.ghost.laps, 1)) == "-1.00", "boosts and laps of the ghost should be kept")
	var other := (car + 1) % Cars.LIST.size()
	_game._use(other)
	_game._press("RESTART")
	_check(_game.ghost.time == 45.0 and _game.ghost.car == car and _game.ghost_model != null, "the ghost should also drive against another car")
	_game.recording.record(0.0, Vector4(1, 2, 3, 4), false)
	_finish(44.0)
	_game._use(car)
	_game._press("RESTART")
	_check(_game.ghost.time == 44.0 and _game.ghost.car == other, "a better time with another car should take its place")
	DirAccess.remove_absolute(_game._ghost_path(other))
	var file := FileAccess.open(_game._ghost_path(car), FileAccess.WRITE)
	file.store_var({ "time": 50.0, "poses": PackedVector4Array([Vector4.ZERO]) })
	file.close()
	_game._load_ghost()
	_check(_game.ghost.time == 50.0 and _game.hud._gap(20.0, _game.hud._lap_time(_game.ghost.laps, 0)) == "", "a ghost of an older version should drive without laps")
	file = FileAccess.open(_game._ghost_path(car), FileAccess.WRITE)
	file.store_var("no ghost")
	file.close()
	_game._load_ghost()
	_check(_game.ghost.time == INF, "a file of something else should be no ghost")
	DirAccess.remove_absolute(_game._ghost_path(car))


## Only the first three places open the next race, and it stays open.
func _test_career() -> void:
	_game._press("CAREER")
	_game._press(_game.chosen)
	_check("1" in _game.controls.buttons() and "2" not in _game.controls.buttons(), "only the first race should be open")
	_game._press("1")
	_check(_game.cars.size() == _game.CARS and _game.ghost_model == null, "a career race should be against bots, without a ghost")
	_game.autopilot = false
	for n: int in [1, 2, 3]:
		_game.race.finishes[n] = 90.0
	_finish(100.0)
	_check(_game.career_won[_game.chosen] == 0 and "NEXT RACE" not in _game.controls.buttons(), "the fourth place should open nothing")
	_finish(80.0)
	_check("NEXT RACE" in _game.controls.buttons(), "a win should open the next race")
	_game._press("NEXT RACE")
	_check(_game.career_race == 2 and _game.race.time < 0.0, "the next race should start")
	_game.career_won[_game.chosen] = 0
	_game._load_settings()
	_check(_game.career_won[_game.chosen] == 1, "the career should survive a restart")
	_game._press("MENU")


func _back() -> void:
	_game.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)


func _finger(at: Vector2, down: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.position = at
	event.pressed = down
	_game.controls._input(event)


## At every start the camera has room all around, and a car that goes straight on hits nothing at first.
func _test_starts() -> void:
	var before: int = _game.yard
	for n in TrainingGround.STARTS.size():
		_game.yard = n
		_game._park_in_yard()
		for k in 24:
			_check(_game.camera.is_clear(k * TAU / 24.0, _game.cars[0], _game.track), "the camera should see the car at start %d from %d degrees" % [n, k * 15])
		var car: CarState = _game.cars[0]
		var from := Vector2(car.x, car.z)
		for k in 120 * 3:
			Driving.step(car, 0.0, false, _game.track, _game.tunings[0])
			_check(CarState.Event.HIT not in car.events, "the way ahead of start %d should be free" % n)
		_check(from.distance_to(Vector2(car.x, car.z)) > 50.0, "the car should drive off from start %d" % n)
	_game.yard = before
	_game._park_in_yard()


## The camera goes round the car by itself, waits for a finger, and turns back at an obstacle.
func _test_menu_camera() -> void:
	var before: float = _game.camera.menu_turn
	_game._process(0.1)
	_check(_game.camera.menu_turn != before, "the menu camera should go round the car")
	_finger(Vector2(900, 300), true)
	before = _game.camera.menu_turn
	_game._process(0.1)
	_check(_game.camera.menu_turn == before, "the menu camera should wait for the finger")
	_finger(Vector2(900, 300), false)
	var car: CarState = _game.cars[0]
	var at := Vector2(car.x, car.z)
	car.x = TrainingGround.MIDDLE.x + TrainingGround.TOWER.x # In front of the tower.
	car.z = TrainingGround.MIDDLE.y + TrainingGround.TOWER.y + 9.0
	_game.camera.face(car, _game.track)
	var blocked := 0
	for n in 1200:
		_game.camera.go_round(car, _game.track, 0.1)
		blocked += int(not _game.camera.is_clear(_game.camera.menu_turn, car, _game.track))
	_check(blocked == 0, "the menu camera should not go through the tower")
	car.x = at.x
	car.z = at.y


## A swipe only looks at another car; Use takes it, and it is still there at the next launch.
func _test_garage() -> void:
	_game._press("GARAGE")
	_finger(Vector2(700, 300), true)
	_finger(Vector2(500, 300), false)
	_check(_game.shown_model == 1 and _game.my_model == 0, "a swipe to the left should show the next car")
	_back()
	_check(_game.mode == _game.Mode.MENU and _game.shown_model == 0, "leaving the garage should bring the player's car back")
	_game._press("GARAGE")
	_game._press("PAINT 9")
	_check(_game.models[0].painted[0].material_override.albedo_color == _game.CarModel.World._glossy(_game.CarModel.PAINTS[9]).albedo_color, "the car in the garage should take the paint at once")
	_game._press("PREVIOUS")
	_game._press("PAINT 3")
	_game._press("USE")
	_game._press("MENU")
	TranslationServer.set_locale("en")
	_game._press("LANGUAGE")
	_check(TranslationServer.get_locale() == "it" and _game.tr("SINGLE RACE") == "GARA SINGOLA", "the button should change the language at once")
	_game._use(2)
	TranslationServer.set_locale("en")
	_game._load_settings()
	_check(_game.my_model == Cars.LIST.size() - 1 and TranslationServer.get_locale() == "it", "car and language should survive a restart")
	_check(_game.my_paints[0] == 9 and _game.my_paints[_game.my_model] == 3 and _game.my_paints[1] == 0, "each car should keep its own paint")


## Every text in every language, and wide enough buttons on every screen.
func _test_texts() -> void:
	var file := FileAccess.open("res://texts.csv", FileAccess.READ)
	var languages := file.get_csv_line().size() - 1
	_check(languages == TranslationServer.get_loaded_locales().size(), "every language should be loaded")
	var keys: Array[String] = []
	while not file.eof_reached():
		var row := file.get_csv_line()
		if row[0]:
			keys.append(row[0])
			_check(row.size() == languages + 1 and "" not in row, "a language is missing for " + row[0])
	var before: int = _game.mode
	for mode: int in _game.Mode.values():
		_game.mode = mode
		var buttons: Dictionary = _game.controls.buttons()
		for button: String in buttons:
			if not _game.hud.has_text(button):
				continue
			_check(button in keys, "no text for the button " + button)
			for language in TranslationServer.get_loaded_locales():
				TranslationServer.set_locale(language)
				var width: float = _game.hud._width(_game.tr(button), _game.hud.text_size(buttons[button]))
				_check(width < buttons[button].size.x - 16.0, "the text of %s should fit in %s" % [button, language])
	_game.mode = before
