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
var _desert := DesertTrack.new()


func _init() -> void:
	_test_drift_starts_late_and_runs_out()
	_test_nearest(Track)
	_test_nearest(DesertTrack)
	_test_bot_laps(Track)
	_test_bot_laps(DesertTrack)
	_test_bridge()
	_test_leap()
	_test_ridge()
	_test_walls()
	_test_cliffs()
	_test_two_levels()
	_test_shortcuts()
	_test_crane_jump()
	_test_way_back()
	_test_no_charge_in_air()
	_test_nitro_limits()
	_test_gates()
	_test_obstacle()
	_test_touching_cars()
	_test_push_over_the_finish()
	_test_race()
	_test_ghost()
	_test_shared_race()
	_test_rejoins_the_road_far_ahead()
	_test_training_ground()
	print("FAILED: %d" % _failures if _failures else "All tests passed")
	quit(1 if _failures else 0)


func _check(ok: bool, message: String) -> void:
	if not ok:
		_failures += 1
		printerr("FAIL: " + message)


func _car_at(index: int, speed := 0.0, back := 0.0, track := _track) -> CarState:
	var car := CarState.new(track, Tuning.new())
	car.heading = track.direction(index)
	car.x = track.xs[index] - cos(car.heading) * back
	car.z = track.zs[index] - sin(car.heading) * back
	track.nearest(car.x, car.z, index)
	car.index = track.near_index
	car.height = track.ground(car.x, car.z, track.heights[index])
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


## The search jumps over far segments. It should find what a look at each of them finds.
func _test_nearest(map: GDScript) -> void:
	var track: Track = map.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for n in 1500:
		var hint := rng.randi_range(-30, track.count + 30)
		var i := posmod(hint + rng.randi_range(-30, 30), track.count)
		var far := 300.0 if n % 3 == 0 else 15.0
		var at := Vector2(track.xs[i] + rng.randf_range(-far, far), track.zs[i] + rng.randf_range(-far, far))
		var best := INF
		for k in range(hint - Track.SEARCH, hint + Track.SEARCH + 1):
			var a := Vector2(track.xs[posmod(k, track.count)], track.zs[posmod(k, track.count)])
			var b := Vector2(track.xs[posmod(k + 1, track.count)], track.zs[posmod(k + 1, track.count)])
			best = minf(best, at.distance_to(Geometry2D.get_closest_point_to_segment(at, a, b)))
		track.nearest(at.x, at.y, hint)
		_check(absf(track.near_distance - best) < 0.01, "the nearest road should be %.2f m away, not %.2f" % [best, track.near_distance])


## One thread per car, each with its own track.
func _test_bot_laps(map: GDScript) -> void:
	var results: Array[Dictionary] = []
	results.resize(Cars.LIST.size())
	var group := WorkerThreadPool.add_group_task(func(n: int) -> void: results[n] = _bot(map, Cars.tuning(Cars.LIST[n]), n), results.size())
	WorkerThreadPool.wait_for_group_task_completion(group)
	var averages: Array[float] = []
	var length: float = map.new().count * Track.STEP
	for n in results.size():
		var name: String = Cars.LIST[n].name
		var laps: Array = results[n].laps
		for key: String in Cars.LIST[n].tuning:
			_check(key in Tuning.new(), "%s sets an unknown value: %s" % [name, key])
		print("%s, %s: %s" % [map.get_global_name(), name, results[n]])
		_check(laps.size() == 3, name + " should finish 3 laps in 170 s")
		if laps.size() == 3:
			averages.append((laps[0] + laps[1] + laps[2]) / 3.0)
			_check(length / averages[-1] > 46.0 and length / averages[-1] < 61.0, name + " should average 46 to 61 m/s")
		_check(results[n].JUMP >= 3 and results[n].BOOST >= 3, name + " should jump and boost")
	_check(averages.max() < averages.min() * 1.06, "no car should be more than 6% slower than another")


