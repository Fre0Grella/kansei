class_name Track
extends RefCounted
## The sawmill valley: the ground, the road over it, solid things and gates.
## Design: docs/design/track.md. Metres; z grows towards the bottom of the screen.

## Road through these points: x, z, height, width.
const ROUTE: Array[Vector4] = [
	Vector4(125, 373, 4, 22),
	Vector4(183, 390, 5, 20),
	Vector4(226, 353, 7.5, 18),
	Vector4(273, 343, 9.5, 16),
	Vector4(335, 360, 10.5, 16),
	Vector4(398, 372, 9.5, 18),
	Vector4(436, 342, 8, 18),
	Vector4(456, 300, 5.5, 17),
	Vector4(492, 266, 2.8, 18),
	Vector4(546, 257, 2, 19),
	Vector4(584, 278, 3, 20),
	Vector4(592, 318, 5.5, 19),
	Vector4(573, 354, 9, 18),
	Vector4(535, 370, 12.5, 18),
	Vector4(497, 358, 16.5, 17),
	Vector4(479, 322, 20, 16),
	Vector4(474, 280, 23.5, 14),
	Vector4(481, 238, 26.5, 16),
	Vector4(507, 212, 27, 18),
	Vector4(546, 205, 21.5, 18),
	Vector4(574, 182, 14.5, 18),
	Vector4(571, 136, 12, 18),
	Vector4(554, 91, 12, 18),
	Vector4(516, 79, 12, 18),
	Vector4(477, 108, 12, 17),
	Vector4(425, 114, 12, 14),
	Vector4(332, 106, 12, 14),
	Vector4(290, 74, 15, 16),
	Vector4(243, 70, 18, 16),
	Vector4(204, 100, 18, 16),
	Vector4(160, 101, 16, 16),
	Vector4(117, 81, 18, 16),
	Vector4(74, 100, 17, 18),
	Vector4(72, 148, 14, 18),
	Vector4(122, 173, 11, 18),
	Vector4(136, 213, 8.5, 17),
	Vector4(90, 237, 7, 18),
	Vector4(56, 270, 5.5, 20),
	Vector4(67, 320, 4.5, 20),
	Vector4(96, 350, 4, 22),
]
## A trail down the wood: x, z, height.
const LOGGING_TRACK: Array[Vector3] = [Vector3(130, 184, 10.4), Vector3(134, 215, 8.4), Vector3(124, 244, 7.2), Vector3(126, 272, 6), Vector3(114, 300, 5.2), Vector3(115, 326, 4.4), Vector3(108, 350, 4)]
const LOGGING_WIDTH := 7.0
const RIVER: Array[Vector2] = [Vector2(-12, 406), Vector2(81, 374), Vector2(104, 371), Vector2(181, 337), Vector2(268, 312), Vector2(356, 334), Vector2(462, 368)] ## z, x of its middle.
const RIVER_HALF := 19.0
const DAM_Z := 104.0                   ## North of it the water stands high.
const LAKE_HALF := 34.0
const LAKE_LEVEL := 10.0               ## The river below the dam is at 0.
const PIT := Vector3(548, 306, 92)     ## Middle and radius of the quarry.
const PIT_EAST := Vector3(622, 226, 48) ## It reaches under the plunge.
const PIT_FLOOR := 2.0
const HILL := Vector2(504, 212)        ## The crag that carries the highest bend.
const PILLAR := Vector2(538, 311)      ## Stone left standing in the pit; the road climbs around it.
const CROSSING := Vector2(474, 280)    ## The road out of the pit passes over the road into it.
const LANDING: Array[Vector2] = [Vector2(514, 110), Vector2(525, 110), Vector2(527, 95), Vector2(496, 82)] ## The only gap in the wood under the crane: cars that leave the last quarter of its arm come down here.
const CLEARING := 8.0                  ## Metres without trees on each side of it.
const GROVE := Vector2(518, 102)       ## Middle of the wood around it.
const DECK_ROOM := 2.0                 ## Metres above a car from which it passes under a deck.
## Size of each kind of village house: along its front, height of its walls, depth.
const HOUSE_SIZES := {
	"house": Vector3(6.8, 5.5, 9.2), "farmhouse": Vector3(12.2, 4.5, 8.2), "shop": Vector3(8.2, 5, 7.2),
	"barn": Vector3(9.7, 3.2, 7.2), "cottage": Vector3(8.2, 3, 6.2),
}
## Houses facing the road: kind, segment, metres from the road edge to the front (negative on the
## left of the driving direction), turn in degrees. The low ones stand south, where the camera looks over them.
const HOUSES: Array[Array] = [
	["farmhouse", 385, 9, 12], ["barn", 391, 7, -20], # The farm between the wood and the dam.
	["cottage", 397, -6, 6], # The keeper of the dam.
	["house", 438, 5, -8], ["farmhouse", 443, 4, 6], ["shop", 449, 3.5, 0], ["house", 453, 5, 10],
	["house", 457, 3.5, -5], ["farmhouse", 462, 4, 4], ["shop", 467, 3.5, -4], ["house", 471, 5, 9],
	["shop", 479, 8, -5], ["house", 490, 9, 6], # Both sides of the church square.
	["farmhouse", 496, 3.5, 0], ["house", 501, 4, -10], ["shop", 505, 3.5, 0], ["cottage", 509, 6, 8],
	["farmhouse", 514, 4, -4], ["house", 519, 3.5, 6], ["cottage", 523, 5, 0], ["house", 527, 4, -8],
	["barn", 532, 4.5, 6], ["cottage", 538, 5, -8],
	["cottage", 437, -5, 6], ["farmhouse", 445, -6, -5], ["barn", 451, -4.5, 4], ["cottage", 456, -4, -10],
	["house", 462, -8, 8], ["cottage", 468, -4, 5], ["farmhouse", 473, -6, -5], ["cottage", 479, -4, 8],
	["shop", 489, -7, -4], ["barn", 494, -4.5, 5], ["farmhouse", 499, -6, 0], ["cottage", 506, -4, -8],
	["house", 512, -8, 10], ["cottage", 517, -5, 0], ["shop", 527, -5, 5], ["barn", 533, -4.5, -6],
]
const BOUNDS := Rect2(12, 12, 639, 438)

