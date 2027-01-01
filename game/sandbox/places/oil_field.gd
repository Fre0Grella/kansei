extends "res://sandbox/places/road_details.gd"
## The oil field, the railway and the pipeline: everything that works for the oil.

const OIL := Color("1d1a1b")
const Quarry := preload("res://sandbox/places/quarry.gd")
const STAIN := Color("2e2621", 0.5)
## Everything here is bleached by the sun and smeared with oil.
const PAINT_OF := {
	"hut": { "shirt": Color("7f7560"), "rib": Color("6c6350") }, "beams": { "rust": Color("5e4436") }, "pipes": { "concrete": Color("6a5342") },
	"flood": { "yellow": Color("8a744c") }, "van": { "shirt": Color("7b6a52") }, "barrel": { "shirt": Color("74493a") },
}
## Segment, metres from the road's edge (positive = right of the driving direction), turn in degrees as seen on the screen.
const PUMPS: Array[Vector3] = [
	Vector3(125, 9, -14), Vector3(129, -14.5, 12), Vector3(149, -9, -24), Vector3(155, 9, -40), Vector3(168, 8, -20), Vector3(176, 12, 14),
	Vector3(187, 7.5, 8), Vector3(190, -9, -10), Vector3(203, 9, 20), Vector3(213, -10, -30), Vector3(222, 8, 70), Vector3(231, -9, 15), Vector3(239, -11, -18),
]
const TANKS: Array[Vector3] = [Vector3(137, 11, -33), Vector3(163, -15, 20), Vector3(226, -17, -60)] ## Pairs with a walkway.
const PLACES := {
	"hut": [Vector3(117, 9, -24), Vector3(182, 7, 6), Vector3(218, -8, 12)],
	"oillorry": [Vector3(126, -4.6, 147), Vector3(144, 5, -33), Vector3(193, 5.5, 176), Vector3(235, -5, 84)],
	"separator": [Vector3(146, 12, -33), Vector3(208, -9, 24)],
	"flare": [Vector3(151, 13, 0), Vector3(199, 11, 0)],
	"flood": [Vector3(122, 4, -40), Vector3(133, -4, -30), Vector3(160, 4.5, -50), Vector3(184, 4, 0), Vector3(206, 5, 30), Vector3(217, -4, -40), Vector3(236, 4.5, 60)],
	"beams": [Vector3(142, -8, -36), Vector3(185, -6, 10), Vector3(210, 6, 40)],
	"pipes": [Vector3(135, -6, 30), Vector3(177, -9, -40), Vector3(228, 5, 80)],
	"barrel": [Vector3(118, 5, 0), Vector3(118, 6, 0), Vector3(132, 3.6, 0), Vector3(142, -4, 0), Vector3(142, -5, 0), Vector3(178, 4, 0), Vector3(183, 3.6, 0), Vector3(209, -4, 0), Vector3(219, -4, 0), Vector3(219, -5, 0), Vector3(240, -4, 0)],
	"van": [Vector3(215, 4.5, 30)],
	"sawyer": [
		Vector3(117, 4.4, 10), Vector3(123, -3.4, 200), Vector3(124, 3.5, 30), Vector3(135, 3.6, -20), Vector3(143, 3.2, 160), Vector3(150, -3.6, 60), Vector3(154, 3.6, -30),
		Vector3(167, 3.4, 0), Vector3(183, 5, 40), Vector3(186, 3.4, -10), Vector3(194, 3.2, 180), Vector3(204, 3.8, 20), Vector3(214, -3.8, -30), Vector3(218, -3.4, 30), Vector3(230, -3.6, -60), Vector3(234, -3.3, 250),
	],
}
const RACKS: Array[Vector2] = [Vector2(120, 0), Vector2(158, 0)] ## Pipes over the road: segment, metres to the right.
## Pipes along the road, between the pumps and the tanks: segment, metres from its edge.
const PIPES: Array[Array] = [
	[Vector2(121, 5), Vector2(126, 4.6), Vector2(130, 8), Vector2(132, 15)],
	[Vector2(122, -5), Vector2(126, -13)],
	[Vector2(142, 13), Vector2(144, 17), Vector2(147, 17), Vector2(150, 16)],
	[Vector2(149, 11), Vector2(151, 6), Vector2(157, 4.5)],
	[Vector2(160, -5), Vector2(163, -6.5), Vector2(166, -14)],
	[Vector2(171, 12), Vector2(174, 7), Vector2(179.0, 5)],
	[Vector2(189, 12), Vector2(194, 11.5), Vector2(198, 12)],
	[Vector2(207, -14), Vector2(212, -17), Vector2(219, -17), Vector2(223, -12)],
]
const RAIL := Vector2(434, 250) ## First and last z of the railway.
const DERRICK := Vector3(587, 158, 8) ## x, z, turn.


