extends Camera3D
## Follows the car in a drive, and goes round it on the menu.

const LOOK_AHEAD := Vector3(0.26, 0, 0.16) # Seconds of travel, across and up the screen.
## Camera around the car: turn, angle above it, metres away, metres to the side.
const DRIVING_VIEW := Vector4(0, 0.938, 55.8, 0)
const MENU_VIEW := Vector4(0.65, 0.2, 10.5, -1.7)

var view := MENU_VIEW
var menu_turn := MENU_VIEW.x # Changed with a finger, or by itself.
var menu_spin := 0.12 # Radians per second: once around in 52 s.
var focus := Vector3.ZERO


func _init() -> void:
	fov = 40.0
	far = 1000.0 # The other map is further away.


func follow(car: CarState, at: Vector3, track: Track, delta: float) -> void:
	view.x = wrapf(view.x, -PI, PI) # The short way back after turns with a finger.
	_move(at + Vector3(car.vx, 0, car.vz) * LOOK_AHEAD, DRIVING_VIEW, 3.0, track, delta)


## `aside` leaves room for the entries.
func show_off(car: CarState, aside: bool, track: Track, delta: float) -> void:
	var wanted := Vector4(menu_turn, MENU_VIEW.y, MENU_VIEW.z, MENU_VIEW.w if aside else 0.0)
	_move(Vector3(car.x, car.height + 0.7, car.z), wanted, 8.0 if view.z < 15.0 else 3.0, track, delta)


func _move(target: Vector3, wanted: Vector4, pace: float, track: Track, delta: float) -> void:
	focus = focus.lerp(target, 1.0 - exp(-5.0 * delta))
	view = view.lerp(wanted, 1.0 - exp(-pace * delta))
	position = focus + Basis.from_euler(Vector3(-view.y, view.x, 0)) * Vector3(0, 0, view.z)
	position.y = maxf(position.y, track.terrain(position.x, position.z) + 0.8)
	look_at(focus)
	h_offset = view.w


## The usual turn, or the next one with nothing solid between the camera and the car.
func face(car: CarState, track: Track) -> void:
	menu_turn = MENU_VIEW.x
	for k: int in [0, 1, -1, 2, -2, 3, -3, 4]:
		if is_clear(MENU_VIEW.x + k * PI / 4.0, car, track):
			menu_turn = MENU_VIEW.x + k * PI / 4.0
			return


func is_clear(turn: float, car: CarState, track: Track) -> bool:
	for metres in range(3, int(MENU_VIEW.z) + 2):
		var at := Vector2(car.x + sin(turn) * metres, car.z + cos(turn) * metres)
		if track.ground(at.x, at.y) >= car.height + 1.0 + metres * 0.15:
			return false
		for thing: Vector3 in track.obstacles_near(at.x, at.y):
			if at.distance_to(Vector2(thing.x, thing.y)) <= thing.z + 1.0:
				return false
	return true


## Round the car, slowly, and back again where something solid is in the way.
func go_round(car: CarState, track: Track, delta: float) -> void:
	var next := menu_turn + menu_spin * delta
	if is_clear(menu_turn, car, track) and not is_clear(next, car, track):
		menu_spin = -menu_spin
	else:
		menu_turn = next