const STEP := 3.0                      ## Length of a road segment.
const SEARCH := 24                     ## Segments searched each way around the last position.
const CELL := 3.0                      ## Of the ground, which is drawn from the same points.
const FILE_CELL := 8.0                 ## Of the lookup of solid things.
const SHOULDER := 5.0                  ## Level ground beside the road; less in the quarry.

const GATE_SPACING := 62.0
const SHORTCUT_GATES: Array[int] = [264, 552] ## In the middle of the viaduct before the crane, and just before the trail.
const GATE_REACH := 28.0               ## Metres each side of the centreline, so well beyond the road.
## A lap needs the finish and the gates nearest to these points; all others may be skipped.
const KEY_POINTS: Array[Vector2] = [Vector2(592, 310), Vector2(455, 111), Vector2(204, 100), Vector2(72, 130)]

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
var noise := FastNoiseLite.new()
var grove: Array[Vector2] = []         ## Pines around the landing.

var _path_area: Rect2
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

## What another map replaces: its road, its trail and where its gates are.
func _route() -> Array[Vector4]:
	return ROUTE


func _trail() -> Array[Vector3]:
	return LOGGING_TRACK


## Where the road crosses itself.
func _crossing() -> Vector2:
	return CROSSING


func _trail_width() -> float:
	return LOGGING_WIDTH


func _shortcut_gates() -> Array[int]:
	return SHORTCUT_GATES


func _key_points() -> Array[Vector2]:
	return KEY_POINTS


func _lay_road() -> void:
	var route := _route()
	var points: Array[Vector4] = []
	for i in route.size():
		for k in 40:
			points.append(_spline(route, i, k / 40.0))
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
	var trail := _trail()
	var last := trail.size() - 1
	for i in last:
		for k in 12:
			path.append(trail[i].cubic_interpolate(trail[i + 1], trail[maxi(i - 1, 0)], trail[mini(i + 2, last)], k / 12.0))
	path.append(trail[-1])
	_path_area = Rect2(trail[0].x, trail[0].y, 0, 0)
	for p in path:
		_path_area = _path_area.expand(Vector2(p.x, p.y))
	_path_area = _path_area.grow(20.0)


static func _spline(route: Array[Vector4], i: int, t: float) -> Vector4:
	var n := route.size()
	var p := route[i].cubic_interpolate(route[(i + 1) % n], route[(i - 1 + n) % n], route[(i + 2) % n], t)
	var even := route[i].lerp(route[(i + 1) % n], smoothstep(0.0, 1.0, t))
	return Vector4(p.x, p.y, even.z, even.w) # Heights and widths must not overshoot.


static func _flat(p: Vector4) -> Vector2:
	return Vector2(p.x, p.y)


