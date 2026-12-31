class_name Track
extends RefCounted
## The sawmill valley: the ground, the road over it, solid things and gates.
## Design: docs/design/track.md. Metres; z grows towards the bottom of the screen.

## Road through these points: x, z, height, width.
const ROUTE: Array[Vector4] = [
	Vector4(160, 478, 4, 22),
	Vector4(235, 500, 5, 20),
	Vector4(290, 452, 7, 18),
	Vector4(350, 440, 9, 16),
	Vector4(430, 462, 10, 16),
	Vector4(510, 480, 9, 18),
	Vector4(562, 432, 8, 18),
	Vector4(600, 368, 4.5, 18),
	Vector4(655, 330, 2.2, 18),
	Vector4(705, 322, 2, 18),
	Vector4(748, 350, 2, 20),
	Vector4(758, 400, 2.6, 20),
	Vector4(740, 448, 4.5, 18),
	Vector4(695, 470, 7, 18),
	Vector4(645, 462, 9.5, 18),
	Vector4(618, 420, 11.5, 16),
	Vector4(612, 360, 13, 13),
	Vector4(630, 290, 14, 16),
	Vector4(690, 240, 15, 18),
	Vector4(752, 198, 17, 18),
	Vector4(738, 130, 19, 18),
	Vector4(668, 118, 20, 18),
	Vector4(612, 160, 19, 18),
	Vector4(545, 146, 18, 14),
	Vector4(425, 134, 18, 14),
	Vector4(372, 92, 20, 16),
	Vector4(312, 88, 23, 16),
	Vector4(262, 130, 22, 16),
	Vector4(205, 130, 20, 16),
	Vector4(150, 104, 22, 16),
	Vector4(94, 128, 21, 18),
	Vector4(92, 190, 17, 18),
	Vector4(156, 222, 13, 18),
	Vector4(174, 274, 9.5, 18),
	Vector4(116, 304, 7.5, 18),
	Vector4(72, 346, 6, 20),
	Vector4(86, 410, 4.8, 20),
	Vector4(126, 446, 4, 22),
]
const LOGGING_TRACK: Array[Vector3] = [Vector3(168, 240, 11), Vector3(180, 285, 8.8), Vector3(168, 345, 6.4), Vector3(150, 400, 4.8), Vector3(140, 446, 4)] ## x, z, height.
const LOGGING_WIDTH := 9.0
const RIVER: Array[Vector2] = [Vector2(-16, 520), Vector2(104, 480), Vector2(132, 476), Vector2(232, 432), Vector2(344, 400), Vector2(456, 428), Vector2(592, 472)] ## z, x of its middle.
const RIVER_HALF := 23.0
const DAM_Z := 132.0                   ## North of it the water stands high.
const LAKE_HALF := 42.0
const LAKE_LEVEL := 16.0               ## The river below the dam is at 0.
const QUARRY_X := 592.0                ## East of it lies the pit.
## Rock benches of the pit: z, height north of it.
const BENCHES: Array[Vector2] = [Vector2(600, 2), Vector2(284, 14), Vector2(205, 18)]
const PILLAR := Vector2(688, 396)      ## Stone left standing in the pit; the road climbs around it.
const CROSSING := Vector2(612, 358)    ## The road out of the pit passes over the road into it.
const DECK_ROOM := 2.0                 ## Metres above a car from which it passes under a deck.
const BOUNDS := Rect2(16, 16, 816, 560)

const STEP := 3.0                      ## Length of a road segment.
const SEARCH := 24                     ## Segments searched each way around the last position.
const CELL := 4.0                      ## Of the ground, which is drawn from the same points.
const FILE_CELL := 8.0                 ## Of the lookup of solid things.
const SHOULDER := 6.0                  ## Level ground beside the road.

