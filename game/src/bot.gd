class_name Bot
## Steers a car without a player. Both answers are Vector2(steering, 1 to fire the nitro).


## Along the road, in one of four lanes.
static func follow(car: CarState, track: Track, lane: int) -> Vector2:
	var goal := (car.index + 7) % track.count
	var across := (lane % 4 - 1.5) * 2.2
	var way := track.direction(goal)
	var wish := towards(car, Vector2(track.xs[goal] - sin(way) * across, track.zs[goal] + cos(way) * across))
	if absf(wrapf(track.direction((car.index + 24) % track.count) - way, -PI, PI)) > 0.9: # No nitro into a sharp bend.
		wish.y = 0.0
	return wish


static func towards(car: CarState, aim: Vector2) -> Vector2:
	var travel := atan2(car.vz, car.vx) if car.speed() > 0.1 else car.heading
	var error := wrapf(atan2(aim.y - car.z, aim.x - car.x) - travel - car.slip * 0.5, -PI, PI)
	return Vector2(signf(error) if absf(error) > 0.08 else 0.0, 1.0 if absf(error) < 0.2 else 0.0)
