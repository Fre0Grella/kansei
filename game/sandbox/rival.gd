extends RefCounted
## A car that somebody drives on another phone. That phone decides where it is; between two messages it is
## driven on here, so that it moves smoothly and can be leaned on.

const CarModel := preload("res://sandbox/car_model.gd")
const HEAD := 4 # Race time, steering, finish and best lap come before the state of the car.
const LONGEST_WAY := 0.25 # Seconds driven on at once, after a late message.

var id: int
var steer := 0.0
var offset := Vector4.ZERO # From where it is to where it is drawn: a correction shows as a drift, not as a jump.


func _init(player: int) -> void:
	id = player


## A car and a paint that exist.
static func is_slot(slot: Variant) -> bool:
	return slot is Vector2i and Rect2i(0, 0, Cars.LIST.size(), CarModel.PAINTS.size()).has_point(slot)


## What the player's phone tells the others.
static func write(race: Race, steering: float, car: CarState) -> PackedFloat64Array:
	return PackedFloat64Array([race.time, steering, race.finishes[0], race.best_laps[0]]) + car.save()


static func is_state(state: PackedFloat64Array) -> bool:
	if state.size() != HEAD + CarState.KEPT.size() or is_nan(state[2]) or is_nan(state[3]):
		return false
	for n in state.size():
		if n not in [2, 3] and not absf(state[n]) < 1e5: # Neither of these two exists before the first lap.
			return false
	return true


## Puts car number `i` where its phone says, then drives it on to the present.
func hear(state: PackedFloat64Array, i: int, race: Race, car: CarState, track: Track, tuning: Tuning) -> void:
	steer = clampf(state[1], -1.0, 1.0)
	race.finishes[i] = state[2]
	race.best_laps[i] = state[3]
	var before := car.pose()
	car.restore(state.slice(HEAD))
	car.index = posmod(car.index, track.count)
	if race.has_started():
		for n in roundi(clampf(race.time - maxf(state[0], 0.0), 0.0, LONGEST_WAY) / Driving.DT):
			Driving.step(car, steer, false, track, tuning)
	offset += before - car.pose()
	if Vector2(offset.x, offset.z).length() > 12.0: # Put back on the road.
		offset = Vector4.ZERO


func fade(delta: float) -> Vector4:
	offset *= exp(-8.0 * delta)
	return offset