const GATE_SPACING := 75.0
const GATE_REACH := 28.0               ## Metres each side of the centreline, so well beyond the road.
## A lap needs the finish and the gates nearest to these points; all others may be skipped.
const KEY_POINTS: Array[Vector2] = [Vector2(758, 400), Vector2(668, 118), Vector2(262, 130), Vector2(92, 160)]

var xs := PackedFloat64Array()
var zs := PackedFloat64Array()
var heights := PackedFloat64Array()
var halves := PackedFloat64Array()     ## Half the road width.
var count: int
var path: Array[Vector3] = []          ## The logging track, resampled.
var gates: Array[int] = []             ## Segments; the first is the finish.
var key_gates: Array[int] = []         ## Segments.
var decks: Array[Dictionary] = []      ## See add_deck().
var columns := int(BOUNDS.size.x / CELL) + 1
var rows := int(BOUNDS.size.y / CELL) + 1
var ground_points := PackedFloat32Array()

var _obstacles := {} # File cell -> Array of Vector3(x, z, radius).
var _decks := {}     # File cell -> Array of deck.

# Result of the last nearest() call; fields avoid an allocation per car per step.
var near_index: int
var near_distance: float


func _init() -> void:
	_lay_road()
	_shape_ground()
	_build_bridge_and_dam()
	_build_places()
	_place_gates()


# ---------- Building ----------

func _lay_road() -> void:
	var points: Array[Vector4] = []
	for i in ROUTE.size():
		for k in 40:
			points.append(_spline(i, k / 40.0))
	points.append(points[0])
	var length := 0.0
	for i in points.size() - 1:
		length += _flat(points[i]).distance_to(_flat(points[i + 1]))
	count = int(length / STEP)
	var step := length / count
	var walked := 0.0
	for i in points.size() - 1:
		var piece := _flat(points[i]).distance_to(_flat(points[i + 1]))
		while xs.size() < count and xs.size() * step <= walked + piece:
			var p := points[i].lerp(points[i + 1], (xs.size() * step - walked) / piece)
			xs.append(p.x)
			zs.append(p.y)
			heights.append(p.z)
			halves.append(p.w / 2.0)
		walked += piece
	for i in LOGGING_TRACK.size() - 1:
		for k in 12:
			var last := LOGGING_TRACK.size() - 1
			path.append(LOGGING_TRACK[i].cubic_interpolate(LOGGING_TRACK[i + 1], LOGGING_TRACK[maxi(i - 1, 0)], LOGGING_TRACK[mini(i + 2, last)], k / 12.0))
	path.append(LOGGING_TRACK[-1])


func _spline(i: int, t: float) -> Vector4:
	var n := ROUTE.size()
	var p := ROUTE[i].cubic_interpolate(ROUTE[(i + 1) % n], ROUTE[(i - 1 + n) % n], ROUTE[(i + 2) % n], t)
	var even := ROUTE[i].lerp(ROUTE[(i + 1) % n], smoothstep(0.0, 1.0, t))
	return Vector4(p.x, p.y, even.z, even.w) # Heights and widths must not overshoot.


static func _flat(p: Vector4) -> Vector2:
	return Vector2(p.x, p.y)


func _shape_ground() -> void:
	ground_points.resize(columns * rows)
	var noise := FastNoiseLite.new()
	noise.frequency = 0.02
	for j in rows:
		var z := BOUNDS.position.y + j * CELL
		for i in columns:
			var x := BOUNDS.position.x + i * CELL
			ground_points[j * columns + i] = _wild_ground(x, z) + noise.get_noise_2d(x, z) * (0.3 if x > QUARRY_X else 1.2)
	# The logging track first, so that the road wins where they meet.
	var distances := PackedFloat32Array()
	var targets := PackedFloat32Array()
	distances.resize(ground_points.size())
	targets.resize(ground_points.size())
	distances.fill(INF)
	for i in path.size() - 1:
		_stamp(path[i], path[i + 1], LOGGING_WIDTH / 2.0, distances, targets)
	_carve(distances, targets)
	distances.fill(INF)
	for i in count:
		var j := (i + 1) % count
		if not is_bridge(i):
			_stamp(Vector3(xs[i], zs[i], heights[i]), Vector3(xs[j], zs[j], heights[j]), halves[i], distances, targets)
	_carve(distances, targets)


