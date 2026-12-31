extends SceneTree
## Headless tests. Run: godot --headless --path game -s tests/run.gd

## No road edge, gates or ramps, to look at the car alone.
class OpenField extends Track:
	func nearest(x: float, z: float, hint: int) -> void:
		super(x, z, hint)
		near_distance = 0.0

	func ground(_x: float, _z: float) -> float:
		return 0.0

	func crossed(_a: float, _b: float, _c: float, _d: float) -> int:
		return 0


var _failures := 0
var _track := Track.new()


func _init() -> void:
	_test_drift_starts_late_and_runs_out()
	_test_bot_laps()
	_test_ramp()
	_test_ramp_side_does_not_launch()
	_test_back_of_ramp_is_a_wall()
	_test_no_charge_in_air()
	_test_nitro_limits()
	_test_gates()
	_test_obstacle()
	_test_rejoins_the_road_far_ahead()
	_test_world_edge()
	print("FAILED: %d" % _failures if _failures else "All tests passed")
	quit(1 if _failures else 0)


func _check(ok: bool, message: String) -> void:
	if not ok:
		_failures += 1
		printerr("FAIL: " + message)


func _car_at(index: int, speed := 0.0, back := 0.0) -> CarState:
	var car := CarState.new(_track, Tuning.new())
	car.heading = _track.direction(index)
	car.x = _track.xs[index] - cos(car.heading) * back
	car.z = _track.zs[index] - sin(car.heading) * back
	_track.nearest(car.x, car.z, index)
	car.index = _track.near_index
	car.vx = cos(car.heading) * speed
	car.vz = sin(car.heading) * speed
	return car


## Steers for 0.7 s, then lets go. Returns delay before the drift, peak slip, slide after release.
func _drift(tuning: Tuning) -> Array[float]:
	var field := OpenField.new()
	var car := _car_at(40, tuning.top_speed)
	car.grip = tuning.planted_grip
	var delay := 0.0
	var peak := 0.0
	var slide := 0.0
	for k in 360:
		Driving.step(car, 1.0 if k < 84 else 0.0, false, field, tuning)
		if peak < 0.15:
			delay += Driving.DT
		peak = maxf(peak, car.slip)
		if k >= 84 and car.slip > 0.1:
			slide += Driving.DT
	return [delay, peak, slide]


func _test_drift_starts_late_and_runs_out() -> void:
	var flat := Tuning.new() # Constant grip, as in the prototype.
	flat.planted_grip = 4.0
	flat.drift_grip = 4.0
	flat.exit_grip = 4.0
	var old := _drift(flat)
	var now := _drift(Tuning.new())
	print("Drift [delay s, peak rad, slide-out s]: prototype %.3v, now %.3v" % [
		Vector3(old[0], old[1], old[2]), Vector3(now[0], now[1], now[2])])
	_check(now[0] > old[0] and now[0] < old[0] + 0.1, "drift should start slightly later")
	_check(now[2] > old[2] * 1.3, "slide should run out longer")
	_check(now[1] < 1.0, "car should not spin")


func _test_bot_laps() -> void:
	var averages: Array[float] = []
	for model in Cars.LIST:
		for key: String in model.tuning:
			_check(key in Tuning.new(), "%s sets an unknown value: %s" % [model.name, key])
		averages.append(_bot_average(model.name, Cars.tuning(model)))
	_check(averages.max() < averages.min() * 1.06, "no car should be more than 6% slower than another")


