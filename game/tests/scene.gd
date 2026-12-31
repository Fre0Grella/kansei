extends SceneTree
## A whole race of eight bots in the real scene, with every prop solid, then a restart.
## Run: godot --headless --fixed-fps 30 --path game -s tests/scene.gd

var _failures := 0
var _steps := 0
var _restarted_at := 0
var _game: Node3D


func _init() -> void:
	_game = load("res://sandbox/sandbox.tscn").instantiate()
	root.add_child(_game)


func _check(ok: bool, message: String) -> void:
	if not ok:
		_failures += 1
		printerr("FAIL: " + message)


func _physics_process(_delta: float) -> bool:
	if _game.race == null:
		return false
	_steps += 1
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
		print("FAILED: %d" % _failures if _failures else "All scene tests passed")
		quit(1 if _failures else 0)
	return false
