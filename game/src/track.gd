class_name Track
extends RefCounted
## Closed centreline and the questions the driving simulation asks about it.

const WIDTH := 21.0
const STEPS := 16                  ## Segments per control point.
const SEARCH := 24                 ## Segments searched each way around the last position.
const CONTROL: Array[Vector2i] = [
	Vector2i(300, 2000), Vector2i(900, 2050), Vector2i(1500, 1950), Vector2i(2000, 2050),
	Vector2i(2600, 1950), Vector2i(2950, 1600), Vector2i(2700, 1250), Vector2i(2250, 1350),
	Vector2i(1850, 1550), Vector2i(1500, 1250), Vector2i(1850, 900), Vector2i(2400, 800),
	Vector2i(2850, 550), Vector2i(2500, 200), Vector2i(1900, 300), Vector2i(1400, 550),
	Vector2i(1000, 250), Vector2i(500, 250), Vector2i(250, 650), Vector2i(600, 950),
	Vector2i(1000, 1150), Vector2i(850, 1550), Vector2i(350, 1500), Vector2i(80, 1750),
] ## Decimetres.

## Gates are lines across the world, at these segments; the first is the finish.
## Normal gates may be skipped, key gates may not: shortcuts work only between two of them.
const GATES: Array[int] = [0, 24, 48, 80, 112, 144, 168, 192, 224, 248, 272, 304, 336, 360]
const KEY_GATES: Array[int] = [0, 80, 112, 192, 272] ## Segments.
const GATE_REACH := 28.0 ## Metres each side of the centreline, so well beyond the road.
const BOUNDS := Rect2(-55, -45, 415, 315) ## The world: x and z, in metres.
const CELL := 8.0

## Ramps rise along the track and end in a drop. The long sides slope down over RAMP_SIDE.
const RAMP_SIDE := 2.0
const RAMPS: Array[Dictionary] = [
	{ "index": 17, "offset": 0.0, "length": 13.0, "width": 13.0, "height": 1.9 },
	{ "index": 262, "offset": -3.0, "length": 11.0, "width": 11.0, "height": 1.6 },
]

var xs := PackedFloat64Array()
var zs := PackedFloat64Array()
var count: int
var _obstacles := {} # Cell -> Array of Vector3(x, z, radius).

# Result of the last nearest() call; fields avoid an allocation per car per step.
var near_index: int
var near_x: float
var near_z: float
var near_distance: float


func _init() -> void:
	var n := CONTROL.size()
	for i in n:
		var p0 := CONTROL[(i - 1 + n) % n]
		var p1 := CONTROL[i]
		var p2 := CONTROL[(i + 1) % n]
		var p3 := CONTROL[(i + 2) % n]
		for j in STEPS:
			var t := float(j) / STEPS
			xs.append(_catmull_rom(p0.x, p1.x, p2.x, p3.x, t) * 0.1)
			zs.append(_catmull_rom(p0.y, p1.y, p2.y, p3.y, t) * 0.1)
	count = xs.size()


static func _catmull_rom(a: float, b: float, c: float, d: float, t: float) -> float:
	return 0.5 * (2.0 * b + (c - a) * t + (2.0 * a - 5.0 * b + 4.0 * c - d) * t * t
		+ (3.0 * b - a - 3.0 * c + d) * t * t * t)


## Height of the ground at (x, z).
func ground(x: float, z: float) -> float:
	for ramp in RAMPS:
		var i: int = ramp.index
		var dx := x - xs[i]
		var dz := z - zs[i]
		if absf(dx) + absf(dz) > 40.0:
			continue
		var a := direction(i)
		var along: float = (dx * cos(a) + dz * sin(a)) / ramp.length
		var inside: float = ramp.width / 2.0 - absf(-dx * sin(a) + dz * cos(a) - ramp.offset)
		if along > 0.0 and along < 1.0 and inside > 0.0:
			return ramp.height * along * minf(1.0, inside / RAMP_SIDE)
	return 0.0


func direction(i: int) -> float:
	var j := (i + 1) % count
	return atan2(zs[j] - zs[i], xs[j] - xs[i])


## Solid round obstacle. It is filed under every cell from which a car could touch it.
func add_obstacle(x: float, z: float, radius: float) -> void:
	var reach := radius + 2.0
	for i in range(floori((x - reach) / CELL), floori((x + reach) / CELL) + 1):
		for j in range(floori((z - reach) / CELL), floori((z + reach) / CELL) + 1):
			_obstacles.get_or_add(Vector2i(i, j), []).append(Vector3(x, z, radius))


func obstacles_near(x: float, z: float) -> Array:
	return _obstacles.get(Vector2i(floori(x / CELL), floori(z / CELL)), [])


## Gate crossed by moving between two points: n + 1 forwards, -(n + 1) backwards, 0 for none.
func crossed(from_x: float, from_z: float, to_x: float, to_z: float) -> int:
	for n in GATES.size():
		var i := GATES[n]
		var a := direction(i)
		var before := (from_x - xs[i]) * cos(a) + (from_z - zs[i]) * sin(a)
		var after := (to_x - xs[i]) * cos(a) + (to_z - zs[i]) * sin(a)
		if (before < 0.0) != (after < 0.0) and absf(-(to_x - xs[i]) * sin(a) + (to_z - zs[i]) * cos(a)) < GATE_REACH:
			return n + 1 if after >= 0.0 else -(n + 1)
	return 0


## Like nearest(), for a car that may have cut across: off the road it also looks at one
## other stretch per step, so it finds the whole track again within a few steps.
func nearest_anywhere(x: float, z: float, hint: int, step: int) -> void:
	nearest(x, z, hint)
	if near_distance < WIDTH / 2.0:
		return
	var known := near_distance
	var i := near_index
	nearest(x, z, step * SEARCH * 2 % count)
	if near_distance >= known:
		nearest(x, z, i)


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
		# On a tie the lower index wins, so the finish line is crossed at one definite moment.
		if d < best or (d == best and i < near_index):
			best = d
			near_index = i
			near_x = px
			near_z = pz
	near_distance = sqrt(best)