## Average lap time over 3 laps.
func _bot_average(name: String, tuning: Tuning) -> float:
	var car := _car_at(2)
	var laps: Array[float] = []
	var count := {}
	var start := 0.0
	for k in 120 * 90:
		var goal := (car.index + 8) % _track.count
		var travel := atan2(car.vz, car.vx) if car.speed() > 0.1 else car.heading
		var error := wrapf(atan2(_track.zs[goal] - car.z, _track.xs[goal] - car.x) - travel - car.slip * 0.6, -PI, PI)
		Driving.step(car, signf(error) if absf(error) > 0.08 else 0.0, absf(error) < 0.2, _track, tuning)
		for event in car.events:
			count[CarState.Event.find_key(event)] = count.get(CarState.Event.find_key(event), 0) + 1
			if event == CarState.Event.LAP:
				laps.append(snappedf(car.time - start, 0.01))
				start = car.time
	print("Bot, %s: laps %s, events %s" % [name, laps, count])
	_check(laps.size() >= 3, name + " should finish 3 laps in 90 s")
	_check(count.get("JUMP", 0) >= 3 and count.get("BOOST", 0) >= 3, name + " should jump and boost")
	return (laps[0] + laps[1] + laps[2]) / 3.0 if laps.size() >= 3 else INF


## Air time comes from speed and slope alone.
func _test_ramp() -> void:
	var ramp: Dictionary = Track.RAMPS[0]
	var air := []
	for speed: float in [20.0, 57.0]:
		var car := _car_at(ramp.index, speed, 5.0)
		var metres := 0.0
		var top := 0.0
		for k in 240:
			Driving.step(car, 0.0, false, _track, Tuning.new())
			metres += car.speed() * Driving.DT if car.in_air else 0.0
			top = maxf(top, car.height)
		_check(not car.in_air and car.height == 0.0, "car should land")
		_check(top >= ramp.height * 0.95, "car should climb the ramp")
		air.append(roundf(metres))
	print("Ramp: metres flown when starting at 20 and 57 m/s: ", air)
	_check(air[1] > air[0] * 1.4, "a faster car should fly further")

	var car := _car_at(60, 57.0)
	for k in 60:
		Driving.step(car, 0.0, false, _track, Tuning.new())
		_check(not car.in_air, "car should stay down on flat ground")


func _test_ramp_side_does_not_launch() -> void:
	var ramp: Dictionary = Track.RAMPS[0]
	var highest := 0.0
	for along: float in [3.0, 6.0, 9.0, 12.0]:
		for angle: float in [0.25, 0.5, 1.0]:
			var car := _car_at(ramp.index, 0.0, -along)
			var side := car.heading - PI / 2.0
			car.heading += angle
			car.x += cos(side) * ramp.width / 2.0 - cos(car.heading) * 8.0
			car.z += sin(side) * ramp.width / 2.0 - sin(car.heading) * 8.0
			car.vx = cos(car.heading) * 57.0
			car.vz = sin(car.heading) * 57.0
			for k in 120:
				Driving.step(car, 0.0, false, _track, Tuning.new())
				highest = maxf(highest, car.height)
	print("Ramp taken from the side: highest point %.1f m" % highest)
	_check(highest > 0.5 and highest < 4.0, "the side of a ramp should not catapult the car")


func _test_back_of_ramp_is_a_wall() -> void:
	var ramp: Dictionary = Track.RAMPS[0]
	var car := _car_at(ramp.index, 0.0, -ramp.length - 5.0)
	car.heading += PI
	car.vx = cos(car.heading) * 40.0
	car.vz = sin(car.heading) * 40.0
	var hits := 0
	for k in 60:
		Driving.step(car, 0.0, false, _track, Tuning.new())
		hits += car.events.count(CarState.Event.HIT)
		_check(car.height < 0.5, "car should not climb the back of a ramp")
	_check(hits > 0, "back of a ramp should stop the car")


func _test_no_charge_in_air() -> void:
	var car := _car_at(40, 50.0)
	car.height = 5.0
	car.in_air = true
	car.heading += 0.6
	for k in 10:
		Driving.step(car, 1.0, false, _track, Tuning.new())
	_check(car.in_air and car.nitro == 0.0, "nitro charged in the air")