## The bot of the game drives 3 laps along the road, or once through `line` instead of the road where given.
func _bot(map: GDScript, tuning: Tuning, lane: int, from := 2, to := -1, line: Array[Vector2] = []) -> Dictionary:
	var track: Track = map.new()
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
	for k in 120 * 170:
		var wish := Bot.follow(car, track, lane)
		if next < line.size():
			wish = Bot.towards(car, line[next])
			if line[next].distance_to(Vector2(car.x, car.z)) < 14.0:
				next += 1
		Driving.step(car, wish.x, to < 0 and wish.y > 0.0, track, tuning)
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


## The road of the desert jumps over itself. A slow car drops into the slot canyon and comes back at the last gate.
func _test_leap() -> void:
	var edge := range(_desert.count).find_custom(_desert.is_over_river)
	for speed: float in [20.0, 47.0, 62.0]:
		var car := _car_at(edge - 20, speed, 0.0, _desert)
		car.progress = _desert.gates.find_custom(func(i: int) -> bool: return i > edge - 20) - 1
		var tuning := Tuning.new()
		tuning.top_speed = speed
		var fell := false
		while car.index < edge + 25 and car.time < 5.0 and not fell:
			Driving.step(car, Bot.follow(car, _desert, 1).x, false, _desert, tuning)
			fell = car.index < edge - 21
		print("Leap at %d m/s: %s" % [speed, "fell" if fell else "over"])
		_check(fell == (speed == 20.0), "only a slow car should fall into the slot canyon")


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


## Each shortcut counts and saves something, for the slowest car on grass.
func _test_shortcuts() -> void:
	var near := func(track: Track, x: float, z: float) -> int:
		return range(track.count).reduce(func(best: int, i: int) -> int:
			return i if Vector2(track.xs[i] - x, track.zs[i] - z).length() < Vector2(track.xs[best] - x, track.zs[best] - z).length() else best)
	var ways := [
		["crane", Track, near.call(_track, 479, 322), near.call(_track, 440, 112), [Vector2(475, 268), Vector2(480, 240), Vector2(490, 226), Vector2(502, 204), Vector2(516, 138), Vector2(496, 90)]],
		["trail", Track, near.call(_track, 78, 154), near.call(_track, 160, 384), [Vector2(121, 172), Vector2(131, 190), Vector2(133, 215), Vector2(125, 244), Vector2(125, 272), Vector2(115, 300), Vector2(114, 326), Vector2(110, 350)]],
		["pipeline", DesertTrack, near.call(_desert, 578, 354), near.call(_desert, 376, 298), [Vector2(572, 314), Vector2(556, 303), Vector2(530, 303), Vector2(490, 303), Vector2(450, 303), Vector2(425, 303), Vector2(400, 297)]],
		["salt", DesertTrack, near.call(_desert, 116, 180), near.call(_desert, 118, 414), [Vector2(74, 192), Vector2(62, 216), Vector2(61, 250), Vector2(59, 290), Vector2(59, 335), Vector2(60, 378), Vector2(70, 404)]],
	]
	var results: Array[Dictionary] = []
	results.resize(ways.size() * 2)
	var group := WorkerThreadPool.add_group_task(func(n: int) -> void:
		var way: Array = ways[n / 2]
		var line: Array[Vector2] = []
		if n % 2:
			line.assign(way[4])
		results[n] = _bot(way[1], Tuning.new(), 1, way[2], way[3], line), results.size())
	WorkerThreadPool.wait_for_group_task_completion(group)
	for n in ways.size():
		var road := results[n * 2]
		var cut := results[n * 2 + 1]
		print("Shortcut, %s: road %.2f s, cut %.2f s, hits %d" % [ways[n][0], road.time, cut.time, cut.HIT])
		_check(cut.respawns == 0 and cut.progress == road.progress, ways[n][0] + " should count as driven")
		_check(road.time - cut.time > 0.2, ways[n][0] + " should save time")