static func build(sandbox: Node3D) -> void:
	var field := new()
	field.world = sandbox
	field.track = sandbox.track
	field._draw()
	field._build_field()
	field._build_railway()
	field._build_derrick()
	field._build_pipeline()


func _build_field() -> void:
	for pump in PUMPS:
		_build_pump(Quarry._by_road(world, int(pump.x), pump.y, pump.z))
	for prop: String in PLACES:
		_put(prop, PLACES[prop].map(func(p: Vector3) -> Transform3D: return Quarry._by_road(world, int(p.x), p.y, p.z)))
	world._place("flame", PLACES.flare.map(func(p: Vector3) -> Transform3D: return Quarry._by_road(world, int(p.x), p.y, 0.0).translated(Vector3.UP * 14.9)))
	var tanks: Array = []
	var walks: Array = []
	for pair in TANKS:
		var middle := Quarry._by_road(world, int(pair.x), pair.y, pair.z)
		tanks.append_array([middle.translated_local(Vector3(-6.5, -0.15, 0)), middle.translated_local(Vector3(6.5, -0.15, 0))])
		walks.append(middle.translated_local(Vector3(0.6, -0.15, 0)))
	world._put("oiltank", tanks)
	world._place("tankwalk", walks)
	world._put("piperack", RACKS.map(func(r: Vector2) -> Transform3D: return Transform3D(Basis(Vector3.UP, -track.direction(int(r.x)) - PI / 2.0), _at(r.x, r.y, 0.0))))
	for line in PIPES:
		_lay_pipe(line.map(func(p: Vector2) -> Vector2:
			var at: Vector3 = Quarry._by_road(world, int(p.x), p.y, 0.0).origin
			return Vector2(at.x, at.z)))
	_lay_pipe([Vector2(219, 244), Vector2(224, 205), Vector2(205, 165), Vector2(186, 130), Vector2(185, 118)]) # From the tanks to the trains.


func _put(prop: String, spots: Array) -> void:
	world._put(prop, spots, PAINT_OF.get(prop, {}))


## A pipe on feet through these points (x, z). It comes out of the ground at both ends.
func _lay_pipe(points: Array) -> void:
	const RADIUS := 0.36
	const HIGH := 1.0
	var joints: Array = []
	for n in points.size() - 1:
		var pieces := ceili(points[n].distance_to(points[n + 1]) / 6.0)
		for k in pieces + int(n == points.size() - 2):
			var on: Vector2 = points[n].lerp(points[n + 1], float(k) / pieces)
			joints.append(Vector3(on.x, track.terrain(on.x, on.y) + HIGH, on.y))
	var feet: Array = []
	for n in joints.size():
		var along: Vector3 = (joints[mini(n + 1, joints.size() - 1)] - joints[maxi(n - 1, 0)]) * Vector3(1, 0, 1)
		feet.append(Transform3D(Basis.looking_at(along).scaled(Vector3.ONE * 0.72), joints[n] + Vector3.DOWN * HIGH))
	world._put("pipefoot", feet)
	joints.push_front(joints[0] + Vector3(0.01, -1.5, 0))
	joints.append(joints[-1] + Vector3(0.01, -1.5, 0))
	world._place("tubing", range(joints.size() - 1).map(func(n: int) -> Transform3D: return _between(joints[n], joints[n + 1], RADIUS, RADIUS)))