func _test_nitro_limits() -> void:
	var car := _car_at(40)
	car.nitro = 0.99
	Driving.step(car, 0.0, true, _track, Tuning.new())
	_check(car.boost_left == 0.0, "boost fired without a full segment")
	car.nitro = 2.9999
	for k in 600:
		Driving.step(car, 1.0, false, _track, Tuning.new())
		_check(car.nitro <= 3.0, "nitro went over 3")


## Carries a car through segments in straight lines, without driving, and counts laps.
func _carry(car: CarState, stops: Array) -> int:
	var laps := 0
	for stop: Variant in stops:
		var to: Vector2 = stop if stop is Vector2 else Vector2(_track.xs[stop], _track.zs[stop])
		var from := Vector2(car.x, car.z)
		var steps := ceili(from.distance_to(to))
		for k in steps:
			var at := from.lerp(to, (k + 1.0) / steps)
			var x := car.x
			var z := car.z
			car.x = at.x
			car.z = at.y
			car.events.clear()
			Driving._pass_gates(car, x, z, _track)
			laps += car.events.count(CarState.Event.LAP)
	return laps


func _test_gates() -> void:
	var whole := range(3, _track.count) + [0, 1, 2]
	var car := _car_at(2)
	_check(_carry(car, whole + whole) == 2, "two full laps should count as 2")

	car = _car_at(2)
	_check(_carry(car, range(3, 114) + range(160, _track.count) + [0, 1, 2]) == 1, "a shortcut between key gates should count")

	car = _car_at(2)
	_carry(car, range(3, 34) + range(146, 172))
	_check(car.missed, "cutting past a key gate should be reported")
	_check(_carry(car, range(172, _track.count) + [0, 1, 2]) == 0, "a lap without a key gate should not count")
	Driving.respawn(car, _track)
	_check(car.index == 24 and not car.missed, "respawn should go back to the last gate that counted")

	# Around the finish: over the line, back beside the road, over the line again.
	car = _car_at(2)
	var a := _track.direction(0)
	var middle := Vector2(_track.xs[0], _track.zs[0])
	var ring := []
	for turn in 5:
		for k in 12:
			ring.append(middle + Vector2.from_angle(a - PI / 2.0 + k * TAU / 12.0) * 20.0 + Vector2.from_angle(a + PI / 2.0) * 20.0)
	_check(_carry(car, ring) == 0, "circling the finish should not count")
	ring.reverse()
	_check(_carry(car, ring) == 0, "circling the finish the other way should not count")

	car = _car_at(2)
	var back := range(_track.count - 1, 340, -1)
	_check(_carry(car, back + range(341, _track.count) + [0, 1, 2]) == 0, "going back and over the finish again should not count")


func _test_obstacle() -> void:
	var field := OpenField.new()
	var car := _car_at(40, 50.0)
	var ahead := Vector2(car.x, car.z) + Vector2.from_angle(car.heading) * 30.0
	field.add_obstacle(ahead.x, ahead.y, 1.0)
	var hits := 0
	var closest := INF
	for k in 240:
		Driving.step(car, 0.0, false, field, Tuning.new())
		hits += car.events.count(CarState.Event.HIT)
		closest = minf(closest, Vector2(car.x, car.z).distance_to(ahead))
	_check(hits > 0 and closest > 1.9, "car should hit the obstacle and not enter it")
	_check(car.speed() > 20.0, "car should get away from the obstacle by itself")


func _test_rejoins_the_road_far_ahead() -> void:
	var car := _car_at(112)
	car.x = _track.xs[160]
	car.z = _track.zs[160]
	for k in 12:
		Driving.step(car, 0.0, false, _track, Tuning.new())
	_check(not car.off_road and absi(car.index - 160) < 4, "road should be recognised after a shortcut")


func _test_world_edge() -> void:
	var car := _car_at(50)
	car.progress = 2
	car.x = Track.BOUNDS.end.x + 1.0
	Driving.step(car, 0.0, false, _track, Tuning.new())
	_check(car.index == Track.GATES[2], "leaving the world should respawn at the last gate")