## Only a jump off the end of the crane, turned in the air, gets through the wood.
func _test_crane_jump() -> void:
	const ROAD := 5.8 # Seconds along the road between the same places.
	const START := Vector2(502, 204)
	for off: float in [-2.0, 1.0, 4.0]:
		var turned := _crane_jump(START, off, 1.0)
		var straight := _crane_jump(START, off, 0.0)
		print("Crane jump, %+d degrees: turned %.1f s, not turned %.1f s" % [off, turned.x, straight.x])
		_check(turned.y == 0 and turned.x < ROAD - 0.3, "a turned jump should be clean and save time")
		_check(straight.x > turned.x + 1.2, "a jump without turning should cost the gain")
	for beside: Vector2 in [Vector2(500, 182), Vector2(512, 185)]: # Half way along the arm.
		_check(_crane_jump(beside, 0.0, 1.0).x > ROAD + 2.0, "a car that leaves the arm early should not get through")


## Seconds from the arm to the dam road and trees hit, `off` degrees askew and steering left for `turning` s in the air.
func _crane_jump(from: Vector2, off: float, turning: float) -> Vector2:
	var car := _car_at(290)
	car.x = from.x
	car.z = from.y
	car.height = 27.0
	car.heading = atan2(-61.0, 13.0) + deg_to_rad(off)
	car.vx = cos(car.heading) * 50.0
	car.vz = sin(car.heading) * 50.0
	var air := 0.0
	var landed := false
	var hits := 0
	while car.time < 10.0 and Vector2(car.x - 440.0, car.z - 112.0).length() > 14.0:
		var goal := (car.index + 8) % _track.count
		var steer := Bot.towards(car, Vector2(_track.xs[goal], _track.zs[goal])).x
		if not landed:
			steer = -1.0 if air > 0.0 and air < turning else 0.0
		air += Driving.DT if car.in_air else 0.0
		Driving.step(car, steer, false, _track, Tuning.new())
		hits += car.events.count(CarState.Event.HIT)
		landed = landed or air > 0.5 and not car.in_air
	return Vector2(car.time, hits)


## The way back is offered only when the car is stuck, far away or missed a key gate.
func _test_way_back() -> void:
	var pen := OpenField.new()
	var car := _car_at(40)
	car.height = 0.0
	for k in 12:
		pen.add_obstacle(car.x + cos(k * PI / 6.0) * 4.0, car.z + sin(k * PI / 6.0) * 4.0, 1.2)
	for k in 120:
		Driving.step(car, 0.0, false, pen, Tuning.new())
	_check(not Driving.needs_respawn(car), "no help after only 1 s")
	for k in 120:
		Driving.step(car, 0.0, false, pen, Tuning.new())
	_check(Driving.needs_respawn(car), "a stuck car should be offered the way back within 2 s")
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
	var ahead_way := Vector2.from_angle(car.heading)
	field.add_obstacle(ahead.x, ahead.y, 1.0)
	var hits := 0
	var closest := INF
	var back := 0.0
	for k in 240:
		Driving.step(car, 0.0, false, field, Tuning.new())
		hits += car.events.count(CarState.Event.HIT)
		if CarState.Event.HIT in car.events:
			back = -Vector2(car.vx, car.vz).dot(ahead_way)
		closest = minf(closest, Vector2(car.x, car.z).distance_to(ahead))
	_check(hits > 0 and closest > 1.9, "car should hit the obstacle and not enter it")
	_check(back < 0.1, "a head-on hit should not throw the car back")
	_check(car.speed() > 20.0, "car should get away from the obstacle by itself")


func _test_rejoins_the_road_far_ahead() -> void:
	var car := _car_at(130)
	car.x = _track.xs[330]
	car.z = _track.zs[330]
	car.height = _track.ground(car.x, car.z)
	for k in 20:
		Driving.step(car, 0.0, false, _track, Tuning.new())
	_check(not car.off_road and absi(car.index - 330) < 4, "road should be recognised after a shortcut")


