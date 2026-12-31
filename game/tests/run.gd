extends SceneTree
## Headless tests. Run: godot --headless --path game -s tests/run.gd

## No road edge, gates or ramps, to look at the car alone.
class OpenField extends Track:
	func nearest(x: float, z: float, hint: int) -> void:
		super(x, z, hint)
		near_distance = 0.0

	func ground(_x: float, _z: float, _from := INF) -> float:
		return 0.0

	func is_lost(_x: float, _z: float, _height: float) -> bool:
		return false

	func crossed(_a: float, _b: float, _c: float, _d: float, _e: float) -> int:
		return 0


var _failures := 0
var _track := Track.new()


func _init() -> void:
	_test_drift_starts_late_and_runs_out()
	_test_bot_laps()
	_test_bridge()
	_test_walls()
	_test_two_levels()
	_test_shortcuts()
	_test_crane_jump()
	_test_way_back()
	_test_no_charge_in_air()
	_test_nitro_limits()
	_test_gates()
	_test_obstacle()
	_test_rejoins_the_road_far_ahead()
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
	car.height = _track.ground(car.x, car.z, _track.heights[index])
	car.vx = cos(car.heading) * speed
	car.vz = sin(car.heading) * speed
	return car


## Steers for 0.7 s, then lets go. Returns delay before the drift, peak slip, slide after release.
func _drift(tuning: Tuning) -> Array[float]:
	var field := OpenField.new()
	var car := _car_at(40, tuning.top_speed)
	car.height = 0.0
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


## One thread per car, each with its own track.
func _test_bot_laps() -> void:
	var results: Array[Dictionary] = []
	results.resize(Cars.LIST.size())
	var group := WorkerThreadPool.add_group_task(func(n: int) -> void: results[n] = _bot(Cars.tuning(Cars.LIST[n])), results.size())
	WorkerThreadPool.wait_for_group_task_completion(group)
	var averages: Array[float] = []
	for n in results.size():
		var name: String = Cars.LIST[n].name
		var laps: Array = results[n].laps
		for key: String in Cars.LIST[n].tuning:
			_check(key in Tuning.new(), "%s sets an unknown value: %s" % [name, key])
		print("Bot, %s: %s" % [name, results[n]])
		_check(laps.size() == 3, name + " should finish 3 laps in 150 s")
		if laps.size() == 3:
			averages.append((laps[0] + laps[1] + laps[2]) / 3.0)
			_check(averages[-1] > 32.0 and averages[-1] < 42.0, name + " should need 32 to 42 s a lap")
		_check(results[n].JUMP >= 3 and results[n].BOOST >= 3, name + " should jump and boost")
	_check(averages.max() < averages.min() * 1.06, "no car should be more than 6% slower than another")


## Drives 3 laps along the road, or once through `line` instead of the road where given.
func _bot(tuning: Tuning, from := 2, to := -1, line: Array[Vector2] = []) -> Dictionary:
	var track := Track.new()
	var car := CarState.new(track, tuning)
	car.index = from
	car.x = track.xs[from]
	car.z = track.zs[from]
	car.heading = track.direction(from)
	car.height = track.ground(car.x, car.z)
	car.progress = track.gates.find_custom(func(i: int) -> bool: return i > from) - 1
	car.furthest = car.progress
	if to >= 0: # Shortcuts are compared at full speed.
		car.vx = cos(car.heading) * 50.0
		car.vz = sin(car.heading) * 50.0
	var result := { "laps": [], "JUMP": 0, "BOOST": 0, "HIT": 0, "respawns": 0 }
	var start := 0.0
	var next := 0
	for k in 120 * 150:
		var goal := (car.index + 8) % track.count
		var aim := Vector2(track.xs[goal], track.zs[goal])
		if next < line.size():
			aim = line[next]
			if aim.distance_to(Vector2(car.x, car.z)) < 14.0:
				next += 1
		var travel := atan2(car.vz, car.vx) if car.speed() > 0.1 else car.heading
		var error := wrapf(atan2(aim.y - car.z, aim.x - car.x) - travel - car.slip * 0.6, -PI, PI)
		Driving.step(car, signf(error) if absf(error) > 0.08 else 0.0, to < 0 and absf(error) < 0.2, track, tuning)
		if Driving.needs_respawn(car):
			Driving.respawn(car, track)
			result.respawns += 1
		for event in car.events:
			var name: String = CarState.Event.find_key(event)
			if name in result:
				result[name] += 1
			if event == CarState.Event.LAP:
				result.laps.append(snappedf(car.time - start, 0.01))
				start = car.time
		if result.laps.size() == 3 or to >= 0 and next == line.size() and car.index >= to and car.index < to + 20:
			break
	result.time = car.time
	result.progress = car.progress
	return result