## The valley before anyone built a road.
func _wild_ground(x: float, z: float) -> float:
	var height := lerpf(4.0, 18.0, smoothstep(376.0, 160.0, z))
	height = maxf(height, lerpf(4.0, 9.0, smoothstep(270.0, 360.0, x))) # High banks where the bridge is.
	if x > QUARRY_X:
		for bench in BENCHES:
			if z < bench.x:
				height = bench.y
		var from_pillar := Vector2(x, z).distance_to(PILLAR)
		height += 9.0 * float(from_pillar < 30.0) + 9.0 * float(from_pillar < 19.0)
	var from_river := absf(x - river_x(z))
	if z < DAM_Z:
		height = lerpf(12.0, height, smoothstep(LAKE_HALF, LAKE_HALF + 12.0, from_river))
	else:
		height = lerpf(-3.0, height, smoothstep(RIVER_HALF - 4.0, RIVER_HALF + 12.0, from_river))
	# Rock walls close the world, except where the river runs through.
	var to_edge := minf(minf(x - BOUNDS.position.x, BOUNDS.end.x - x), minf(z - BOUNDS.position.y, BOUNDS.end.y - z))
	if from_river > LAKE_HALF + 6.0:
		height += 13.0 * smoothstep(24.0, 12.0, to_edge)
	return height


## Notes, for the ground points around a piece of road, the distance beyond its level part.
func _stamp(a: Vector3, b: Vector3, half: float, distances: PackedFloat32Array, targets: PackedFloat32Array) -> void:
	var reach := half + SHOULDER + 12.0
	var along := Vector2(b.x - a.x, b.y - a.y)
	for j in range(maxi(0, floori((minf(a.y, b.y) - reach - BOUNDS.position.y) / CELL)), mini(rows, ceili((maxf(a.y, b.y) + reach - BOUNDS.position.y) / CELL) + 1)):
		for i in range(maxi(0, floori((minf(a.x, b.x) - reach - BOUNDS.position.x) / CELL)), mini(columns, ceili((maxf(a.x, b.x) + reach - BOUNDS.position.x) / CELL) + 1)):
			var p := Vector2(BOUNDS.position.x + i * CELL - a.x, BOUNDS.position.y + j * CELL - a.y)
			var t := clampf(p.dot(along) / along.length_squared(), 0.0, 1.0)
			var distance := maxf(0.0, p.distance_to(along * t) - half - SHOULDER) + p.distance_to(along * t) * 0.001
			var k := j * columns + i
			if distance < distances[k]:
				distances[k] = distance
				targets[k] = lerpf(a.z, b.z, t)


func _carve(distances: PackedFloat32Array, targets: PackedFloat32Array) -> void:
	for k in ground_points.size():
		if distances[k] < 12.0:
			var x := BOUNDS.position.x + (k % columns) * CELL
			var blend := 4.0 if x > QUARRY_X else 12.0 # Rock is cut steeply, earth is not.
			ground_points[k] = lerpf(targets[k], ground_points[k], smoothstep(0.0, blend, distances[k]))


## The road is carried by a deck here, so the ground is not raised to meet it.
func is_bridge(i: int) -> bool:
	return is_over_river(i) or is_viaduct(i)


func is_over_river(i: int) -> bool:
	return zs[i] > 400.0 and absf(xs[i] - river_x(zs[i])) < RIVER_HALF + 13.0


func is_viaduct(i: int, reach := 32.0) -> bool:
	return heights[i] > 9.0 and Vector2(xs[i], zs[i]).distance_to(CROSSING) < reach