## Two cars rub side by side, then one runs into the other from behind.
func _test_touching_cars() -> void:
	var field := OpenField.new()
	for case: Array in [[0.0, 1.6, 50.0, 0.05], [-7.0, 0.0, 30.0, 0.0]]: # Metres ahead and beside, speed, steering of the second.
		var a := _car_at(40, 50.0)
		var b := _car_at(40, case[2])
		a.height = 0.0
		b.height = 0.0
		b.x += -cos(b.heading) * case[0] - sin(b.heading) * case[1]
		b.z += -sin(b.heading) * case[0] + cos(b.heading) * case[1]
		b.heading -= case[3]
		var cars: Array[CarState] = [a, b]
		var slowest := INF
		var strongest := 0.0
		for k in 120:
			for car in cars:
				Driving.step(car, 0.0, false, field, Tuning.new())
			var before := Vector2(a.vx, a.vz)
			Driving.touch(cars, field)
			strongest = maxf(strongest, before.distance_to(Vector2(a.vx, a.vz)))
			slowest = minf(slowest, a.speed())
		var gap := Vector2(a.x, a.z).distance_to(Vector2(b.x, b.z))
		print("Touch: %.1f m apart, slowest %.1f m/s, strongest push %.1f m/s" % [gap, slowest, strongest])
		_check(gap > 1.8, "touching cars should come apart")
		_check(strongest < 4.0, "no single push should be strong")
		if case[0] == 0.0:
			_check(slowest > 49.0, "rubbing should not cost speed")


## A gate counts also when another car pushes this one over it.
func _test_push_over_the_finish() -> void:
	var lost := 0
	for n in 40:
		var cars: Array[CarState] = [_car_at(0, 45.0, 3.0 + n * 0.01), _car_at(0, 52.0, 6.0 + n * 0.01)]
		for car in cars:
			car.progress = _track.gates.size() - 1
			car.furthest = car.progress
		var laps := 0
		for k in 40:
			for car in cars:
				Driving.step(car, 0.0, false, _track, Tuning.new())
			Driving.touch(cars, _track)
			for car in cars:
				laps += car.events.count(CarState.Event.LAP)
		lost += 2 - laps
	_check(lost == 0, "%d of 80 laps were lost by a push at the finish" % lost)


func _test_race() -> void:
	var cars: Array[CarState] = [CarState.new(_track, Tuning.new()), CarState.new(_track, Tuning.new()), CarState.new(_track, Tuning.new())]
	var race := Race.new(cars, _track)
	_check(not race.has_started() and cars[0].index > _track.count - 7 and cars[0].index < _track.count, "cars should wait behind the line")
	race.tick(Race.COUNTDOWN)
	_check(race.has_started(), "the race should start after the countdown")
	var car := _car_at(_track.gates[5], 0.0, 1.0)
	car.progress = 5
	_check(race._distance(car, _track) < _track.gates[5], "a car just behind its last gate should not gain a lap")
	_check(race.order(cars, _track)[2] == 0, "the player should start last")
	var grid: Array[CarState] = []
	for i in 8:
		grid.append(CarState.new(_track, Tuning.new()))
	_check(Race.new(grid, _track).order(grid, _track) == [1, 2, 3, 4, 5, 6, 7, 0], "the order at the start should be that of the grid")
	var whole := range(_track.count - 2, _track.count) + range(0, _track.count)
	for n in Race.LAPS:
		race.tick(30.0 + n)
		_check(race.lap(1, cars, _track) == n + 1, "laps should count from 1")
		_carry(cars[1], whole + [0, 1, 2])
		cars[1].events.assign([CarState.Event.LAP])
		race.close_laps(cars, _track)
		_check(race.has_finished(1) == (n == Race.LAPS - 1), "a race should last %d laps" % Race.LAPS)
	_check(race.finishes[1] == 93.0 and race.best_laps[1] == 30.0, "times should add up")
	_check(race.order(cars, _track)[0] == 1 and race.lap(1, cars, _track) == Race.LAPS, "the first to finish should win")


func _test_ghost() -> void:
	var ghost := Ghost.new()
	for n in 121: # One second, a metre every step.
		ghost.record(n / 120.0, Vector4(n, 0, 0, 0), n >= 60)
	_check(ghost.poses.size() == 31, "a ghost should keep 30 poses a second, not %d" % ghost.poses.size())
	_check(absf(ghost.at(0.51).x - 61.2) < 1.0, "a ghost should be where the player was")
	_check(ghost.at(-3.0).x == 0.0 and ghost.at(9.0).x == 120.0, "a ghost should wait at the start and stop at the end")
	_check(not ghost.is_boosting(-3.0) and not ghost.is_boosting(0.4) and ghost.is_boosting(0.6) and not ghost.is_boosting(9.0), "a ghost should boost where the player did")


