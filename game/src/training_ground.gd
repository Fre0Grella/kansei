class_name TrainingGround
extends Track
## An old airfield turned into a flat place to try the cars, with clay tracks around a rocky hill
## beside it. No laps or gates: its only road segment is at the first start. Design: docs/design/training-ground.md

const MIDDLE := Vector2(2000, 230)   ## Far from the valley, so both can stand in one scene.
const HALF := Vector2(150, 95)       ## Half the concrete.
const VERGE := 8.0                   ## Grass around it, up to the bank.
## Where the car may wait: x, z, heading in degrees (0 is east, 90 south). This and all below from the middle.
const STARTS: Array[Vector3] = [
	Vector3(-22, -52, 0),   # Hangars.
	Vector3(-118, -62, 90), # Flying club.
	Vector3(62, -65, 170),  # Hamlet.
	Vector3(-118, 72, 0),   # Sprint.
	Vector3(281, -48, 180), # Fair, before the hairpins.
	Vector3(322, 51, 0),    # Below the rocky hill.
	Vector3(302, -61, 90),  # Farm.
]
const FIELD := Vector2(102, -34)     ## Dirt with bumps.
const FIELD_HALF := Vector2(33, 38)
const CLAY := Vector2(290, 2)        ## Middle of the steppe with the clay, beside the concrete.
const CLAY_HALF := Vector2(144, 93)
const HILL_TOP := Vector2(350, 4)
const RING := 46.0                   ## Radius of the round of clay about the hill.
## The long way: x, z, half its width. The east half of the round, then three hairpins.
const LOOP: Array[Vector3] = [
	Vector3(190, 30, 7.5), Vector3(206, 46, 6.5), Vector3(232, 48, 6), Vector3(262, 49, 6), Vector3(300, 51, 7), Vector3(350, 50, 8),
	Vector3(382.5, 36.5, 9), Vector3(396, 4, 9), Vector3(382.5, -28.5, 9), Vector3(350, -42, 8), Vector3(322, -47, 7), Vector3(292, -50, 6),
	Vector3(262, -50, 6), Vector3(232, -50, 6), Vector3(206, -50, 6.5), Vector3(190, -34, 7.5), Vector3(206, -18, 6.5), Vector3(230, -18, 6),
	Vector3(250, -18, 6.5), Vector3(266, -2, 7.5), Vector3(250, 14, 6.5), Vector3(230, 14, 6), Vector3(206, 14, 6.5),
]
const WAY_IN: Array[Vector2] = [Vector2(143, 30), Vector2(190, 30)] ## Clay from the concrete.
const GAP_CELL := 4.0
const GAP_COLUMNS := 78
const GAP_ROWS := 54

var loop: Array[Vector3] = []        ## LOOP, rounded.
var _gaps := PackedFloat32Array()    ## Metres from grid points to the edge of the loop, negative on it.
const HANGARS: Array[Vector2] = [Vector2(-72, -84), Vector2(-44, -84)]
const TOWER := Vector2(-10, -84)


func _lay_road() -> void:
	count = 3
	for n in count:
		xs.append(MIDDLE.x + STARTS[0].x + n)
		zs.append(MIDDLE.y + STARTS[0].y)
		heights.append(0.0)
		halves.append(1.0)


func _shape_ground() -> void:
	noise.frequency = 0.02
	for i in LOOP.size():
		for k in 8:
			loop.append(LOOP[i].cubic_interpolate(LOOP[(i + 1) % LOOP.size()], LOOP[i - 1], LOOP[(i + 2) % LOOP.size()], k / 8.0))
	var clay := loop + [loop[0]]
	for n in 17: # The west half closes the round.
		var on := HILL_TOP + Vector2.from_angle(PI / 2.0 + n * PI / 16.0) * RING
		clay.append(Vector3(on.x, on.y, 8.0))
	for n in GAP_COLUMNS * GAP_ROWS:
		var at := _gap_corner() + Vector2(n % GAP_COLUMNS, n / GAP_COLUMNS) * GAP_CELL
		var best := at.distance_to(Geometry2D.get_closest_point_to_segment(at, WAY_IN[0], WAY_IN[1])) - 6.0
		for i in range(1, clay.size()):
			if i == loop.size() + 1: # Between the two lines.
				continue
			var a: Vector3 = clay[i - 1]
			var b: Vector3 = clay[i]
			best = minf(best, at.distance_to(Geometry2D.get_closest_point_to_segment(at, Vector2(a.x, a.y), Vector2(b.x, b.y))) - b.z)
		_gaps.append(best)


func _gap_corner() -> Vector2:
	return CLAY - Vector2(GAP_COLUMNS - 1, GAP_ROWS - 1) * GAP_CELL / 2.0


func _build_bridge_and_dam() -> void:
	pass


