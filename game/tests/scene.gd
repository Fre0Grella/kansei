extends SceneTree
## A whole race of eight bots in the real scene, with every prop solid, then a restart, the menu,
## the garage and free drive.
## Run: godot --headless --fixed-fps 30 --path game -s tests/scene.gd

var _failures := 0
const SETTINGS := "user://test_settings.cfg" # Not those of the player.

var _steps := 0
var _restarted_at := 0
var _checked_training := false
var _start := Vector2.ZERO # Of the free drive.
var _game: Node3D


func _init() -> void:
	_game = load("res://sandbox/sandbox.tscn").instantiate()
	DirAccess.remove_absolute(SETTINGS)
	_game.settings_path = SETTINGS
	root.add_child(_game)


func _check(ok: bool, message: String) -> void:
	if not ok:
		_failures += 1
		printerr("FAIL: " + message)


func _physics_process(_delta: float) -> bool:
	if _game.cars.is_empty():
		return false
	_steps += 1
	if _steps == 1:
		_check(_game.mode == _game.Mode.RACE, "the first launch should start a race")
	if _restarted_at == 0:
		var times: Array[float] = _game.race.finishes
		if times.max() == INF and _steps < 120 * 150:
			return false
		print("Finish times: ", times.map(func(t: float) -> float: return snappedf(t, 0.01)))
		_check(times.max() < times.min() + 10.0, "all bots should finish within 10 s of each other")
		_check(_game.best == INF, "laps of the autopilot should not be the player's best")
		_check(_game.hud._clock(59.996) == "1:00.00" and _game.hud._clock(35.2) == "0:35.20", "times should round to whole minutes")
		_game._start_race()
		_restarted_at = _steps
	elif _steps == _restarted_at + 60:
		for i in range(1, _game.CARS): # The player's own effects are warming up, unseen.
			for effect: String in ["smoke", "flame", "jet", "dirt"]:
				_check(not _game.nodes[i][effect].emitting, "a car on the grid should not make " + effect)
		_check(_game.shown_place == _game.CARS - 1, "the player should start last again")
		_game.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)
		_check(_game.paused, "back should pause a race, not close the game")
		_test_texts()
		_back()
		_check(_game.mode == _game.Mode.MENU and not _game.paused and _game.cars.size() == 1, "back on the pause should open the menu")
		_test_garage()
		_game._press("DRIVE")
		_start = Vector2(_game.cars[0].x, _game.cars[0].z)
	elif _steps == _restarted_at + 360:
		var car: CarState = _game.cars[0]
		var at := Vector2(car.x, car.z)
		_check(at.distance_to(_start) > 30.0 and not car.missed, "the car should drive freely")
		car.height += 5.0
		car.in_air = true
		_back()
		_check(_game.mode == _game.Mode.MENU and at == Vector2(car.x, car.z) and car.speed() == 0.0 and not car.in_air, "the menu should leave the car where it is, on the ground")
		_check(_game.race == null and _game.best == INF, "free drive should record nothing")
		_game._press("DRIVE")
		_game._press("YARD")
		_check(_start == Vector2(_game.cars[0].x, _game.cars[0].z), "the car should go back to the yard")
		_back()
		_game._press("TRAINING")
		_check(_game.loading and _game._buttons().is_empty(), "the first visit should say that it is loading")
	elif _game.training and _steps > _restarted_at + 360 and not _checked_training:
		_checked_training = true
		_check(_game.track is TrainingGround and _game.mode == _game.Mode.DRIVE and _game.track.outside(_game.cars[0].x, _game.cars[0].z) == 0.0, "the car should stand on the training ground")
		_back()
		_check(_game.track is TrainingGround, "the menu should stay where the car is")
		_game._press("RACE")
		_check(not _game.track is TrainingGround and _game.cars.size() == _game.CARS, "a race should be in the valley")
		DirAccess.remove_absolute(SETTINGS)
		print("FAILED: %d" % _failures if _failures else "All scene tests passed")
		quit(1 if _failures else 0)
	return false


func _back() -> void:
	_game.notification(Node.NOTIFICATION_WM_GO_BACK_REQUEST)


func _finger(at: Vector2, down: bool) -> void:
	var event := InputEventScreenTouch.new()
	event.position = at
	event.pressed = down
	_game._input(event)


## A swipe only looks at another car; Use takes it, and it is still there at the next launch.
func _test_garage() -> void:
	_game._press("GARAGE")
	_finger(Vector2(700, 300), true)
	_finger(Vector2(500, 300), false)
	_check(_game.shown_model == 1 and _game.my_model == 0, "a swipe to the left should show the next car")
	_back()
	_check(_game.mode == _game.Mode.MENU and _game.shown_model == 0, "leaving the garage should bring the player's car back")
	_game._press("GARAGE")
	_game._press("PREVIOUS")
	_game._press("USE")
	_game._press("MENU")
	TranslationServer.set_locale("en")
	_game._press("LANGUAGE")
	_check(TranslationServer.get_locale() == "it" and _game.tr("RACE") == "GARA", "the button should change the language at once")
	_game._use(2)
	TranslationServer.set_locale("en")
	_check(_game._load_settings() and _game.my_model == Cars.LIST.size() - 1 and TranslationServer.get_locale() == "it", "car and language should survive a restart")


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
		var buttons: Dictionary = _game._buttons()
		for button: String in buttons:
			if button in ["LANGUAGE", "PAUSE", "PREVIOUS", "NEXT", "WAY BACK"]: # Without a text of their own.
				continue
			_check(button in keys, "no text for the button " + button)
			for language in TranslationServer.get_loaded_locales():
				TranslationServer.set_locale(language)
				var width: float = _game.hud.font.get_string_size(_game.tr(button), HORIZONTAL_ALIGNMENT_LEFT, -1, _game.hud.button_font_size(button)).x
				_check(width < buttons[button].size.x - 16.0, "the text of %s should fit in %s" % [button, language])
	_game.mode = before