## Cars stay in, fly from ramp to ramp, are slower in the field and are helped only when stuck.
func _test_training_ground() -> void:
	var place := TrainingGround.new()
	var middle := TrainingGround.MIDDLE
	var start := func(x: float, z: float, heading: float, speed: float) -> CarState:
		var new_car := CarState.new(place, Tuning.new())
		new_car.index = 0
		new_car.x = middle.x + x
		new_car.z = middle.y + z
		new_car.heading = heading
		new_car.vx = cos(heading) * speed
		new_car.vz = sin(heading) * speed
		return new_car
	for n in 64:
		var car: CarState = start.call(0.0 if n % 2 else 210.0, -8.0, n * TAU / 64.0, 53.0)
		var furthest := 0.0
		for k in 120 * 8:
			Driving.step(car, 0.0, k % 240 == 0, place, Tuning.new())
			furthest = maxf(furthest, place.outside(car.x, car.z))
		_check(furthest < TrainingGround.VERGE + 1.0, "the bank should keep cars in, way %d" % n)
	for side: float in [-1.0, 1.0]:
		var car: CarState = start.call(75.0 - side * 45.0, 45.0, 0.0 if side > 0.0 else PI, 50.0)
		var lowest := INF
		for k in 200:
			Driving.step(car, 0.0, false, place, Tuning.new())
			if absf(car.x - middle.x - 75.0) < 10.0:
				lowest = minf(lowest, car.height)
		_check(lowest > 1.5, "a fast car should clear the gap between the ramps")
	var concrete: CarState = start.call(-100.0, 30.0, 0.0, 50.0)
	var dirt: CarState = start.call(75.0, -22.0, 0.0, 50.0)
	for k in 90:
		Driving.step(concrete, 0.0, false, place, Tuning.new())
		Driving.step(dirt, 0.0, false, place, Tuning.new())
	_check(dirt.off_road and not concrete.off_road and dirt.speed() < concrete.speed() - 5.0, "dirt should be slower than concrete")
	# Twice around the clay loop: drifts charge nitro and nothing stops the car.
	var a := place.loop[0]
	var racer: CarState = start.call(a.x, a.y, PI / 2.0, 30.0)
	var next := 1
	var wide := 0
	var steps := 0
	while next < place.loop.size() * 2 and steps < 120 * 60:
		steps += 1
		var aim := place.loop[(next + 2) % place.loop.size()]
		if Vector2(middle.x + place.loop[next % place.loop.size()].x - racer.x, middle.y + place.loop[next % place.loop.size()].y - racer.z).length() < 16.0:
			next += 1
		Driving.step(racer, Bot.towards(racer, middle + Vector2(aim.x, aim.y)).x, false, place, Tuning.new())
		wide += int(racer.off_road)
	print("Clay loop: %.1f s a lap, %.1f nitro, %d%% off it" % [steps / 240.0, racer.nitro, 100 * wide / steps])
	_check(steps < 120 * 40 and racer.nitro >= 1.0 and wide < steps / 5, "the clay loop should be driven in drifts")
	var lost: CarState = start.call(420.0, 10.0, PI, 5.0) # Gone wide, in the hollow.
	for k in 120 * 5:
		Driving.step(lost, 0.0, false, place, Tuning.new())
		if lost.on_dirt:
			break
	_check(lost.on_dirt, "a car should get out of the hollow by itself")


