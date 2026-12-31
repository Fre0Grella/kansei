extends SceneTree
## Headless tests. Run: godot --headless --path game -s tests/run.gd

const SAMPLE_EVERY := 12

var _failures := 0


func _init() -> void:
	_test_replay()
	_test_no_charge_in_air()
	_test_nitro_limits()
	_test_skipped_sector_is_no_lap()
	print("FAILED: %d" % _failures if _failures else "All tests passed")
	quit(1 if _failures else 0)


func _check(ok: bool, message: String) -> void:
	if not ok:
		_failures += 1
		printerr("FAIL: " + message)


## The port must follow the prototype's recorded laps.
func _test_replay() -> void:
	var replay: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://tests/replay.json"))
	var track := Track.new()
	var tuning := Tuning.new()
	var car := CarState.new(track)
	var inputs: String = replay.inputs
	var events := []
	var worst := 0.0
	for k in inputs.length():
		var key := inputs[k]
		Driving.step(car, "lsr".find(key.to_lower()) - 1, key != key.to_lower(), track, tuning)
		for event in car.events:
			events.append([float(k), CarState.Event.find_key(event).to_lower()])
		if k % SAMPLE_EVERY == SAMPLE_EVERY - 1:
			var want: Array = replay.samples[k / SAMPLE_EVERY]
			worst = maxf(worst, Vector3(car.x - want[0], car.height - want[2], car.z - want[1]).length())
			_check(absf(car.heading - want[3]) < 0.01, "heading at step %d" % k)
			_check(absf(car.nitro - want[4]) < 0.01, "nitro at step %d" % k)
	_check(worst < 0.1, "position is off by %f m" % worst)
	_check(events.size() == replay.events.size(), "%d events, want %d" % [events.size(), replay.events.size()])
	for i in mini(events.size(), replay.events.size()):
		_check(events[i] == replay.events[i], "event %d is %s, want %s" % [i, events[i], replay.events[i]])
	print("Replay: %d steps, %d events, worst error %.6f m" % [inputs.length(), events.size(), worst])


func _test_no_charge_in_air() -> void:
	var track := Track.new()
	var car := CarState.new(track)
	car.vx = 50.0
	car.height = 5.0
	car.heading += 0.6
	for k in 10:
		Driving.step(car, 1.0, false, track, Tuning.new())
	_check(car.height > 0.0 and car.nitro == 0.0, "nitro charged in the air")


func _test_nitro_limits() -> void:
	var track := Track.new()
	var car := CarState.new(track)
	car.nitro = 0.99
	Driving.step(car, 0.0, true, track, Tuning.new())
	_check(car.boost_left == 0.0, "boost fired without a full segment")
	car.nitro = 2.9999
	for k in 600:
		Driving.step(car, 1.0, false, track, Tuning.new())
		_check(car.nitro <= 3.0, "nitro went over 3")


func _test_skipped_sector_is_no_lap() -> void:
	var track := Track.new()
	for skipped in [true, false]:
		var car := CarState.new(track)
		car.sector = Track.SECTORS - (3 if skipped else 1)
		car.index = track.count - 1
		car.x = track.xs[car.index]
		car.z = track.zs[car.index]
		car.heading = track.direction(car.index)
		var laps := 0
		for k in 240:
			Driving.step(car, 0.0, false, track, Tuning.new())
			laps += car.events.count(CarState.Event.LAP)
		_check(laps == (0 if skipped else 1), "lap count with skipped=%s is %d" % [skipped, laps])