func _build_bridge_and_dam() -> void:
	var west := -1
	var east := -1
	for i in count:
		if is_over_river(i):
			west = i if west < 0 else west
			east = i
	# Its middle is gone: 14 m between two decks that still rise towards each other.
	var middle := (west + east) / 2
	var gap := roundi(7.0 / STEP)
	add_deck(_at(west - 3, 0.0, heights[west - 3]), _at(middle - gap, 0.0, 12.2), 15.0, 1.0, "planks")
	add_deck(_at(middle + gap + 1, 0.0, 11.0), _at(east + 3, 0.0, heights[east + 3]), 15.0, 1.0, "planks")
	for i in count:
		if is_viaduct(i, 46.0): # Rests on solid ground at both ends. Slabs overlap, to close the bend.
			var along := (_at(i + 1, 0.0, heights[i + 1]) - _at(i, 0.0, heights[i])) * 0.25
			add_deck(_at(i, 0.0, heights[i]) - along, _at(i + 1, 0.0, heights[i + 1]) + along, halves[i] * 2.0, 1.2, "slab")
			for side: float in [-1.0, 1.0]:
				var rail := Vector3.UP
				add_deck(_at(i, side * (halves[i] - 0.3), heights[i]) + rail, _at(i + 1, side * (halves[i + 1] - 0.3), heights[i + 1]) + rail, 0.6, 1.0, "slab")
	for i in range(0, count, 3):
		if zs[i] < 200.0 and absf(xs[i] - river_x(zs[i])) < LAKE_HALF + 4.0:
			for side: float in [-1.0, 1.0]:
				add_deck(_at(i, side * (halves[i] + 1.0), heights[i] + 1.2), _at(i + 3, side * (halves[i] + 1.0), heights[i] + 1.2), 1.0, 3.0, "slab")


func _build_places() -> void:
	# Quarry: a conveyor from the bench up to the plateau, past the last hairpin.
	add_deck(Vector3(666, 14.5, 246), Vector3(684, 19.5, 188), 9.0, 0.8, "belt")
	# Village: houses on both sides of the main street, where there is room, and a church.
	var houses: Array[Vector2] = []
	for i in range(0, count, 2):
		if zs[i] < 180.0 and xs[i] > 85.0 and xs[i] < 385.0:
			for side: float in [-1.0, 1.0]:
				var at := _at(i, side * (halves[i] + 7.5), heights[i] + 6.0)
				var spot := Vector2(at.x, at.z)
				if is_way(at.x, at.z, 6.5) or houses.any(func(h: Vector2) -> bool: return h.distance_to(spot) < 16.0):
					continue
				houses.append(spot)
				var along := Vector3(cos(direction(i)), 0, sin(direction(i))) * 5.5
				add_deck(at - along, at + along, 9.0, 8.0, "house")
	add_deck(Vector3(232, 28.0, 99), Vector3(232, 28.0, 81), 9.0, 8.0, "church")
	# Sawmill: the hall, and stacks of logs inside the first bend.
	add_deck(Vector3(105, 12.0, 520), Vector3(183, 12.0, 537), 19.0, 9.0, "mill")
	for k in 6:
		add_deck(Vector3(192 + k * 10, 8.2, 446), Vector3(192 + k * 10, 8.2, 432), 5.5, 5.0, "logs")


## Point beside segment i, at a height above sea level.
func _at(i: int, side: float, height: float) -> Vector3:
	i = posmod(i, count)
	var a := direction(i)
	return Vector3(xs[i] - sin(a) * side, height, zs[i] + cos(a) * side)


## Flat piece of ground from `a` to `b`, sloping between their heights and dropping off at
## every edge: a bridge, a ramp or a building. `look` says how it is drawn.
func add_deck(a: Vector3, b: Vector3, width: float, thickness: float, look: String) -> void:
	var deck := { "a": a, "b": b, "width": width, "thickness": thickness, "look": look }
	decks.append(deck)
	var box := Rect2(a.x, a.z, 0, 0).expand(Vector2(b.x, b.z)).grow(width / 2.0)
	for i in range(floori(box.position.x / FILE_CELL), floori(box.end.x / FILE_CELL) + 1):
		for j in range(floori(box.position.y / FILE_CELL), floori(box.end.y / FILE_CELL) + 1):
			_decks.get_or_add(Vector2i(i, j), []).append(deck)