## From a to b along its z: a pipe, a rail or a beam, made from a model that is one metre long.
static func _between(a: Vector3, b: Vector3, width: float, height: float) -> Transform3D:
	return Transform3D(Basis.looking_at(b - a) * Basis.from_scale(Vector3(width, height, a.distance_to(b))), (a + b) / 2.0)


## On the sleepers of the railway at this z.
func _on_rails(z: float) -> Vector3:
	var x := lerpf(215.0, 205.0, smoothstep(262.0, 372.0, z))
	var height := 0.0
	for n in range(-2, 3):
		height += track.terrain(x, z + n * 2.0) / 5.0
	return Vector3(x, height + 0.12, z)


func _build_railway() -> void:
	var sleepers: Array = []
	var planks: Array = []
	var rails: Array = []
	var bed := PackedVector2Array()
	var halves := PackedFloat64Array()
	var z := RAIL.x
	while z > RAIL.y:
		var on := _on_rails(z)
		var ahead := _on_rails(z - 1.1)
		var on_road := track.is_way(on.x, on.z, 1.0)
		if on_road:
			for across: float in [-1.7, -0.35, 0.35, 1.7]:
				planks.append(_between(on, ahead, 0.64, 0.2).translated_local(Vector3(across / 0.64, 0, 0)))
		else:
			sleepers.append(_between(on, ahead, 2.5, 0.16).scaled_local(Vector3(rng.randf_range(0.92, 1.08), 1, 0.3)))
		for side: float in [-0.75, 0.75]:
			rails.append(_between(on, ahead, 0.13, 0.2).translated_local(Vector3(side / 0.13, 0.45, 0)))
		bed.append(Vector2(on.x, on.z))
		halves.append(2.2 + 0.25 * sin(z * 1.3) + 0.2 * sin(z * 0.47))
		z -= 1.1
	world._add_mesh(world._way(bed, halves, 0.04), world._matte(Color("5f554b")))
	world._boxes(sleepers, Color("4a3a2e"))
	world._boxes(planks, Color("6b5845"))
	world._boxes(rails, Color("7a7068"))
	var standing := func(at: float) -> Transform3D: return Transform3D(Basis.looking_at(_on_rails(at - 4.0) - _on_rails(at + 4.0)), _on_rails(at) + Vector3.UP * 0.2)
	_put("diesel", [standing.call(361.0)])
	_put("tankwagon", [349.0, 337.4, 412.0, 423.6, 263.0].map(standing))
	_put("loadingrack", [standing.call(262.0).translated_local(Vector3(3.5, -0.3, 0))])
	_put("hut", [Transform3D(Basis(Vector3.UP, 0.45), Vector3(187, track.terrain(187, 382) - 0.1, 382))])
	_put("beams", [Transform3D(Basis(Vector3.UP, 1.4), Vector3(199, track.terrain(199, 366), 366)), Transform3D(Basis(Vector3.UP, 1.2), Vector3(212, track.terrain(212, 406), 406))])
	_put("sawyer", [Vector3(192.5, 385, 30), Vector3(201.4, 370.5, 200), Vector3(209.4, 404, -60)].map(func(p: Vector3) -> Transform3D: return Transform3D(Basis(Vector3.UP, deg_to_rad(p.z)), Vector3(p.x, track.terrain(p.x, p.y), p.y))))
	_put("crossing", [Vector2(210.3, 371.5), Vector2(199.6, 405.5)].map(func(at: Vector2) -> Transform3D: return Transform3D(Basis(Vector3.UP, 0.15), Vector3(at.x, track.terrain(at.x, at.y), at.y))))