func _build_places() -> void:
	for at in HANGARS:
		add_deck(_from_middle(at - Vector2(12, 0), 8.6), _from_middle(at + Vector2(12, 0), 8.6), 18.4, 9.0, "hangar")
	add_deck(_from_middle(TOWER - Vector2(2.75, 0), 11.0), _from_middle(TOWER + Vector2(2.75, 0), 11.0), 5.5, 12.0, "tower")
	# Two ramps with a gap that a fast car clears, in both directions.
	add_deck(_from_middle(Vector2(46, 45), 0.0), _from_middle(Vector2(64, 45), 2.5), 9.0, 3.0, "ramp")
	add_deck(_from_middle(Vector2(104, 45), 0.0), _from_middle(Vector2(86, 45), 2.5), 9.0, 3.0, "ramp")

	# The bank is solid: cars that only graze a slope would climb it.
	const REACH := VERGE + 2.5
	for land: Array in [[Vector2.ZERO, HALF], [CLAY, CLAY_HALF]]:
		var corner: Vector2 = land[1]
		var ring: Array[Vector2] = []
		for n in 4:
			for k in 5:
				ring.append(land[0] + corner * [Vector2(1, 1), Vector2(-1, 1), Vector2(-1, -1), Vector2(1, -1)][n] + Vector2.from_angle((n + k / 4.0) * PI / 2.0) * REACH)
		for n in ring.size():
			var steps := ceili(ring[n - 1].distance_to(ring[n]) / 2.5)
			for k in steps:
				var at := MIDDLE + ring[n - 1].lerp(ring[n], float(k) / steps)
				if outside(at.x, at.y) > VERGE + 1.0: # Open where the two meet.
					add_obstacle(at.x, at.y, 3.0)


func _place_gates() -> void:
	gates.append(0)
	key_gates.append(0)


func _from_middle(at: Vector2, height: float) -> Vector3:
	return Vector3(MIDDLE.x + at.x, height, MIDDLE.y + at.y)


## Below 1 in the dirt field, with a rough edge.
func field(x: float, z: float) -> float:
	return ((Vector2(x, z) - MIDDLE - FIELD) / FIELD_HALF).length() + noise.get_noise_2d(x * 1.5, z * 1.5) * 0.3


func is_concrete(x: float, z: float) -> bool:
	return _beyond(Vector2(x, z) - MIDDLE, HALF) == 0.0


static func _beyond(from_middle: Vector2, half: Vector2) -> float:
	return (from_middle.abs() - half).max(Vector2.ZERO).length()


## Metres beyond the concrete and the land with the loop, 0 on both.
func outside(x: float, z: float) -> float:
	var at := Vector2(x, z) - MIDDLE
	return minf(_beyond(at, HALF), _beyond(at - CLAY, CLAY_HALF))


## 0 in the green west, 1 in the steppe, with a ragged change between them.
func dryness(x: float, z: float) -> float:
	return smoothstep(20.0, 190.0, x - MIDDLE.x + noise.get_noise_2d(x * 0.8, z * 0.8) * 110.0)


## Metres from the edge of the loop, negative on it.
func loop_gap(x: float, z: float) -> float:
	var at := (Vector2(x, z) - MIDDLE - _gap_corner()) / GAP_CELL
	if at.x < 0.0 or at.y < 0.0 or at.x >= GAP_COLUMNS - 1 or at.y >= GAP_ROWS - 1:
		return 50.0
	var k := int(at.y) * GAP_COLUMNS + int(at.x)
	var u := at.x - int(at.x)
	return lerpf(lerpf(_gaps[k], _gaps[k + 1], u), lerpf(_gaps[k + GAP_COLUMNS], _gaps[k + GAP_COLUMNS + 1], u), at.y - int(at.y))


## The rocky hill in two steps, and the hollow that catches cars going wide in the long bend.
func _clay_height(at: Vector2, x: float, z: float) -> float:
	var gap := loop_gap(x, z)
	if gap <= 0.0:
		return 0.0
	var from_hill := at.distance_to(HILL_TOP) + noise.get_noise_2d(x * 3.0, z * 3.0) * 7.0
	var height := 1.6 * smoothstep(31.0, 21.0, from_hill) + 9.0 * smoothstep(21.0, 17.5, from_hill) + 8.0 * smoothstep(13.0, 9.5, from_hill)
	var beyond := at.distance_to(HILL_TOP) - RING + 6.0 # Of the hill's side of the loop.
	if at.x > HILL_TOP.x + 6.0 and beyond > 0.0:
		height -= 3.2 * smoothstep(3.0, 14.0, gap) * smoothstep(6.0, 30.0, at.x - HILL_TOP.x) * smoothstep(0.0, 8.0, beyond)
	return height * smoothstep(0.0, 4.0, gap)


## Flat, but for the bumps in the field, the land with the loop, and the bank all around.
func terrain(x: float, z: float) -> float:
	var out := outside(x, z)
	var at := Vector2(x, z) - MIDDLE
	var base := _clay_height(at, x, z) if at.x > HALF.x else 0.0
	if out > VERGE:
		return base + minf(out - VERGE, 6.0) * 0.85 + 7.0 * smoothstep(16.0, 60.0, out) * (0.6 + noise.get_noise_2d(x, z))
	return base + 0.55 * smoothstep(1.0, 0.7, field(x, z)) * (1.0 + sin(x * 0.42) * cos(z * 0.36))


func is_lost(x: float, z: float, _height: float) -> bool:
	return outside(x, z) > VERGE + 12.0


func crossed(_from_x: float, _from_z: float, _to_x: float, _to_z: float, _height: float) -> int:
	return 0


## The loop is a dirt track, like the trail in the valley.
func is_on_logging_track(x: float, z: float) -> bool:
	return loop_gap(x, z) < 0.0


## Concrete counts as road, dirt and grass do not.
func nearest_anywhere(x: float, z: float, _hint: int, _step: int) -> void:
	near_index = 0
	near_distance = 0.0 if is_concrete(x, z) and field(x, z) > 1.0 else halves[0] + 1.0