## A fast car clears the gap, a slow one falls in and comes back at the last gate.
func _test_bridge() -> void:
	var edge := 0
	while _track.zs[edge] < 300.0 or _track.terrain(_track.xs[edge], _track.zs[edge]) > 0.0:
		edge += 1
	for speed: float in [20.0, 45.0, 57.0]:
		var car := _car_at(edge - 14, speed)
		var slow := Tuning.new()
		slow.top_speed = speed
		slow.boost_factor = 1.0
		car.progress = 1
		var top := 0.0
		var fell := false
		var air := 0.0
		for k in 600:
			var before := car.index
			Driving.step(car, 0.0, false, _track, slow)
			top = maxf(top, car.height)
			air += car.speed() * Driving.DT if car.in_air else 0.0
			fell = fell or car.index < before - 5
			if car.index > edge + 22:
				break
		print("Bridge at %d m/s: %s, %d m in the air, highest %.1f m" % [speed, "fell" if fell else "over", air, top])
		_check(fell == (speed == 20.0), "only a slow car should fall off the bridge")
		_check(top < 17.0, "the bridge should not catapult the car")


func _test_walls() -> void:
	# Head-on and at an angle against the rock below the bench, and against a house.
	var house: Dictionary = _track.decks.filter(func(d: Dictionary) -> bool: return d.look == "house")[3]
	var middle: Vector3 = (house.a + house.b) / 2.0
	var road := Vector2.INF
	for i in _track.count:
		if Vector2(_track.xs[i], _track.zs[i]).distance_to(Vector2(middle.x, middle.z)) < road.distance_to(Vector2(middle.x, middle.z)):
			road = Vector2(_track.xs[i], _track.zs[i])
	for from: Array in [[Vector2(520, 244), -PI / 2.0], [Vector2(512, 244), -1.0], [road, atan2(middle.z - road.y, middle.x - road.x)]]:
		var car := _car_at(100)
		car.x = from[0].x
		car.z = from[0].y
		car.heading = from[1]
		car.height = _track.terrain(car.x, car.z)
		car.vx = cos(car.heading) * 50.0
		car.vz = sin(car.heading) * 50.0
		var start := car.height
		var hits := 0
		var top := car.height
		for k in 90:
			Driving.step(car, 0.0, false, _track, Tuning.new())
			hits += car.events.count(CarState.Event.HIT)
			top = maxf(top, car.height)
		_check(hits > 0 and top < start + 2.0, "a wall should stop the car: %s, %d hits, climbed %.1f m" % [from, hits, top - start])


