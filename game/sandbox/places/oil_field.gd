extends "res://sandbox/places/road_details.gd"
## The oil field, the railway and the pipeline: everything that works for the oil.

const OIL := Color("1d1a1b")
const PUMPS: Array[Vector3] = [] ## x, z, turn in degrees.


static func build(sandbox: Node3D) -> void:
	var field := new()
	field.world = sandbox
	field.track = sandbox.track
	field._draw()
	for pump in PUMPS:
		field._build_pump(Transform3D(Basis(Vector3.UP, deg_to_rad(pump.z)), Vector3(pump.x, field.track.terrain(pump.x, pump.y) - 0.05, pump.y)))


## The moving parts are nodes of their own, which desert.gd turns.
func _build_pump(at: Transform3D) -> void:
	world._put("pumpjack", [at])
	var pump := Node3D.new()
	pump.transform = at
	world.add_child(pump)
	for part: Array in [["pumpbeam", Vector3(0, 5.2, 0)], ["pumprod", Vector3.ZERO], ["pumpcrank", Vector3(-3.2, 1.9, 0)]]:
		world._place(part[0], [Transform3D()])
		var node: Node3D = world.get_child(-1)
		node.reparent(pump, false)
		node.position = part[1]
	world.pumps.append(pump)


## Every slick has run onto the road from something that leaks beside it.
func _draw_all() -> void:
	var leaks := { "barrelspill": [], "valve": [] }
	for n in DesertTrack.SLICKS.size():
		var slick := DesertTrack.SLICKS[n]
		var side := signf(slick.y)
		var source := Vector2(slick.x + 0.6, side * (track.halves[int(slick.x)] + 2.6))
		_stripe(range(9).map(func(k: int) -> Vector2:
			return Vector2(lerpf(slick.x, source.x, k / 8.0) + 0.16 * sin(k * 1.1 + n), lerpf(slick.y, source.y, k / 8.0))), 1.3, OIL)
		_draw_slick(_at(int(slick.x), slick.y), slick.z)
		var to_road := (_at(source.x, 0.0) - _at(source.x, source.y)) * Vector3(1, 0, 1)
		leaks[leaks.keys()[n % 2]].append(Transform3D(Basis.looking_at(-to_road).scaled(Vector3.ONE * 1.3), _at(source.x, source.y + side * 1.1, -0.05)))
	for prop: String in leaks:
		world._put(prop, leaks[prop])


## As wide as it is slippery: a stain in the dirt, a pale rim and dark oil, with the colours of a thin film on it.
func _draw_slick(middle: Vector3, radius: float) -> void:
	const CORNERS := 20
	var bends: Array = []
	var phase := rng.randf() * TAU
	for n in CORNERS:
		bends.append(Vector2.from_angle(n * TAU / CORNERS) * radius * (0.95 + 0.1 * sin(n * TAU / CORNERS * 3.0 + phase) + 0.06 * sin(n * TAU / CORNERS * 5.0 - phase) + rng.randf_range(-0.04, 0.04)))
	for layer: Array in [[1.16, Color("3f3026", 0.45)], [1.0, Color("7c6a56")], [0.95, OIL]]:
		_spill(middle, bends.map(func(c: Vector2) -> Vector2: return c * layer[0]), layer[1])
	# The film drifts to one side and thins out at its ends.
	var from := rng.randi() % CORNERS
	for band: Array in [[0.86, 0.14, 0, 9, Color("4a4052")], [0.72, 0.12, 1, 8, Color("3a4c4e")], [0.6, 0.09, 2, 7, Color("5f563f")], [0.55, 0.16, 12, 16, Color("37414a")]]:
		for n in range(band[2], band[3]):
			var inner := func(k: int) -> float: return band[0] - band[1] * sin(PI * (k - band[2]) / (band[3] - band[2]))
			_spill(middle, [bends[(from + n) % CORNERS] * band[0], bends[(from + n + 1) % CORNERS] * band[0], bends[(from + n + 1) % CORNERS] * inner.call(n + 1), bends[(from + n) % CORNERS] * inner.call(n)], band[4])
	for n in 5: # Drops round it.
		var drop: Vector2 = bends[rng.randi() % CORNERS] * rng.randf_range(1.15, 1.45)
		var size := rng.randf_range(0.12, 0.3)
		_spill(middle, range(6).map(func(k: int) -> Vector2: return drop + Vector2.from_angle(k * TAU / 6.0) * size), OIL)


## A flat shape of oil: its corners are metres from the middle, and lie on the ground.
func _spill(middle: Vector3, corners: Array, color: Color) -> void:
	flat.set_color(color)
	var points := corners.map(func(c: Vector2) -> Vector3:
		var p := middle + Vector3(c.x, 0, c.y)
		return Vector3(p.x, track.terrain(p.x, p.z) + 0.12, p.z))
	for n in range(1, points.size() - 1):
		for p: Vector3 in [points[0], points[n], points[n + 1]]:
			flat.add_vertex(p)
