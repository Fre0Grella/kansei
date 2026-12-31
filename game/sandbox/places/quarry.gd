## The quarry at work: crane, machines and everything along its road.

const CONCRETE := Color("8f8c83")
const PAINT := Color("d9d2bd")
const HELMET := Color("d9a02c")
const VEST := Color("c8642a")
## Segment, metres from the road's edge (positive = right of the driving direction), turn in degrees.
const PLACES := {
	"hut": [Vector3(120, -9, 24), Vector3(123, -10, 24), Vector3(173, -9, -14), Vector3(310, -9, 14), Vector3(338, 7, -12)],
	"crusher": [Vector3(162, -14, 0)],
	"digger": [
		Vector3(136, -12, 70), Vector3(155, 13, 20), Vector3(183, -14, -30), Vector3(191, 11, 80),
		Vector3(216, 17, 40), Vector3(243, 13, -60), Vector3(322, 6, 60),
	],
	"reacher": [Vector3(178, -4.8, 135)],
	"dumper": [
		Vector3(113, -8, -42), Vector3(147, 8, -70), Vector3(170, -9, 80), Vector3(181, 9, -125), Vector3(189, -8, 172),
		Vector3(209, 12, 110), Vector3(223, 13, 80), Vector3(235, 14, 35), Vector3(249, 15, 5), Vector3(313, -6.5, -20), Vector3(332, 8, 10),
	],
	"heap": [
		Vector3(133, -11, 0), Vector3(151, 11, 60), Vector3(154, -13, 200), Vector3(168, 11, 90), Vector3(186, -14, 40),
		Vector3(196, 11, 0), Vector3(205, 15, 130), Vector3(219, 16, 70), Vector3(229, 17, 0), Vector3(238, 21, 200), Vector3(308, -13, 30),
	],
	"pipes": [Vector3(127, -8, 24), Vector3(143, 8, 30), Vector3(174, 9, 10), Vector3(200, -7, 60), Vector3(212, -9, 20), Vector3(306, -7, 10), Vector3(326, 7, -20)],
	"beams": [Vector3(115, -8, 40), Vector3(159, 8, 8), Vector3(195, -8, 80), Vector3(214, 11, 20), Vector3(342, 6, -30)],
	"blocks": [Vector3(110, -7, 40), Vector3(121, 6, 60), Vector3(166, 7, 0), Vector3(177, 6, 40), Vector3(202, 9, 120), Vector3(218, -8, 0), Vector3(330, 5, 80)],
	"flood": [Vector3(125, -4, 40), Vector3(141, 5, -20), Vector3(159, -4.5, 0), Vector3(175, -4, -20), Vector3(187, 4, -60), Vector3(205, 6, 0), Vector3(228, 7, 20), Vector3(311, -4, 10), Vector3(333, 4, -30)],
	"barrel": [
		Vector3(119, -4, 0), Vector3(118, -5, 0), Vector3(124, -4.6, 0), Vector3(160, -5.5, 0), Vector3(161, -4.4, 0), Vector3(161, -5.6, 0),
		Vector3(172, -4.4, 0), Vector3(180, 4, 0), Vector3(181, 4.6, 0), Vector3(312, -5, 0), Vector3(328, 3.5, 0), Vector3(337, 3.6, 0),
	],
	"person": [
		Vector3(117, -5, 20), Vector3(122, -4, 40), Vector3(135, -4, 30), Vector3(158, -3.5, 0), Vector3(164, -4.2, -20), Vector3(171, -4, 10), Vector3(180, -4, -30),
		Vector3(185, 4, -60), Vector3(198, 3.5, 0), Vector3(207, 3.2, 10), Vector3(309, -3.5, 0), Vector3(315, -3.5, -20), Vector3(327, 3.5, -40), Vector3(336, 4, -20),
	],
}


static func build(world: Node3D) -> void:
	_build_crane(world)
	_build_overhead(world)
	_build_edges(world)
	for prop: String in PLACES:
		var spots: Array = PLACES[prop].map(func(p: Vector3) -> Transform3D: return _by_road(world, int(p.x), p.y, p.z))
		_put(world, prop, spots, { "hair": HELMET, "shirt": VEST } if prop == "person" else {})


## Draws props and keeps the scattered stones and trees out of them.
static func _put(world: Node3D, prop: String, spots: Array, paint := {}) -> void:
	for spot: Transform3D in spots:
		for circle: Vector3 in world.SOLID.get(prop, [Vector3.ZERO]):
			var at := spot * Vector3(circle.x, 0, circle.y)
			world.taken.append(Vector2(at.x, at.z))
	world._place(prop, spots, paint)


## Standing on the ground beside the road, turned as seen on the screen.
static func _by_road(world: Node3D, i: int, from_edge: float, turn: float) -> Transform3D:
	var at: Vector3 = world._side(i, from_edge + signf(from_edge) * world.track.halves[i], 0.0)
	at.y = world.track.terrain(at.x, at.z) - 0.1
	return Transform3D(Basis(Vector3.UP, deg_to_rad(turn)), at)