func _shape_ground() -> void:
	ground_points.resize(columns * rows)
	noise.frequency = 0.02
	for j in rows:
		var z := BOUNDS.position.y + j * CELL
		for i in columns:
			var x := BOUNDS.position.x + i * CELL
			ground_points[j * columns + i] = _wild_ground(x, z)
	# The logging track first, so that the road wins where they meet.
	var distances := PackedFloat32Array()
	var targets := PackedFloat32Array()
	distances.resize(ground_points.size())
	targets.resize(ground_points.size())
	distances.fill(INF)
	for i in path.size() - 1:
		_stamp(path[i], path[i + 1], _trail_width() / 2.0, distances, targets)
	_carve(distances, targets)
	distances.fill(INF)
	for i in count:
		var j := (i + 1) % count
		if not is_bridge(i):
			_stamp(Vector3(xs[i], zs[i], heights[i]), Vector3(xs[j], zs[j], heights[j]), halves[i], distances, targets)
		elif not (is_bridge((i + 4) % count) and is_bridge(posmod(i - 4, count))):
			# Keeps the banks from reaching under the first metres of the bridge.
			_stamp(Vector3(xs[i], zs[i], INF), Vector3(xs[j], zs[j], INF), halves[i], distances, targets)
	# The road below a bridge takes back the ground that the bridge kept free.
	for i in count:
		if not is_bridge(i) and heights[i] < 10.0 and Vector2(xs[i], zs[i]).distance_to(_crossing()) < 45.0:
			var next := (i + 1) % count
			_stamp(Vector3(xs[i], zs[i], heights[i]), Vector3(xs[next], zs[next], heights[next]), halves[i], distances, targets, true)
	_carve(distances, targets)


## The valley before anyone built a road.
func _wild_ground(x: float, z: float) -> float:
	var high := lerpf(17.0, 12.0, smoothstep(250.0, 330.0, x))
	var height := maxf(lerpf(4.0, high, smoothstep(293.0, 125.0, z)), lerpf(4.0, 9.0, smoothstep(210.0, 280.0, x))) # High banks where the bridge is.
	height += 15.0 * smoothstep(38.0, 16.0, Vector2(x, z).distance_to(HILL)) + noise.get_noise_2d(x, z) * 1.2
	var edge := from_pit(x, z)
	if edge < 12.0: # Rock breaks off in two steps.
		height = lerpf(PIT_FLOOR, height, 0.45 * smoothstep(-3.0, 1.0, edge) + 0.55 * smoothstep(7.0, 11.0, edge)) + noise.get_noise_2d(x * 3.0, z * 3.0) * 0.4
	var from_pillar := Vector2(x, z).distance_to(PILLAR) + noise.get_noise_2d(x * 4.0, z * 4.0) * 6.0
	height += 9.0 * smoothstep(29.0, 25.0, from_pillar) + 9.0 * smoothstep(19.0, 15.0, from_pillar)
	var from_river := absf(x - river_x(z))
	if z < DAM_Z:
		height = lerpf(LAKE_LEVEL - 4.0, height, smoothstep(LAKE_HALF, LAKE_HALF + 12.0, from_river))
	else:
		height = lerpf(-3.0, height, smoothstep(RIVER_HALF - 5.0, RIVER_HALF + 10.0, from_river + noise.get_noise_2d(x * 3.0, z * 3.0) * 5.0))
	# Rock walls close the world, except where the river runs through.
	var to_edge := minf(minf(x - BOUNDS.position.x, BOUNDS.end.x - x), minf(z - BOUNDS.position.y, BOUNDS.end.y - z))
	height += 13.0 * smoothstep(20.0, 9.0, to_edge + noise.get_noise_2d(x * 4.0, z * 4.0) * 6.0) * smoothstep(LAKE_HALF + 4.0, LAKE_HALF + 18.0, from_river)
	return height


## Metres outside the rough edge of the quarry, negative inside.
func from_pit(x: float, z: float) -> float:
	var at := Vector2(x, z)
	return minf(at.distance_to(Vector2(PIT.x, PIT.y)) - PIT.z, at.distance_to(Vector2(PIT_EAST.x, PIT_EAST.y)) - PIT_EAST.z) + noise.get_noise_2d(x * 2.0, z * 2.0) * 16.0


## Where the ground drops off right beside the road.
func is_rock(x: float, z: float) -> bool:
	return from_pit(x, z) < 14.0