## Two phones: a saved car goes on exactly as the first one, and both agree on the grid and the clock.
func _test_shared_race() -> void:
	var tuning := Tuning.new()
	var car := _car_at(40, 50.0)
	for k in 200:
		Driving.step(car, 1.0, false, _track, tuning)
	var copy := CarState.new(_track, tuning)
	copy.restore(car.save())
	for k in 200:
		Driving.step(car, -1.0, k == 0, _track, tuning)
		Driving.step(copy, -1.0, k == 0, _track, tuning)
	_check(car.save() == copy.save(), "a restored car should drive on exactly as the saved one")
	for property in car.get_property_list():
		if property.usage & PROPERTY_USAGE_SCRIPT_VARIABLE:
			_check(property.name in CarState.KEPT or property.name == "events", "%s of a car should be kept" % property.name)

	var mine: Array[CarState] = [_car_at(0), _car_at(0), _car_at(0)]
	var theirs: Array[CarState] = [_car_at(0), _car_at(0), _car_at(0)]
	var race := Race.new(mine, _track, [2, 0, 1])
	Race.new(theirs, _track, [0, 1, 2])
	for i in 3:
		_check(mine[i].pose() == theirs[[2, 0, 1][i]].pose(), "both phones should line up the cars alike")
	race.agree(5.0)
	_check(race.time == 5.0, "a clock far off should jump")
	race.agree(5.1)
	_check(race.time > 5.0 and race.time < 5.05, "a clock nearly right should ease")
	race.finishes[2] = 90.0
	race.withdraw(1)
	mine.remove_at(1)
	_check(race.order(mine, _track) == [1, 0], "the others should keep their results when a car leaves")


## Gorges and cliffs: a car cannot creep up at an angle, and below the pipeline it is not on it.
func _test_cliffs() -> void:
	for place: Array in [[_desert, Vector2(325, 225)], [_track, Vector2(560, 290)]]:
		var track: Track = place[0]
		for k in 96:
			var car := _car_at(0, 0.0, 0.0, track)
			car.x = place[1].x
			car.z = place[1].y
			car.height = track.ground(car.x, car.z)
			car.index = range(track.count).reduce(func(a: int, b: int) -> int:
				return a if Vector2(track.xs[a], track.zs[a]).distance_to(place[1]) < Vector2(track.xs[b], track.zs[b]).distance_to(place[1]) else b)
			car.heading = k * TAU / 96.0
			var climbed := 0.0
			for n in 600:
				var height := car.height
				Driving.step(car, (k % 3 - 1) * 0.25, false, track, Tuning.new())
				var rise := Vector2(track.terrain(car.x + 0.5, car.z) - track.terrain(car.x - 0.5, car.z), track.terrain(car.x, car.z + 0.5) - track.terrain(car.x, car.z - 0.5)).length()
				if car.off_road and not car.in_air and rise > Driving.WALL:
					climbed += maxf(0.0, car.height - height)
			_check(climbed < 2.5, "a car should not climb %.1f m of cliff from %s" % [climbed, place[1]])
	var middle := (DesertTrack.PIPE_FROM + DesertTrack.PIPE_TO) / 2.0
	_check(_desert.is_on_deck(middle.x, middle.z, middle.y) and not _desert.is_on_deck(middle.x, middle.z, 0.0), "only a car up there should be on the pipeline")
	var before := 158 # Where the pipeline leaves the road.
	var fallen := _car_at(before, 0.0, 0.0, _desert)
	fallen.progress = _desert.gates.find_custom(func(i: int) -> bool: return i > before) - 1
	fallen.x = middle.x
	fallen.z = middle.z
	fallen.height = middle.y - 4.0
	fallen.in_air = true
	for n in 120:
		Driving.step(fallen, 0.0, false, _desert, Tuning.new())
	_check(fallen.strayed == 0.0 and not fallen.off_road, "a car that falls off the pipeline should be back on the road")


## The rock between the road out of town and the gorge lets nobody through, wherever they try.
func _test_ridge() -> void:
	for i in range(8, 130, 3): # Further on it is the inside of one bend.
		var car := _car_at(i, 50.0, 0.0, _desert)
		var aim: int = range(165, 262).reduce(func(a: int, b: int) -> int:
			return a if Vector2(_desert.xs[a] - car.x, _desert.zs[a] - car.z).length() < Vector2(_desert.xs[b] - car.x, _desert.zs[b] - car.z).length() else b)
		var through := false
		for n in 600:
			Driving.step(car, Bot.towards(car, Vector2(_desert.xs[aim], _desert.zs[aim])).x, false, _desert, Tuning.new())
			through = through or Vector2(car.x - _desert.xs[aim], car.z - _desert.zs[aim]).length() < 12.0
		_check(not through, "no way should lead from segment %d over the ridge" % i)
