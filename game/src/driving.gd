class_name Driving
## Moves a car by one fixed step. Design: docs/design/driving.md

const DT := 1.0 / 120.0
const GRAVITY := 25.0  ## Stronger than real, so jumps feel snappy.
const RADIUS := 1.0    ## Of the car, against obstacles.
const HALF_CAR := 1.1  ## From its middle to the circles that touch other cars.
const WALL := 0.7      ## Ground that rises more than this within a metre stops the car.
const HOP := 0.03      ## Smaller drops in one step keep the wheels on the ground.
const STUCK_TIME := 1.5  ## Seconds without getting this many metres away: on grass a free car does 30 m.
const STUCK_REACH := 12.0
const TOO_FAR := 60.0  ## Metres from the road.
const FALLEN := 7.0    ## Metres below it.
const TREETOPS := 6.0  ## A car this high above the ground flies over everything solid.
const BRUSH := 0.4     ## Top speed in undergrowth, compared with grass.
const OIL := 0.4       ## Grip on spilled oil, compared with the road.
const MAX_LAUNCH := 0.15 ## Steepest slope that throws the car up; steeper ones only lift it.


static func step(car: CarState, steer: float, boost: bool, track: Track, tuning: Tuning) -> void:
	car.events.clear()
	car.time += DT
	car.boost_left = maxf(0.0, car.boost_left - DT)
	car.charge_lock = maxf(0.0, car.charge_lock - DT)
	if boost and car.nitro >= 1.0 and car.boost_left == 0.0:
		car.nitro -= 1.0
		car.boost_left = tuning.boost_time
		car.events.append(CarState.Event.BOOST)

	var speed := car.speed()
	var travel := atan2(car.vz, car.vx) if speed > 0.1 else car.heading

	# The nose turns at once and travel follows late: that delay is the drift.
	var turn := steer * tuning.turn_rate * minf(1.0, 0.35 + speed / 30.0) * (0.35 if car.in_air else 1.0)
	car.turn += (turn - car.turn) * _ease(12.0)
	car.heading += car.turn * DT
	car.slip = _wrap(car.heading - travel)

	if not car.in_air:
		var wanted := _wanted_grip(car, steer, tuning)
		if track.is_oil(car.x, car.z):
			wanted *= OIL
			car.charge_lock = 0.5 # The slide that oil gives away fills no nitro.
		car.grip += (wanted - car.grip) * _ease(tuning.grip_change)
		travel += car.slip * _ease(car.grip)
		speed = _grounded_speed(car, speed, tuning)
	car.vx = cos(travel) * speed
	car.vz = sin(travel) * speed
	var from_x := car.x
	var from_z := car.z
	_move(car, track)

	_bump(car, track)
	_pass_gates(car, from_x, from_z, track)

	track.nearest_anywhere(car.x, car.z, car.index, roundi(car.time / DT))
	car.index = track.near_index
	car.strayed = track.near_distance - track.halves[car.index]
	car.on_dirt = car.strayed > 0.0 and track.is_on_logging_track(car.x, car.z)
	if car.on_dirt or car.strayed < 0.0 or track.is_on_deck(car.x, car.z, car.height):
		car.strayed = 0.0
	car.off_road = car.strayed > 0.0
	car.in_brush = car.off_road and track.is_brush(car.x, car.z)
	if car.off_road and track.heights[car.index] - car.height > FALLEN and not track.is_landing(car.x, car.z): # Off the cliff.
		car.strayed = TOO_FAR + 1.0
	car.rest_time += DT
	if Vector2(car.x - car.rest_x, car.z - car.rest_z).length() > STUCK_REACH:
		car.rest_x = car.x
		car.rest_z = car.z
		car.rest_time = 0.0
	if track.is_lost(car.x, car.z, car.height):
		respawn(car, track)


## True when only going back to the last gate helps: there is no reverse gear.
static func needs_respawn(car: CarState) -> bool:
	return car.missed or car.rest_time > STUCK_TIME or car.strayed > TOO_FAR


## Puts the car back on the road at the last gate it passed.
static func respawn(car: CarState, track: Track) -> void:
	car.index = track.gates[posmod(car.progress, track.gates.size())]
	car.x = track.xs[car.index]
	car.z = track.zs[car.index]
	car.heading = track.direction(car.index)
	car.vx = cos(car.heading) * 15.0
	car.vz = sin(car.heading) * 15.0
	car.height = track.ground(car.x, car.z, track.heights[car.index])
	car.climb = 0.0
	car.turn = 0.0
	car.in_air = false
	car.boost_left = 0.0
	car.charge_lock = 0.0
	car.missed = false
	car.strayed = 0.0
	car.rest_time = 0.0