## Notes, for the ground points around a piece of road, the distance beyond its level part.
func _stamp(a: Vector3, b: Vector3, half: float, distances: PackedFloat32Array, targets: PackedFloat32Array, over_bridge := false) -> void:
	var rock := is_rock(a.x, a.y)
	var shoulder := 3.0 if rock else SHOULDER
	var reach := half + shoulder + 12.0
	var along := Vector2(b.x - a.x, b.y - a.y)
	for j in range(maxi(0, floori((minf(a.y, b.y) - reach - BOUNDS.position.y) / CELL)), mini(rows, ceili((maxf(a.y, b.y) + reach - BOUNDS.position.y) / CELL) + 1)):
		for i in range(maxi(0, floori((minf(a.x, b.x) - reach - BOUNDS.position.x) / CELL)), mini(columns, ceili((maxf(a.x, b.x) + reach - BOUNDS.position.x) / CELL) + 1)):
			var p := Vector2(BOUNDS.position.x + i * CELL - a.x, BOUNDS.position.y + j * CELL - a.y)
			var t := clampf(p.dot(along) / along.length_squared(), 0.0, 1.0)
			var distance := maxf(0.0, p.distance_to(along * t) - half - shoulder) * (3.0 if rock else 1.0) + p.distance_to(along * t) * 0.001
			var k := j * columns + i
			if distance < distances[k] or over_bridge and targets[k] == INF and distance < 0.1:
				distances[k] = distance
				targets[k] = a.z if a.z == INF else lerpf(a.z, b.z, t)


func _carve(distances: PackedFloat32Array, targets: PackedFloat32Array) -> void:
	for k in ground_points.size():
		if distances[k] < 12.0 and targets[k] != INF:
			ground_points[k] = lerpf(targets[k], ground_points[k], smoothstep(0.0, 12.0, distances[k]))


## The road is carried by a deck here, so the ground is not raised to meet it.
func is_bridge(i: int) -> bool:
	return is_over_river(i) or is_viaduct(i)


func is_over_river(i: int) -> bool:
	return zs[i] > 300.0 and absf(xs[i] - river_x(zs[i])) < RIVER_HALF + 13.0


func is_viaduct(i: int, reach := 32.0) -> bool:
	return heights[i] > 15.0 and Vector2(xs[i], zs[i]).distance_to(CROSSING) < reach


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
	# The level arm of a tower crane at the highest bend: cars fly off its tip to the dam road.
	add_deck(Vector3(500, 27.0, 213), Vector3(513, 27.0, 152), 9.0, 1.0, "crane")
	for side: float in [-4.6, 4.6]: # Its lattice keeps cars on the arm, up to the last quarter.
		var across := Vector3(61, 0, 13).normalized() * side
		add_deck(Vector3(502.1, 28.2, 203) + across, Vector3(509.7, 28.2, 167.5) + across, 0.8, 2.0, "crane")
	# A dense wood up to the road and beyond its bend: only a jump off the end of the arm, turned in time, gets through.
	var random := RandomNumberGenerator.new()
	random.seed = 26 # Of 40 tried, the one that best lets good jumps through and stops the others.
	const ROOM := 4.7
	for column in int(112 / ROOM):
		for row in int(150 / ROOM):
			var at := Vector2(462 + (column + (row % 2) * 0.5) * ROOM, 26 + row * ROOM) + Vector2(random.randf(), random.randf()) * 3.2
			var from_middle := at.distance_to(Geometry2D.get_closest_point_to_segment(at, GROVE, Vector2(508, 145)))
			var chance := random.randf() # Drawn for every place, so that one tree less does not move the others.
			if landing_distance(at.x, at.y) > CLEARING and at.y < 180.0 and chance * 18.0 < 58.0 - from_middle - noise.get_noise_2d(at.x * 2.0, at.y * 2.0) * 30.0 and not is_way(at.x, at.y, 5.5) and terrain(at.x, at.y) < 16.0:
				grove.append(at)
				add_obstacle(at.x, at.y, 1.0)
	for i in count:
		if is_viaduct(i, 46.0): # Rests on solid ground at both ends. Slabs overlap, to close the bend.
			var along := (_at(i + 1, 0.0, heights[i + 1]) - _at(i, 0.0, heights[i])) * 0.25
			add_deck(_at(i, 0.0, heights[i]) - along, _at(i + 1, 0.0, heights[i + 1]) + along, halves[i] * 2.0, 1.2, "slab")
			for side: float in [-1.0, 1.0]:
				var from := _at(i, side * (halves[i] - 0.3), heights[i] + 1.0)
				var to := _at(i + 1, side * (halves[i + 1] - 0.3), heights[i + 1] + 1.0)
				add_deck(from, to, 0.6, 1.0, "rail")
	for i in range(0, count, 3):
		if zs[i] < 150.0 and absf(xs[i] - river_x(zs[i])) < LAKE_HALF + 4.0:
			for side: float in [-1.0, 1.0]:
				add_deck(_at(i, side * (halves[i] + 1.0), heights[i] + 1.2), _at(i + 3, side * (halves[i] + 1.0), heights[i] + 1.2), 1.0, 3.0, "slab")


