class_name Race
extends RefCounted
## Countdown, laps and classification of one race. Design: docs/design/race.md

const LAPS := 3
const COUNTDOWN := 3.0
const ROW := 7.0            ## Metres between the rows of the grid.

var time := -COUNTDOWN      ## Since the start; negative while the lights count down.
var finishes: Array[float] = [] ## Race time of each car, INF until it finishes.
var best_laps: Array[float] = []
var _lap_starts: Array[float] = []


## `grid` has the place of each car; without it the first car, the player's, starts last.
func _init(cars: Array[CarState], track: Track, grid: Array[int] = []) -> void:
	for i in cars.size():
		finishes.append(INF)
		best_laps.append(INF)
		_lap_starts.append(0.0)
		_line_up(cars[i], grid[i] if grid else posmod(i - 1, cars.size()), track)


## Two by two behind the finish line, in the painted boxes.
func _line_up(car: CarState, place: int, track: Track) -> void:
	var at := Vector2(track.xs[0], track.zs[0])
	var i := 0
	var left := ROW * (place / 2 + 1) - 0.5 + 0.8 * (place % 2) # The second of a row a little behind.
	while left > 0.0: # Back along the road.
		i -= 1
		var before := Vector2(track.xs[i], track.zs[i])
		var step := minf(left, at.distance_to(before))
		at = at.move_toward(before, step)
		left -= step
	car.index = track.count + i
	car.heading = track.direction(car.index)
	var side := 3.0 if place % 2 else -3.0
	car.x = at.x - sin(car.heading) * side
	car.z = at.y + cos(car.heading) * side
	car.rest_x = car.x
	car.rest_z = car.z
	car.height = track.ground(car.x, car.z)
	car.progress = -1


func has_started() -> bool:
	return time >= 0.0


func has_finished(i: int) -> bool:
	return finishes[i] < INF


## Moves the clock on. Call it before the cars move, and close_laps() after.
func tick(delta: float) -> void:
	time += delta


## Follows the clock of another phone: small differences fade, large ones go at once.
func agree(other: float) -> void:
	var ahead := other - time
	time += ahead if absf(ahead) > 0.2 else ahead * 0.1


## Forgets a car that left.
func withdraw(i: int) -> void:
	for list: Array[float] in [finishes, best_laps, _lap_starts]:
		list.remove_at(i)


func close_laps(cars: Array[CarState], track: Track) -> void:
	for i in cars.size():
		if CarState.Event.LAP not in cars[i].events or has_finished(i):
			continue
		best_laps[i] = minf(best_laps[i], time - _lap_starts[i])
		_lap_starts[i] = time
		if cars[i].furthest >= LAPS * track.gates.size():
			finishes[i] = time


func lap(i: int, cars: Array[CarState], track: Track) -> int:
	return clampi(maxi(cars[i].furthest, 0) / track.gates.size() + 1, 1, LAPS)


func lap_time(i: int) -> float:
	return maxf(0.0, time - _lap_starts[i])


## Cars from first to last: those that finished by time, then the others by distance.
func order(cars: Array[CarState], track: Track) -> Array[int]:
	var places: Array[int] = []
	places.assign(range(cars.size()))
	var driven := cars.map(_distance.bind(track))
	places.sort_custom(func(a: int, b: int) -> bool:
		if finishes[a] != finishes[b]:
			return finishes[a] < finishes[b]
		return driven[a] > driven[b])
	return places


## Segments driven, counted from the last gate passed. A car can be just behind that gate.
func _distance(car: CarState, track: Track) -> float:
	var total := track.gates.size()
	var gate := track.gates[posmod(car.progress, total)]
	var way := track.direction(car.index)
	var into := (car.x - track.xs[car.index]) * cos(way) + (car.z - track.zs[car.index]) * sin(way)
	return floori(float(car.progress) / total) * track.count + gate + wrapi(car.index - gate, -Track.SEARCH, track.count - Track.SEARCH) + into / Track.STEP