## A piece that follows the road's edge from this segment to the next: x along the road, z to its right.
static func _on_edge(world: Node3D, i: int, from_edge: float) -> Transform3D:
	var offset: float = from_edge + signf(from_edge) * world.track.halves[i]
	var a: Vector3 = world._side(i, offset, world.track.heights[i] - 0.1)
	var b: Vector3 = world._side(i + 1, offset, world.track.heights[i + 1] - 0.1)
	var along := (b - a) / Track.STEP
	return Transform3D(Basis(along, Vector3.UP, along.cross(Vector3.UP).normalized()), (a + b) / 2.0)


## The shortcut: a tower crane whose level jib leaves the highest bend and ends in the air.
static func _build_crane(world: Node3D) -> void:
	const FIRST := 12.0 # Metres along the deck, where it is clear of the road.
	const MAST := 27.0 # There the crag has dropped away, so that the mast is seen.
	const APEX := 14.2
	const OPEN := 3 # Pieces without sides at the end, as in Track.
	var deck: Dictionary = world.track.decks.filter(func(d: Dictionary) -> bool: return d.look == "crane")[0]
	var ahead: Vector3 = (deck.b - deck.a).normalized()
	var right := ahead.cross(Vector3.UP)
	var on_jib := func(distance: float, across: float, up := 0.0) -> Vector3: return deck.a + ahead * distance + right * across + Vector3.UP * up
	var basis := Basis(right, Vector3.UP, -ahead)
	_put(world, "crane", [Transform3D(basis, on_jib.call(MAST, 0.0))])

	var length: float = deck.a.distance_to(deck.b) - FIRST
	world._place("hook", [Transform3D(basis, on_jib.call(length + FIRST - 6.0, 5.6))])
	var amount := roundi(length / 5.0)
	var pieces_at := range(amount).map(func(n: int) -> Transform3D:
		return Transform3D(basis * Basis.from_scale(Vector3(1, 1, length / amount / 5.0)), on_jib.call(FIRST + (n + 0.5) * length / amount, 0.0, 0.05)))
	world._place("boom", pieces_at.slice(0, -OPEN))
	world._place("boomtip", pieces_at.slice(-OPEN))
	var top: Vector3 = on_jib.call(MAST, 0.0, -4.8)
	var height: float = top.y - world.track.terrain(top.x, top.z) + 1.0
	var pieces := ceili(height / 5.0)
	world._place("mast", range(pieces).map(func(n: int) -> Transform3D:
		return Transform3D(basis * Basis.from_scale(Vector3(1.75, height / pieces / 5.0, 1.75)), top + Vector3.DOWN * (n + 1) * height / pieces)))
	world._boxes([Transform3D(basis * Basis.from_scale(Vector3(7.4, 6, 7.4)), top + Vector3.DOWN * (height + 2.6))], CONCRETE)

	var bars: Array = []
	for s: float in [-1.0, 1.0]:
		for end: Vector2 in [Vector2(MAST - 10.0, 1.9), Vector2(MAST + 16.0, 1.4), Vector2(length + FIRST - 16.5, 1.4)]:
			var from: Vector3 = on_jib.call(MAST, s * 2.7, APEX)
			var to: Vector3 = on_jib.call(end.x, s * 4.75, end.y)
			bars.append(Transform3D(Basis.looking_at(to - from) * Basis.from_scale(Vector3(0.24, 0.24, from.distance_to(to))), (from + to) / 2.0))
	world._boxes(bars, Color("3a3a3c"))
	var bands := { Color("9a3a2c"): [], PAINT: [] } # Frame at the open end, and arrows on the deck.
	for s: float in [-1.0, 1.0]:
		for n in 5:
			bands[bands.keys()[n % 2]].append(Transform3D(basis * Basis.from_scale(Vector3(0.6, 0.62, 0.6)), on_jib.call(length + FIRST - 0.3, s * 4.8, -0.3 + n * 0.62)))
		var distance := FIRST + 2.5
		while distance < length + FIRST - 2.0:
			bands[PAINT].append(Transform3D(basis * Basis(Vector3.UP, s * 0.7) * Basis.from_scale(Vector3(0.5, 0.06, 2.6)), on_jib.call(distance, s * 0.8, 0.13)))
			distance += 6.0
	for color: Color in bands:
		world._boxes(bands[color], color)

	# Dirt from the road's edge to the deck. Narrow strips, so that it follows every fold of the ground.
	for across: float in [-4.0, -2.0, 0.0, 2.0, 4.0]:
		var strip := PackedVector2Array()
		var halves := PackedFloat64Array()
		for n in 28:
			var p: Vector3 = on_jib.call(n * 0.5, across)
			if not _on_road(world, p, -0.5):
				strip.append(Vector2(p.x, p.z))
				halves.append(1.01)
		if strip.size() > 1:
			world._add_mesh(world._way(strip, halves, 0.07), world._matte(Color("877c68")))
	var barriers: Array = []
	var cones: Array = []
	for n in 12:
		var spot: Vector3 = on_jib.call(1.0 + n, -5.6 - (12 - n) * 0.12)
		spot.y = world.track.terrain(spot.x, spot.z) - 0.05
		if _on_road(world, spot, 0.6):
			continue
		if n % 3 == 1:
			barriers.append(Transform3D(Basis(ahead, Vector3.UP, right), spot))
		cones.append(Transform3D(Basis.from_scale(Vector3.ONE * 1.4), spot - right * 0.8))
	world._place("barrier", barriers)
	world._place("cone", cones)