func _build_places() -> void:
	# Village: a church with its tower to the street, and houses on both sides.
	add_deck(Vector3(181, 25.0, 70), Vector3(181, 25.0, 88), 9.0, 8.0, "church")
	for house in HOUSES:
		var i: int = house[1]
		var size: Vector3 = HOUSE_SIZES[house[0]]
		var side := signf(house[2])
		var at := _at(i, side * halves[i] + house[2] + side * size.z / 2.0, heights[i] + size.y)
		var turn := direction(i) - deg_to_rad(house[3]) + (PI if side > 0.0 else 0.0)
		var along := Vector3(cos(turn), 0, sin(turn)) * size.x / 2.0
		add_deck(at - along, at + along, size.z, 8.0, house[0])
	# Sawmill: the hall opens to the south, on the start; log stacks stand inside the first bend.
	add_deck(Vector3(138, 10.5, 351), Vector3(191, 10.5, 366), 13.5, 7.0, "mill")
	for k in 4:
		add_deck(Vector3(205 + k * 4.5, 9.8, 357 - k * 4.5), Vector3(195 + k * 4.5, 9.8, 347 - k * 4.5), 5.5, 5.0, "logs")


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
		if not range(0, 32).any(func(k: int) -> bool: return is_over_river((i + k) % count)) \
				and not _shortcut_gates().any(func(at: int) -> bool: return absi(i - at) < every / 2):
			gates.append(i)
	gates.append_array(_shortcut_gates())
	gates.sort()
	key_gates.append(0)
	for point in _key_points():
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


## For a car at height `from`: one that passes below is not on it.
func is_on_deck(x: float, z: float, from := INF) -> bool:
	return _decks.get(Vector2i(floori(x / FILE_CELL), floori(z / FILE_CELL)), []).any(
		func(deck: Dictionary) -> bool: 
			var top := _deck_height(deck, x, z)
			return top > -INF and top - deck.thickness < from + DECK_ROOM)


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
		var right := ground_points[k + 1]
		return near + (right - near) * u + (far - right) * v
	var below := ground_points[k + columns]
	return near + (below - near) * v + (far - below) * u


## True in the water or outside the world.
func is_lost(x: float, z: float, height: float) -> bool:
	if not BOUNDS.has_point(Vector2(x, z)) or height < -0.4:
		return true
	return z < DAM_Z and height < LAKE_LEVEL - 0.4 and absf(x - river_x(z)) < LAKE_HALF + 8.0


## In the wood under the crane.
func is_landing(x: float, z: float) -> bool:
	return Vector2(x, z).distance_to(GROVE) < 62.0


## Undergrowth of that wood, which slows cars down; the landing itself is clear.
func is_brush(x: float, z: float) -> bool:
	return is_landing(x, z) and landing_distance(x, z) > CLEARING and terrain(x, z) < 16.0


func landing_distance(x: float, z: float) -> float:
	var best := INF
	for n in LANDING.size() - 1:
		best = minf(best, Vector2(x, z).distance_to(Geometry2D.get_closest_point_to_segment(Vector2(x, z), LANDING[n], LANDING[n + 1])))
	return best


func is_on_logging_track(x: float, z: float) -> bool:
	return _path_distance(x, z) < _trail_width() / 2.0


func _path_distance(x: float, z: float) -> float:
	var best := INF
	if _path_area.has_point(Vector2(x, z)):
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
	return _path_distance(x, z) < _trail_width() / 2.0 + clearance or [Vector2.ZERO, Vector2(4, 4), Vector2(-4, 4), Vector2(4, -4), Vector2(-4, -4)].any(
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
## Every car asks at every step, so it jumps over the segments that are too far to matter.
func nearest(x: float, z: float, hint: int) -> void:
	const LONGEST := STEP * 1.05 # Of a segment.
	var best := INF
	var middle := posmod(hint, count)
	var reach := sqrt((x - xs[middle]) ** 2 + (z - zs[middle]) ** 2) + LONGEST # The nearest segment starts within it.
	var k := hint - SEARCH - 1
	while k < hint + SEARCH:
		k += 1
		var i := posmod(k, count)
		var ax := xs[i]
		var az := zs[i]
		var away := sqrt((x - ax) * (x - ax) + (z - az) * (z - az)) - reach
		if away > 0.0:
			k += maxi(0, int(away / LONGEST) - 1)
			continue
		var j := (i + 1) % count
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
