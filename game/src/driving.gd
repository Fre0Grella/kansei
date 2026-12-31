class_name Driving
## Moves a car by one fixed step. Design: docs/design/driving.md

const DT := 1.0 / 120.0
const GRAVITY := 140.0


static func step(car: CarState, steer: float, boost: bool, track: Track, tuning: Tuning) -> void:
	car.events.clear()
	car.time += DT
	car.boost_left = maxf(0.0, car.boost_left - DT)
	car.charge_lock = maxf(0.0, car.charge_lock - DT)
	if boost and car.nitro >= 1.0 and car.boost_left == 0.0:
		car.nitro -= 1.0
		car.boost_left = tuning.boost_time
		car.events.append(CarState.Event.BOOST)

	var in_air := car.height > 0.0
	var speed := car.speed()
	var travel := atan2(car.vz, car.vx) if speed > 0.1 else car.heading

	# The nose turns at once and travel follows late: that delay is the drift.
	var turn := steer * tuning.turn_rate * minf(1.0, 0.35 + speed / 30.0) * (0.35 if in_air else 1.0)
	car.turn += (turn - car.turn) * _ease(12.0)
	car.heading += car.turn * DT
	car.slip = _wrap(car.heading - travel)

	if not in_air:
		travel += car.slip * _ease(tuning.grip)
		speed = _grounded_speed(car, speed, tuning)
	car.vx = cos(travel) * speed
	car.vz = sin(travel) * speed
	car.x += car.vx * DT
	car.z += car.vz * DT
	if in_air:
		_fall(car)

	track.nearest(car.x, car.z, car.index)
	car.off_road = track.near_distance > Track.WIDTH / 2.0
	if not in_air and not car.off_road and tuning.jump_time > 0.0 \
			and car.index < Track.RAMP and track.near_index >= Track.RAMP \
			and track.near_index < Track.RAMP + 4:
		car.climb = GRAVITY * tuning.jump_time / 2.0 * minf(1.0, speed / tuning.top_speed)
		car.height = 0.001
		car.events.append(CarState.Event.JUMP)
	car.index = track.near_index

	if track.near_distance > Track.LIMIT:
		_hit_barrier(car, speed, track)

	# Sectors must be passed in order, so a shortcut does not count as a lap.
	var sector := track.sector(car.index)
	if sector == (car.sector + 1) % Track.SECTORS:
		car.sector = sector
		if sector == 0:
			car.events.append(CarState.Event.LAP)


static func _grounded_speed(car: CarState, speed: float, tuning: Tuning) -> float:
	var boosting := car.boost_left > 0.0
	var target := tuning.top_speed * (tuning.boost_factor if boosting else 1.0) \
		* (tuning.verge_factor if car.off_road else 1.0)
	var rate := tuning.acceleration * (2.0 if boosting else 1.0) if speed < target else 2.5
	speed += (target - speed) * _ease(rate)
	speed -= speed * tuning.drift_drag * absf(sin(car.slip)) * DT
	var angle := absf(car.slip)
	if angle > 0.15 and speed > tuning.top_speed * 0.3 and not car.off_road and car.charge_lock == 0.0:
		car.nitro = minf(3.0, car.nitro + DT / tuning.seconds_per_segment * minf(1.2, angle / 0.5))
	return speed


static func _fall(car: CarState) -> void:
	car.climb -= GRAVITY * DT
	car.height += car.climb * DT
	if car.height <= 0.0:
		car.height = 0.0
		car.climb = 0.0
		car.events.append(CarState.Event.LAND)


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