## The road out of the pit crosses the road into it, and each keeps its own cars.
func _test_two_levels() -> void:
	var under: Array[int] = []
	var over: Array[int] = []
	for i in _track.count:
		if Vector2(_track.xs[i], _track.zs[i]).distance_to(Track.CROSSING) < 12.0:
			(over if _track.is_bridge(i) else under).append(i)
	_check(under.size() > 3 and over.size() > 3, "the road should cross itself")
	for way: Array[int] in [under, over]:
		var car := _car_at(way[0] - 8, 40.0)
		for k in 120:
			var aim: int = car.index + 5
			var error := wrapf(atan2(_track.zs[aim] - car.z, _track.xs[aim] - car.x) - car.heading, -PI, PI)
			Driving.step(car, clampf(error * 4.0, -1.0, 1.0), false, _track, Tuning.new())
			_check(absf(car.height - _track.heights[car.index]) < 2.0, "a car should stay on its level")


## Each shortcut counts and saves something, but at most 2 s, for the slowest car on grass.
func _test_shortcuts() -> void:
	var near := func(x: float, z: float) -> int:
		var best := 0
		for i in _track.count:
			if Vector2(_track.xs[i] - x, _track.zs[i] - z).length() < Vector2(_track.xs[best] - x, _track.zs[best] - z).length():
				best = i
		return best
	var ways := [
		["crane", near.call(479, 322), near.call(440, 116), [Vector2(475, 268), Vector2(480, 240), Vector2(490, 226), Vector2(502, 204), Vector2(509, 171), Vector2(521, 115), Vector2(500, 106)]],
		["trail", near.call(78, 154), near.call(160, 384), [Vector2(121, 172), Vector2(131, 190), Vector2(133, 215), Vector2(125, 244), Vector2(125, 272), Vector2(115, 300), Vector2(114, 326), Vector2(110, 350)]],
	]
	var results: Array[Dictionary] = [{}, {}, {}, {}]
	var group := WorkerThreadPool.add_group_task(func(n: int) -> void:
		var way: Array = ways[n / 2]
		var line: Array[Vector2] = []
		if n % 2:
			line.assign(way[3])
		results[n] = _bot(Tuning.new(), way[1], way[2], line), 4)
	WorkerThreadPool.wait_for_group_task_completion(group)
	for n in 2:
		var road := results[n * 2]
		var cut := results[n * 2 + 1]
		print("Shortcut, %s: road %.2f s, cut %.2f s, hits %d" % [ways[n][0], road.time, cut.time, cut.HIT])
		_check(cut.respawns == 0 and cut.progress == road.progress, ways[n][0] + " should count as driven")
		_check(road.time - cut.time > 0.2 and road.time - cut.time < 2.0, ways[n][0] + " should save up to 2 s")


## Off the crane, only a jump that is straight and turned in the air is worth it.
func _test_crane_jump() -> void:
	var clean := _crane_jump(0.0, 1.0)
	var road := 5.8 # Seconds along the road between the same places.
	print("Crane jump: turned %.1f s, not turned %.1f s, crooked %.1f and %.1f s" % [clean, _crane_jump(0.0, 0.0), _crane_jump(-12.0, 1.0), _crane_jump(12.0, 1.0)])
	_check(clean < road - 1.0, "a good jump off the crane should save time")
	_check(_crane_jump(0.0, 0.0) > clean + 0.5, "a jump without turning should cost time")
	_check(_crane_jump(-12.0, 1.0) > road and _crane_jump(12.0, 1.0) > road, "a crooked jump should be slower than the road")


## Seconds from the arm to the dam road, leaving `off` degrees askew and steering left for `turning` s in the air.
func _crane_jump(off: float, turning: float) -> float:
	var car := _car_at(290)
	car.x = 502.0
	car.z = 204.0
	car.height = 27.0
	car.heading = atan2(-42.0, 9.0) + deg_to_rad(off)
	car.vx = cos(car.heading) * 50.0
	car.vz = sin(car.heading) * 50.0
	var air := 0.0
	var landed := false
	while car.time < 10.0 and Vector2(car.x - 440.0, car.z - 116.0).length() > 14.0:
		var goal := (car.index + 8) % _track.count
		var error := wrapf(atan2(_track.zs[goal] - car.z, _track.xs[goal] - car.x) - atan2(car.vz, car.vx) - car.slip * 0.6, -PI, PI)
		var steer := signf(error) if absf(error) > 0.08 else 0.0
		if not landed:
			steer = -1.0 if air > 0.0 and air < turning else 0.0
		air += Driving.DT if car.in_air else 0.0
		Driving.step(car, steer, false, _track, Tuning.new())
		landed = landed or air > 0.5 and not car.in_air
	return car.time


