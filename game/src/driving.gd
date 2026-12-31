class_name Driving
## Moves a car by one fixed step. Design: docs/design/driving.md

const DT := 1.0 / 120.0
const GRAVITY := 25.0  ## Stronger than real, so jumps feel snappy.
const MAX_STEP := 0.5  ## Higher steps in the ground stop the car.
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
		car.grip += (_wanted_grip(car, steer, tuning) - car.grip) * _ease(tuning.grip_change)
		travel += car.slip * _ease(car.grip)
		speed = _grounded_speed(car, speed, tuning)
	car.vx = cos(travel) * speed
	car.vz = sin(travel) * speed
	_move(car, track)

	track.nearest(car.x, car.z, car.index)
	car.off_road = track.near_distance > Track.WIDTH / 2.0
	car.index = track.near_index
	if track.near_distance > Track.LIMIT:
		_hit_barrier(car, speed, track)

	# Sectors must be passed in order, so a shortcut does not count as a lap.
	var sector := track.sector(car.index)
	if sector == (car.sector + 1) % Track.SECTORS:
		car.sector = sector
		if sector == 0:
			car.events.append(CarState.Event.LAP)


static func _wanted_grip(car: CarState, steer: float, tuning: Tuning) -> float:
	if steer != 0.0:
		return tuning.drift_grip
	return tuning.exit_grip if absf(car.slip) > 0.1 else tuning.planted_grip


static func _grounded_speed(car: CarState, speed: float, tuning: Tuning) -> float:
	var boosting := car.boost_left > 0.0
	var target := tuning.top_speed * (tuning.boost_factor if boosting else 1.0) \
		* (tuning.verge_factor if car.off_road else 1.0)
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
	var ground := track.ground(x, z)
	if ground - car.height > MAX_STEP: # The back of a ramp is a wall.
		car.vx *= -0.3
		car.vz *= -0.3
		car.charge_lock = 0.5
		car.events.append(CarState.Event.HIT)
		return
	car.x = x
	car.z = z
	var falling := car.climb - GRAVITY * DT
	var height := car.height + falling * DT
	if height > ground + 0.001:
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
			car.climb = minf((ground - car.height) / DT, car.speed() * MAX_LAUNCH)
		car.in_air = false
		car.height = ground


static func _hit_barrier(car: CarState, speed: float, track: Track) -> void:
	var nx := (car.x - track.near_x) / track.near_distance
	var nz := (car.z - track.near_z) / track.near_distance
	var into := car.vx * nx + car.vz * nz
	car.x = track.near_x + nx * Track.LIMIT
	car.z = track.near_z + nz * Track.LIMIT
	if into > 0.0:
		var keep := 1.0 - 0.5 * into / maxf(speed, 0.1) # A scrape costs little, a head-on hit a lot.
		car.vx = (car.vx - nx * into * 1.3) * keep
		car.vz = (car.vz - nz * into * 1.3) * keep
		if into > 6.0:
			car.charge_lock = 0.5
			car.events.append(CarState.Event.HIT)
	var along := _wrap(track.direction(car.index) - car.heading)
	if absf(along) > PI / 2.0:
		along = _wrap(along + PI)
	car.heading += along * _ease(6.0)


static func _ease(rate: float) -> float:
	return 1.0 - exp(-rate * DT)


static func _wrap(angle: float) -> float:
	return atan2(sin(angle), cos(angle))