## Gates count only in order. Normal ones may be skipped, key ones may not. Going back
## over the last gate undoes it, so driving around the finish gains nothing.
static func _pass_gates(car: CarState, from_x: float, from_z: float, track: Track) -> void:
	var crossed := track.crossed(from_x, from_z, car.x, car.z, car.height)
	if crossed == 0:
		return
	var total := track.gates.size()
	var last := posmod(car.progress, total)
	var gate := absi(crossed) - 1
	if crossed < 0:
		if gate == last:
			car.progress -= 1
		return
	var ahead := posmod(gate - last, total)
	for k in range(1, ahead):
		if track.gates[(last + k) % total] in track.key_gates:
			if ahead < total / 2: # Otherwise the gate is behind: not a shortcut.
				car.missed = true
			return
	if ahead == 0:
		return
	car.missed = false
	car.progress += ahead
	if car.progress > car.furthest:
		car.furthest = car.progress
		if gate == 0:
			car.events.append(CarState.Event.LAP)


static func _wanted_grip(car: CarState, steer: float, tuning: Tuning) -> float:
	if steer != 0.0:
		return tuning.drift_grip
	return tuning.exit_grip if absf(car.slip) > 0.1 else tuning.planted_grip


static func _grounded_speed(car: CarState, speed: float, tuning: Tuning) -> float:
	var boosting := car.boost_left > 0.0
	var target := tuning.top_speed * (tuning.boost_factor if boosting else 1.0) \
		* (tuning.verge_factor * (BRUSH if car.in_brush else 1.0) if car.off_road else maxf(tuning.dirt_factor, tuning.verge_factor) if car.on_dirt else 1.0)
	var rate := tuning.acceleration * (2.0 if boosting else 1.0) if speed < target else 2.5
	speed += (target - speed) * _ease(rate)
	speed -= speed * tuning.drift_drag * absf(sin(car.slip)) * DT
	speed -= GRAVITY * car.climb / maxf(speed, 1.0) * DT # Uphill slows, downhill speeds up.
	var angle := absf(car.slip)
	if angle > 0.15 and speed > tuning.top_speed * 0.3 and not car.off_road and car.charge_lock == 0.0:
		car.nitro = minf(3.0, car.nitro + DT / tuning.seconds_per_segment * minf(1.2, angle / 0.5))
	return speed


## Moves the car over the ground. It takes off by itself wherever the ground drops
## away faster than gravity pulls the car down.
static func _move(car: CarState, track: Track) -> void:
	var x := car.x + car.vx * DT
	var z := car.z + car.vz * DT
	var speed := maxf(car.speed(), 0.1)
	if track.ground(x + car.vx / speed, z + car.vz / speed, car.height) - car.height > WALL or car.off_road and _climbs_cliff(car, track):
		_hit_wall(car, track)
		return
	var ground := track.ground(x, z, car.height)
	car.x = x
	car.z = z
	var falling := car.climb - GRAVITY * DT
	var height := car.height + falling * DT
	if height > ground + (0.0 if car.in_air else HOP):
		if not car.in_air:
			car.events.append(CarState.Event.JUMP)
		car.in_air = true
		car.climb = falling
		car.height = height
	else:
		if car.in_air:
			car.events.append(CarState.Event.LAND)
			car.climb = 0.0
		else:
			# Eased, so that a small step in the ground does not throw the car like a ramp.
			car.climb += (minf((ground - car.height) / DT, car.speed() * MAX_LAUNCH) - car.climb) * _ease(30.0)
		car.in_air = false
		car.height = ground


## Beside the road a car could creep up a cliff at an angle, where the ground right ahead rises less.
static func _climbs_cliff(car: CarState, track: Track) -> bool:
	if car.in_air:
		return false
	var away := _downhill(car, track)
	return away.length() > WALL * 3.0 and car.vx * away.x + car.vz * away.y < 0.0 # On an even slope the eight add up to three times its rise in a metre.