## Solid round obstacle. It is filed under every cell from which a car could touch it.
func add_obstacle(x: float, z: float, radius: float) -> void:
	var reach := radius + 2.0
	for i in range(floori((x - reach) / FILE_CELL), floori((x + reach) / FILE_CELL) + 1):
		for j in range(floori((z - reach) / FILE_CELL), floori((z + reach) / FILE_CELL) + 1):
			_obstacles.get_or_add(Vector2i(i, j), []).append(Vector3(x, z, radius))


func _place_gates() -> void:
	var every := roundi(GATE_SPACING / STEP)
	for i in range(0, count - every / 2, every):
		# Not on the bridge, nor so close before it that a respawned car could not jump.
		if not range(0, 32).any(func(k: int) -> bool: return is_bridge((i + k) % count)):
			gates.append(i)
	key_gates.append(0)
	for point in KEY_POINTS:
		var best := 0
		for i in gates:
			if Vector2(xs[i], zs[i]).distance_to(point) < Vector2(xs[best], zs[best]).distance_to(point):
				best = i
		key_gates.append(best)


# ---------- Questions ----------

func river_x(z: float) -> float:
	for i in RIVER.size() - 1:
		if z <= RIVER[i + 1].x or i == RIVER.size() - 2:
			var t := smoothstep(RIVER[i].x, RIVER[i + 1].x, z)
			return lerpf(RIVER[i].y, RIVER[i + 1].y, t)
	return 0.0


## Height of whatever a car at height `from` would stand on at (x, z).
func ground(x: float, z: float, from := INF) -> float:
	var height := terrain(x, z)
	for deck: Dictionary in _decks.get(Vector2i(floori(x / FILE_CELL), floori(z / FILE_CELL)), []):
		var top := _deck_height(deck, x, z)
		if top - deck.thickness < from + DECK_ROOM:
			height = maxf(height, top)
	return height


func _deck_height(deck: Dictionary, x: float, z: float) -> float:
	var a: Vector3 = deck.a
	var b: Vector3 = deck.b
	var dx := b.x - a.x
	var dz := b.z - a.z
	var length := sqrt(dx * dx + dz * dz)
	var along := ((x - a.x) * dx + (z - a.z) * dz) / length
	var across := absf((z - a.z) * dx - (x - a.x) * dz) / length
	if along < 0.0 or along > length or across > deck.width / 2.0:
		return -INF
	return lerpf(a.y, b.y, along / length)


func is_on_deck(x: float, z: float) -> bool:
	return _decks.get(Vector2i(floori(x / FILE_CELL), floori(z / FILE_CELL)), []).any(
		func(deck: Dictionary) -> bool: return _deck_height(deck, x, z) > -INF)


## Height of the bare ground: the triangles that are drawn, not a smooth surface.
func terrain(x: float, z: float) -> float:
	var u := clampf((x - BOUNDS.position.x) / CELL, 0.0, columns - 1.001)
	var v := clampf((z - BOUNDS.position.y) / CELL, 0.0, rows - 1.001)
	var i := int(u)
	var j := int(v)
	u -= i
	v -= j
	var k := j * columns + i
	var near := ground_points[k]
	var far := ground_points[k + columns + 1]
	if u > v:
		var corner := ground_points[k + 1]
		return near + (corner - near) * u + (far - corner) * v
	var corner := ground_points[k + columns]
	return near + (corner - near) * v + (far - corner) * u