static func _on_road(world: Node3D, at: Vector3, clearance: float) -> bool:
	return range(280, 300).any(func(i: int) -> bool:
		return Vector2(world.track.xs[i] - at.x, world.track.zs[i] - at.z).length() < world.track.halves[i] + clearance)


## What reaches over the road: two gates, the conveyor and another tower crane on the stone pillar.
static func _build_overhead(world: Node3D) -> void:
	var gates: Array = []
	for i: int in [117, 330]:
		var along: float = world.track.direction(i)
		gates.append(Transform3D(Basis(Vector3.UP, -along - PI / 2), Vector3(world.track.xs[i], world.track.heights[i] - 0.1, world.track.zs[i])))
	_put(world, "gate", gates)
	_put(world, "conveyor", [Transform3D(Basis(Vector3.UP, 0.06), Vector3(world.track.xs[168], world.track.heights[168] - 0.1, world.track.zs[168]))])

	const FOOT := Vector2(548, 333)
	const LIFT := 15.0 # Three pieces of mast.
	var to := Vector2(world.track.xs[215], world.track.zs[215]) - FOOT
	var foot := Vector3(FOOT.x, world.track.terrain(FOOT.x, FOOT.y) - 0.2, FOOT.y)
	var turn := Basis(Vector3.UP, atan2(-to.x, -to.y))
	world._place("mast", [0, 1, 2].map(func(n: int) -> Transform3D: return Transform3D(turn, foot + Vector3.UP * n * 5.0)))
	world._place("jib", [Transform3D(turn, foot + Vector3.UP * (LIFT + 0.6))])
	world._boxes([Transform3D(turn * Basis.from_scale(Vector3(5, 3, 5)), foot + Vector3.DOWN)], CONCRETE)
	world.taken.append(FOOT)


## Rails, cones and signs where the road runs along a drop.
static func _build_edges(world: Node3D) -> void:
	var rails: Array = []
	var cones: Array = []
	var chevrons: Array = []
	for i in range(206, 249):
		rails.append(_on_edge(world, i, -1.9))
		if i > 218:
			rails.append(_on_edge(world, i, 1.9))
	for i in range(280, 319):
		if i < 296 or i > 301:
			rails.append(_on_edge(world, i, 1.9))
	# Someone went through here: the rail is bent outwards and its end hangs over the cliff.
	for bent: Array in [[296, 0.35, -0.12, 0.5], [297, 0.8, -0.5, 1.6], [301, -0.45, 0.15, 0.6], [300, -0.9, 0.5, 1.9]]:
		var piece := _on_edge(world, bent[0], 1.9)
		piece.basis = piece.basis * Basis.from_euler(Vector3(0.3, -bent[1], bent[2]))
		piece.origin += piece.basis.z.normalized() * bent[3] + Vector3.DOWN * bent[3] * 0.35
		rails.append(piece)
	world._place("railing", rails)
	for i in range(294, 304):
		cones.append(_on_edge(world, i, 0.9))
	for i in range(306, 320, 3):
		chevrons.append(_on_edge(world, i, 3.4))
	for i in range(268, 284, 4):
		chevrons.append(_by_road(world, i, -2.2, 10.0))
		chevrons[-1].origin.y = world.track.heights[i] - 0.1
	for i in range(196, 214, 4):
		chevrons.append(_on_edge(world, i, -3.2))
	for i: int in [131, 134, 137, 145, 147, 149, 183, 185, 187]:
		cones.append(_by_road(world, i, -1.3, 0.0))
	world._place("cone", cones.map(func(t: Transform3D) -> Transform3D: return t.scaled_local(Vector3.ONE * 1.4)))
	world._place("chevron", chevrons)
	var barriers: Array = []
	for row: Vector3 in [Vector3(297, 2.0, 8), Vector3(298, 1.7, -6), Vector3(299, 2.1, 12), Vector3(300, 1.8, -10)]:
		var spot := _on_edge(world, int(row.x), row.y)
		barriers.append(spot.rotated_local(Vector3.UP, deg_to_rad(row.z)))
	for i: int in [156, 157, 176, 193, 194, 308]:
		barriers.append(_on_edge(world, i, -2.6))
	world._place("barrier", barriers)