## The well on the mesa, beside the bend where the pipeline begins.
func _build_derrick() -> void:
	var on := func(x: float, z: float, turn: float) -> Transform3D: return Transform3D(Basis(Vector3.UP, deg_to_rad(turn)), Vector3(x, track.terrain(x, z) - 0.1, z))
	_put("derrick", [on.call(DERRICK.x, DERRICK.y, DERRICK.z)])
	_put("oiltank", [on.call(591, 136, 20)])
	_put("hut", [on.call(588, 118, 24)])
	_put("oillorry", [on.call(596, 125, 100)])
	_put("pipes", [on.call(573, 167, 30), on.call(595, 148, 70)])
	_put("beams", [on.call(576, 150, 80)])
	_put("flood", [on.call(597, 153, 30), on.call(580, 171, -20)])
	_put("barrel", [on.call(594, 155, 0), on.call(595, 156.1, 0), on.call(593, 119, 0), on.call(583, 172, 0)])
	_put("sawyer", [on.call(593.4, 160, 60), on.call(590.5, 168.6, 120), on.call(589.2, 169.4, 250), on.call(594, 121, 90), on.call(576.6, 169.5, 20)])
	_lay_pipe([Vector2(588, 143), Vector2(579, 150), Vector2(577, 160), Vector2(579, 171)])


## The pipe that cars drive on. Both ends bend down into the ground beside the road.
func _build_pipeline() -> void:
	const FIRST := 31.0 # Metres along the deck where the pipe comes out, and where it goes in.
	const LAST := 136.0
	var from := DesertTrack.PIPE_FROM
	var ahead := (DesertTrack.PIPE_TO - from) / Vector2(DesertTrack.PIPE_TO.x - from.x, DesertTrack.PIPE_TO.z - from.z).length()
	var on := func(distance: float) -> Transform3D: return Transform3D(Basis.looking_at(ahead), from + ahead * distance + Vector3.UP * 0.03)
	var pieces := ceili((LAST - FIRST) / 3.0)
	world._place("pipedeck", range(pieces).map(func(n: int) -> Transform3D: return on.call(FIRST + (n + 0.5) * (LAST - FIRST) / pieces).scaled_local(Vector3(DesertTrack.PIPE_WIDTH / 6.5, 1, (LAST - FIRST) / pieces / 3.0))))
	var turned := Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO)
	world._place("pipeend", [on.call(FIRST), on.call(LAST) * turned].map(func(at: Transform3D) -> Transform3D: return at.scaled_local(Vector3(DesertTrack.PIPE_WIDTH / 6.5, 1, 1))))
	# A way of steel mats shows the road to it. They follow the ground, which is higher than the deck there.
	var mats: Array = []
	var edges: Array = []
	for n in range(13, 35):
		var mat: Transform3D = on.call(n)
		var side := mat.basis.x
		for across: float in [-3.4, 0.0, 3.4]:
			for along: float in [-1.0, 0.0, 1.0]:
				var at := mat.origin + side * across + ahead * along
				mat.origin.y = maxf(mat.origin.y, track.terrain(at.x, at.z) + 0.04)
		mats.append(mat.scaled_local(Vector3(DesertTrack.PIPE_WIDTH - 0.5, 0.14, 0.86)))
		for s: float in [-1.0, 1.0]:
			edges.append(mat.translated_local(Vector3(s * (DesertTrack.PIPE_WIDTH / 2.0 - 0.15), 0.03, 0)).scaled_local(Vector3(0.3, 0.2, 1.05)))
	world._boxes(mats, Color("5d574f"))
	world._boxes(edges, Color("94763c"))
	var trestles: Array = []
	for distance in range(39, 130, 13):
		var saddle: Vector3 = on.call(distance).origin + Vector3.DOWN * 6.5
		if track.terrain(saddle.x, saddle.z) < saddle.y + 1.0:
			trestles.append(Transform3D(Basis.looking_at(ahead * Vector3(1, 0, 1)), saddle))
	world._place("trestle", trestles)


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
	for pump in PUMPS + TANKS:
		_blob(pump.x, pump.y + signf(pump.y) * track.halves[int(pump.x)], 13, 8, STAIN)
	for lorry: Vector3 in PLACES.oillorry: # Where it left the road.
		var across := lorry.y + signf(lorry.y) * track.halves[int(lorry.x)]
		_tyres(lorry.x + 9.0, lorry.x + 1.0, across - signf(across) * 7.0, across, 0.6, 1.9, STAIN)
	_box(375.3, 0.0, 0.5, 2.0 * track.halves[375] - 1.6, world.road_look.paint) # Stop: trains.
	_box(376.0, 0.0, 0.5, 2.0 * track.halves[375] - 1.6, world.road_look.paint)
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