## True in the water or outside the world.
func is_lost(x: float, z: float, height: float) -> bool:
	if not BOUNDS.has_point(Vector2(x, z)) or height < -0.4:
		return true
	return z < DAM_Z and height < LAKE_LEVEL - 0.4 and absf(x - river_x(z)) < LAKE_HALF + 8.0


func is_on_logging_track(x: float, z: float) -> bool:
	return _path_distance(x, z) < LOGGING_WIDTH / 2.0


func _path_distance(x: float, z: float) -> float:
	var best := INF
	if x > 100.0 and x < 230.0 and z > 200.0 and z < 490.0:
		for i in path.size() - 1:
			var a := Vector2(path[i].x, path[i].y)
			var b := Vector2(path[i + 1].x, path[i + 1].y)
			best = minf(best, Vector2(x, z).distance_to(Geometry2D.get_closest_point_to_segment(Vector2(x, z), a, b)))
	return best


## True on the road, a marked track or a deck, or closer to one than `clearance`.
func is_way(x: float, z: float, clearance: float) -> bool:
	for i in count:
		if absf(xs[i] - x) < 40.0 and Vector2(xs[i] - x, zs[i] - z).length() < halves[i] + clearance:
			return true
	return _path_distance(x, z) < LOGGING_WIDTH / 2.0 + clearance or [Vector2.ZERO, Vector2(4, 4), Vector2(-4, 4), Vector2(4, -4), Vector2(-4, -4)].any(
		func(d: Vector2) -> bool: return is_on_deck(x + d.x, z + d.y))


func obstacles_near(x: float, z: float) -> Array:
	return _obstacles.get(Vector2i(floori(x / FILE_CELL), floori(z / FILE_CELL)), [])


func direction(i: int) -> float:
	var j := (i + 1) % count
	return atan2(zs[j] - zs[i], xs[j] - xs[i])


## Gate crossed by moving between two points: n + 1 forwards, -(n + 1) backwards, 0 for none.
func crossed(from_x: float, from_z: float, to_x: float, to_z: float, height: float) -> int:
	for n in gates.size():
		var i := gates[n]
		if absf(to_x - xs[i]) + absf(to_z - zs[i]) > GATE_REACH * 1.5 or absf(height - heights[i]) > 6.0: # Another level.
			continue
		var a := direction(i)
		var before := (from_x - xs[i]) * cos(a) + (from_z - zs[i]) * sin(a)
		var after := (to_x - xs[i]) * cos(a) + (to_z - zs[i]) * sin(a)
		if (before < 0.0) != (after < 0.0) and absf(-(to_x - xs[i]) * sin(a) + (to_z - zs[i]) * cos(a)) < GATE_REACH:
			return n + 1 if after >= 0.0 else -(n + 1)
	return 0


## Like nearest(), for a car that may have cut across: off the road it also looks at one
## other stretch per step, so it finds the whole road again within a few steps.
func nearest_anywhere(x: float, z: float, hint: int, step: int) -> void:
	nearest(x, z, hint)
	if near_distance < halves[near_index]:
		return
	var known := near_distance
	var i := near_index
	nearest(x, z, step * SEARCH * 2 % count)
	if near_distance >= known:
		near_index = i
		near_distance = known


## Finds the centreline point nearest to (x, z), looking around segment `hint`.
func nearest(x: float, z: float, hint: int) -> void:
	var best := INF
	for k in range(hint - SEARCH, hint + SEARCH + 1):
		var i := posmod(k, count)
		var j := (i + 1) % count
		var ax := xs[i]
		var az := zs[i]
		var dx := xs[j] - ax
		var dz := zs[j] - az
		var t := clampf(((x - ax) * dx + (z - az) * dz) / (dx * dx + dz * dz), 0.0, 1.0)
		var px := ax + dx * t
		var pz := az + dz * t
		var d := (x - px) * (x - px) + (z - pz) * (z - pz)
		if d < best:
			best = d
			near_index = i
	near_distance = sqrt(best)
