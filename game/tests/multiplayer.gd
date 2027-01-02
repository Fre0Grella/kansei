extends SceneTree
## Three whole games that meet over the real network of this computer: they find each other, race, leave and race again.
## Run: godot --headless --fixed-fps 30 --path game -s tests/multiplayer.gd

const NAMES: Array[String] = ["host", "guest", "leaver"]
const PATIENCE := 120 * 200 # Steps for all of it, without the loading.

var _failures := 0
var _steps := 0
var _stage := 0
var _gaps: Array[float] = [] # Metres between a car on its own phone and on another one.
var _games: Array[Node3D] = []


func _init() -> void:
	for n in NAMES.size():
		var game: Node3D = load("res://sandbox/sandbox.tscn").instantiate()
		game.settings_path = "user://test_%s.cfg" % NAMES[n]
		DirAccess.remove_absolute(game.settings_path)
		root.add_child(game)
		_games.append(game)


func _check(ok: bool, message: String) -> void:
	if not ok:
		_failures += 1
		printerr("FAIL: " + message)


func _physics_process(_delta: float) -> bool:
	_steps += int(not _games[0].loading)
	if _steps > PATIENCE:
		_check(false, "stage %d should end" % _stage)
		_end()
	elif _games[0].cars and _is_over(_stage):
		_stage += 1
		_begin(_stage)
	for game in _games:
		if game.race and not game.race.has_finished(0): # The bot steers, through the player's controls.
			var wish := Bot.follow(game.cars[0], game.track, 1)
			game.controls.touches = { 0: "L" if wish.x < 0.0 else "R" if wish.x > 0.0 else "" }
			game.controls.want_boost = wish.y > 0.0
			if Driving.needs_respawn(game.cars[0]):
				game._press("WAY BACK")
	return false


func _is_over(stage: int) -> bool:
	var host := _games[0]
	var guest := _games[1]
	match stage:
		1: return host.circuit != null
		2: return _games.slice(1).all(func(game: Node3D) -> bool: return not game.network.games.is_empty())
		3: return _games.all(func(game: Node3D) -> bool: return game.network.players.size() == 3)
		4: return _games.all(func(game: Node3D) -> bool: return game.race != null)
		5:
			if host.race.has_started():
				_compare()
			return host.race.time > 20.0
		6: return host.cars.size() == 2 and guest.cars.size() == 2
		7:
			_compare()
			return [host, guest].all(func(game: Node3D) -> bool: return game.race.finishes.max() < INF)
		8: return guest.race.time < 0.0
		9: return guest.mode == guest.Mode.GAMES
	return true


func _begin(stage: int) -> void:
	var host := _games[0]
	var guest := _games[1]
	var leaver := _games[2]
	match stage:
		1:
			for n in _games.size():
				_games[n]._use(n)
				_games[n].my_paints[n] = 11 - n
			host._press("MULTIPLAYER")
		2:
			for game: Node3D in [guest, leaver]:
				game.circuit = host.circuit # One is enough here.
				game._press("MULTIPLAYER")
			host._press("CREATE GAME")
			_check(host.mode == host.Mode.LOBBY and "START RACE" not in host.controls.buttons(), "a host should wait for somebody")
			guest._press("CREATE GAME")
			_check(guest.mode == guest.Mode.GAMES and guest.notice == "NO GAME", "a second host on the same phone should be told no")
		3:
			for game: Node3D in [guest, leaver]:
				_check(game.network.games.size() == 1, "a game found in two ways should be in the list once")
				_check(game.network.games.values()[0].slot == Vector2i(0, 11), "the list should show the car of the host")
				game._press("GAME %d" % game.network.games.keys()[0])
		4:
			_check("START RACE" not in guest.controls.buttons(), "only the host should start")
			for junk: Array in [[], [99], [0, Vector2i(50, 50)], [1, { 1: Vector2i.ZERO }], [2, 7, [1]], [3, 0, 1, PackedFloat64Array([NAN])], ["x", null]]:
				guest.network._send(junk)
			host._press("START RACE")
		5:
			for game in _games:
				_check(game.cars.size() == 3, "everybody should drive in the same race")
				for i in 3:
					var there := _find(host, game.rivals[i].id)
					_check(game.cars[i].pose() == host.cars[there].pose() and game.slots[i] == host.slots[there], "all should see the same grid, cars and paints")
		6:
			host._pause(true)
			_check(Engine.time_scale == 1.0, "a pause should not stop the others")
			host._pause(false)
			leaver._press("MENU")
			_check(leaver.network.peer == null and leaver.mode == leaver.Mode.MENU, "the menu should leave the game")
		8:
			_gaps.sort()
			var gap := _gaps[_gaps.size() * 99 / 100] # Above it is a car just put back on the road.
			_check(gap < 1.5, "a car should be in the same place on all phones, not %.2f m away" % gap)
			print("Finish times: %s, distance between phones %.2f m" % [host.race.finishes, gap])
			for i in 2:
				_check(host.race.finishes[i] == guest.race.finishes[1 - i] and host.race.best_laps[i] == guest.race.best_laps[1 - i], "both should show the same results")
			_check("RACE AGAIN" in host.controls.buttons() and "RACE AGAIN" not in guest.controls.buttons(), "only the host should start again")
			host._press("RACE AGAIN")
		9:
			host._press("MENU")
		10:
			_check(guest.notice == "GAME CLOSED" and guest.race == null and guest.track is TrainingGround, "the guest should be told that the host left")
			host._press("SINGLE RACE")
			host._press("VALLEY")
			_check(host.cars.size() == host.CARS and host.rivals.is_empty() and host.slots[1] == Vector2i(1, 1), "the bots should be back in a single race")
			_end()


func _find(game: Node3D, id: int) -> int:
	return game.rivals.find_custom(func(rival: RefCounted) -> bool: return rival.id == id)


func _compare() -> void:
	for game in _games:
		for other in _games:
			if game.race and other.race and game != other and other.race.has_started() and game.race.has_started():
				var there := _find(other, game.rivals[0].id)
				var gap: Vector4 = game.cars[0].pose() - other.cars[there].pose()
				_gaps.append(Vector2(gap.x, gap.z).length())


func _end() -> void:
	for game in _games:
		game.network.leave()
		DirAccess.remove_absolute(game.settings_path)
	print("FAILED: %d" % _failures if _failures else "All multiplayer tests passed")
	quit(1 if _failures else 0)