## The way back is offered only when the car is stuck, far away or missed a key gate.
func _test_way_back() -> void:
	var pen := OpenField.new()
	var car := _car_at(40)
	car.height = 0.0
	for k in 12:
		pen.add_obstacle(car.x + cos(k * PI / 6.0) * 4.0, car.z + sin(k * PI / 6.0) * 4.0, 1.2)
	for k in 240:
		Driving.step(car, 0.0, false, pen, Tuning.new())
	_check(not Driving.needs_respawn(car), "no help after only 2 s")
	for k in 120:
		Driving.step(car, 0.0, false, pen, Tuning.new())
	_check(Driving.needs_respawn(car), "a stuck car should be offered the way back")
	Driving.respawn(car, _track)
	_check(not Driving.needs_respawn(car), "respawn should clear the offer")

	car = _car_at(100)
	car.x = 250.0
	car.z = 210.0
	car.height = _track.ground(car.x, car.z)
	for k in 30:
		Driving.step(car, 0.0, false, _track, Tuning.new())
	_check(Driving.needs_respawn(car), "a car far from the road should be offered the way back")

	car = _car_at(80)
	car.progress = 2
	car.x = Track.BOUNDS.end.x + 1.0
	Driving.step(car, 0.0, false, _track, Tuning.new())
	_check(car.index == _track.gates[2], "leaving the world should respawn at the last gate")


func _test_no_charge_in_air() -> void:
	var car := _car_at(40, 50.0)
	car.height += 5.0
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
			car.height = _track.heights[stop] if stop is int else car.height
			car.events.clear()
			Driving._pass_gates(car, x, z, _track)
			laps += car.events.count(CarState.Event.LAP)
	return laps


func _test_gates() -> void:
	var whole := range(3, _track.count) + [0, 1, 2]
	var car := _car_at(2)
	_check(_carry(car, whole + whole) == 2, "two full laps should count as 2")

	car = _car_at(2)
	_check(_carry(car, range(3, _track.key_gates[1] + 4) + range(_track.key_gates[2] - 4, _track.count) + [0, 1, 2]) == 1, "a shortcut between key gates should count")

	car = _car_at(2)
	_carry(car, range(3, _track.gates[1] + 4) + range(_track.gates[9] - 4, _track.gates[10] + 4))
	_check(car.missed, "cutting past a key gate should be reported")
	_carry(car, range(_track.gates[10] + 4, _track.count - 20))
	_check(car.missed, "a missed key gate should stay reported")
	_check(_carry(car, range(_track.count - 20, _track.count) + [0, 1, 2]) == 0, "a lap without a key gate should not count")
	Driving.respawn(car, _track)
	_check(car.index in _track.gates and car.index < _track.key_gates[1] and not car.missed, "respawn should go back to the last gate that counted")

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
	var back := range(_track.count - 1, _track.gates[-2] - 4, -1)
	_check(_carry(car, back + range(_track.gates[-2] - 3, _track.count) + [0, 1, 2]) == 0, "going back and over the finish again should not count")


func _test_obstacle() -> void:
	var field := OpenField.new()
	var car := _car_at(40, 50.0)
	car.height = 0.0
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
	var car := _car_at(130)
	car.x = _track.xs[330]
	car.z = _track.zs[330]
	car.height = _track.ground(car.x, car.z)
	for k in 20:
		Driving.step(car, 0.0, false, _track, Tuning.new())
	_check(not car.off_road and absi(car.index - 330) < 4, "road should be recognised after a shortcut")