## Away from all that rises around the car, and longer the more it does.
static func _downhill(car: CarState, track: Track) -> Vector2:
	var away := Vector2.ZERO
	for k in 8:
		var a := k * PI / 4.0
		var rise := clampf(track.ground(car.x + cos(a) * 1.5, car.z + sin(a) * 1.5, car.height) - car.height, 0.0, 2.0)
		away -= Vector2(cos(a), sin(a)) * rise
	return away


## Steep ground, a building or the side of a deck: away from it is downhill.
static func _hit_wall(car: CarState, track: Track) -> void:
	var away := _downhill(car, track)
	var nx := away.x
	var nz := away.y
	var length := sqrt(nx * nx + nz * nz)
	if length < 0.01: # Walls on both sides.
		nx = -cos(car.heading)
		nz = -sin(car.heading)
		length = 1.0
	nx /= length
	nz /= length
	_deflect(car, nx, nz)
	_shove(car, nx, nz, 0.05, 0.0, track) # Without a bounce it would stick to the wall.


## Pushes the car out of solid obstacles.
static func _bump(car: CarState, track: Track) -> void:
	if car.in_air and car.height - track.terrain(car.x, car.z) > TREETOPS:
		return
	for obstacle: Vector3 in track.obstacles_near(car.x, car.z):
		var nx := car.x - obstacle.x
		var nz := car.z - obstacle.y
		var distance := maxf(sqrt(nx * nx + nz * nz), 0.01)
		var depth := obstacle.z + RADIUS - distance
		if depth <= 0.0:
			continue
		nx /= distance
		nz /= distance
		car.x += nx * depth
		car.z += nz * depth
		_deflect(car, nx, nz)


## Turns the car away from something solid; (nx, nz) points away from it.
static func _deflect(car: CarState, nx: float, nz: float) -> void:
	var into := -(car.vx * nx + car.vz * nz)
	if into > 0.0: # Inelastic: the speed into it is gone, the speed along it stays, and nothing bounces back.
		car.vx += nx * into
		car.vz += nz * into
		if into > 6.0:
			car.charge_lock = 0.5
			car.events.append(CarState.Event.HIT)
	var away := _wrap(atan2(nz, nx) - car.heading)
	if absf(away) > PI / 2.0: # The nose slides off instead of pushing on.
		car.heading += (away - signf(away) * PI / 2.0) * _ease(8.0)


## Lets cars lean on each other: they slide apart and even out only the speed at which
## they meet, so rubbing side by side costs nothing.
static func touch(cars: Array[CarState], track: Track) -> void:
	for i in cars.size():
		for j in i:
			var a := cars[i]
			var b := cars[j]
			if absf(a.x - b.x) + absf(a.z - b.z) > 8.0 or absf(a.height - b.height) > 1.5:
				continue
			for end_a: float in [-HALF_CAR, HALF_CAR]: # Each car is two circles, one behind the other.
				for end_b: float in [-HALF_CAR, HALF_CAR]:
					var nx := a.x + cos(a.heading) * end_a - b.x - cos(b.heading) * end_b
					var nz := a.z + sin(a.heading) * end_a - b.z - sin(b.heading) * end_b
					var distance := maxf(sqrt(nx * nx + nz * nz), 0.01)
					if distance >= RADIUS * 2.0:
						continue
					nx /= distance
					nz /= distance
					var apart := (RADIUS * 2.0 - distance) * _ease(10.0)
					var push := maxf(0.0, (b.vx - a.vx) * nx + (b.vz - a.vz) * nz) / 2.0 * _ease(30.0)
					_lean(a, nx, nz, apart, push, track)
					_lean(b, -nx, -nz, apart, push, track)


## A push can carry a car over a gate between two steps, and that counts too.
static func _lean(car: CarState, nx: float, nz: float, apart: float, push: float, track: Track) -> void:
	var from_x := car.x
	var from_z := car.z
	_shove(car, nx, nz, apart, push, track)
	_pass_gates(car, from_x, from_z, track)


## Never into a wall.
static func _shove(car: CarState, nx: float, nz: float, apart: float, push: float, track: Track) -> void:
	car.vx += nx * push
	car.vz += nz * push
	if track.ground(car.x + nx * apart, car.z + nz * apart, car.height) - car.height < WALL:
		car.x += nx * apart
		car.z += nz * apart


static func _ease(rate: float) -> float:
	return 1.0 - exp(-rate * DT)


static func _wrap(angle: float) -> float:
	return atan2(sin(angle), cos(angle))
