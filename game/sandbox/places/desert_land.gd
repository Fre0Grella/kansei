extends "res://sandbox/places/road_details.gd"
## Nature and wear: plants, stones, the salt lake, and what years of sun and races left on the road.

const Village := preload("res://sandbox/places/village.gd")
const KEEP := Color.TRANSPARENT # The colours of the model.
const SALT_LINE := Color(0.33, 0.3, 0.25, 0.5)
const WORN := Color("a39a86") # Old paint.

## Bends to warn of: segment, 1 for right.
const TURNS: Array[Vector2i] = [Vector2i(128, -1), Vector2i(290, -1), Vector2i(491, 1), Vector2i(694, -1), Vector2i(776, -1)]
const RUBBER_MARKS: Array[Vector4] = [
	Vector4(6, 18, -4, 3), Vector4(22, 40, 4, -4), Vector4(60, 80, -4, 4), Vector4(108, 128, 4, -5), Vector4(140, 158, 5, -3), Vector4(161, 177, 3, -5),
	Vector4(182, 203, -5, 3), Vector4(205, 220, -3, 4), Vector4(224, 240, 4, -4), Vector4(250, 268, -4, 5), Vector4(294, 303, 5, 0), Vector4(396, 418, 5, -4),
	Vector4(440, 460, -4, 4), Vector4(473, 488, 4, -5), Vector4(495, 512, -5, 3), Vector4(514, 530, -3, 5), Vector4(562, 580, -3, 4), Vector4(588, 606, 4, -3),
	Vector4(656, 676, -3, 4), Vector4(690, 708, 4, -4), Vector4(710, 728, 5, -3), Vector4(742, 759, -4, 4), Vector4(761, 777, -3, 5), Vector4(779, 796, 4, -5),
	Vector4(799, 818, 5, -3), Vector4(832, 846, -3, 3),
]
const PATCHES: Array[Vector4] = [
	Vector4(32, 4, 8, 3.4), Vector4(69, -4, 6, 4), Vector4(93, 3.5, 7, 3), Vector4(150, 4, 8, 4), Vector4(198, -4, 9, 3.5), Vector4(236, 4, 7, 3.4), Vector4(277, -4, 8, 3),
	Vector4(426, 3.5, 7, 3.5), Vector4(465, -4, 8, 4), Vector4(519, 4, 9, 4), Vector4(552, -4, 7, 3.4), Vector4(643, 4, 9, 4), Vector4(683, -4, 7, 3.5), Vector4(736, 4, 8, 4), Vector4(808, -4, 6, 4),
]
const SPLITS: Array[Vector3] = [
	Vector3(27, -6, 5), Vector3(40, 2, 6), Vector3(85, 6, -6), Vector3(101, -6, 5), Vector3(134, 2, 7), Vector3(169, 7, -7), Vector3(190, -7, 6), Vector3(213, 2, 6),
	Vector3(245, 7, -6), Vector3(261, -7, 6), Vector3(284, 6, -7), Vector3(405, -6, 6), Vector3(433, 6, -6), Vector3(454, -6, 5), Vector3(480, 7, -6), Vector3(506, -7, 7),
	Vector3(540, 3, 7), Vector3(559, -7, 6), Vector3(584, 7, -7), Vector3(639, -3, 6), Vector3(671, 7, -6), Vector3(697, -7, 7), Vector3(723, 2, 6), Vector3(751, 7, -7), Vector3(790, -3, 6), Vector3(825, 6, -6),
]
## Along the road: segment, metres from its edge (negative on the left of the driving direction), turn in degrees.
const BESIDE := {
	"hoodoo": [
		Vector3(88, -12, 0), Vector3(166, 13, 60), Vector3(206, -12, 0), Vector3(262, 12, 120), Vector3(276, -11, 40), Vector3(300, -9, 200), Vector3(425, -11, 60),
		Vector3(444, 13, 0), Vector3(485, -13, 90), Vector3(524, -12, 0), Vector3(553, -12, 30), Vector3(578, 12, 200), Vector3(642, 14, 70), Vector3(682, 11, 0), Vector3(748, -14, 120),
	],
	"bones": [Vector3(96, 9, 200), Vector3(664, -9, 0), Vector3(734, -9, 20)],
	"vulture": [Vector3(96.9, 8, 20), Vector3(95, 11, 190), Vector3(664.9, -7, 30), Vector3(734.8, -7, 0)],
}
## Stones and plants: how many, smallest and largest, metres off the road, metres apart.
const PLANTS := {
	"ledge": [26, 0.8, 1.3, 5.0, 16.0], "boulder": [64, 0.7, 1.3, 4.0, 7.0], "rubble": [44, 0.8, 1.2, 4.0, 9.0], "snag": [18, 0.8, 1.2, 4.0, 12.0],
	"joshua": [46, 0.85, 1.3, 4.0, 6.0], "saguaro": [78, 0.7, 1.2, 3.5, 5.0], "cacti": [56, 0.7, 1.2, 2.0, 3.0], "prickly": [100, 0.7, 1.3, 2.0, 3.0],
	"agave": [85, 0.8, 1.3, 2.0, 2.5], "sage": [540, 0.7, 1.5, 1.6, 1.5], "drygrass": [1500, 0.8, 1.5, 0.8, 0.0], "rock": [180, 0.3, 1.1, 2.2, 2.5], "pebble": [500, 0.5, 1.4, 0.6, 0.0],
}


static func build(sandbox: Node3D) -> void:
	var land := new()
	land.world = sandbox
	land.track = sandbox.track
	land._draw()


func _draw_all() -> void:
	_clear_plots()
	_start_boxes()
	_arrows(TURNS)
	_wear(RUBBER_MARKS, PATCHES, SPLITS)
	_draw_shield(88)
	_draw_shield(638)
	_draw_edges()
	_draw_dirt()
	for prop: String in BESIDE:
		world._put(prop, BESIDE[prop].map(func(p: Vector3) -> Transform3D: return Village._beside(world, p)))
	var arch: Transform3D = Village._beside(world, Vector3(268, 0.01, 90)) # Across the road.
	arch.origin = world._side(268, 0.0, track.heights[268] - 0.3)
	world._put("stonearch", [arch])
	# Boards on the outside of the two sharp bends to the left. They face the viewer.
	world._put("chevron", [139, 144, 149, 701, 706, 711].map(func(i: int) -> Transform3D:
		return Transform3D(Basis(Vector3.UP, 0.25), _at(i, track.halves[i] + 3.5, 0.0))), { "red": Color("7a4232"), "white": WORN })
	for i: int in track.key_gates.slice(1):
		for s: float in [-1.0, 1.0]:
			world._build_flag(_at(i, s * (track.halves[i] + 2.0), 0.0))
	_plant()
	_draw_lake()
	_build_life()


## Nothing grows where others have built.
func _clear_plots() -> void:
	for cell: Array in track._obstacles.values():
		for circle: Vector3 in cell:
			var from := Vector2i(((Vector2(circle.x, circle.y) - Track.BOUNDS.position - Vector2.ONE * (circle.z + 1.5)) / Track.CELL).round())
			var to := Vector2i(((Vector2(circle.x, circle.y) - Track.BOUNDS.position + Vector2.ONE * (circle.z + 1.5)) / Track.CELL).round())
			for x in range(from.x, to.x + 1):
				for z in range(from.y, to.y + 1):
					world.biomes[Vector2i(x, z)]["plants"] = 0.0


func _plant() -> void:
	var land := Track.BOUNDS.grow(-6.0)
	for prop: String in PLANTS:
		var p: Array = PLANTS[prop]
		world._scatter(prop, p[0], rng, p[1], p[2], "plants", land, p[3], p[4], Color("7a5c47") if prop in ["rock", "pebble"] else KEEP)
	var lake := Rect2(14, 190, 110, 190)
	world._scatter("saltcrust", 46, rng, 0.6, 1.3, "salt", lake, 2.0, 7.0, KEEP)
	world._scatter("cobbles", 40, rng, 0.6, 1.3, "salt", lake, 1.0, 3.0, KEEP)


## Vultures over what has died, and weeds that the wind rolls over the road.
func _build_life() -> void:
	for spot: Vector3 in [Vector3(96, 9, 15), Vector3(476, 24, 12), Vector3(664, -9, 14), Vector3(734, -9, 15)]: # Segment, metres from the edge, height.
		var middle := Node3D.new()
		middle.position = Village._beside(world, Vector3(spot.x, spot.y, 0)).origin + Vector3.UP * spot.z
		world.add_child(middle)
		world.vultures.append(middle)
		for n in 3:
			world._build_bird(rng)
			var bird: Node3D = world.birds.pop_back() # It soars: no beating wings.
			bird.reparent(middle, false)
			bird.position = Vector3(7.0 + n * 3.0, n * 1.2, 0).rotated(Vector3.UP, n * 2.3)
			bird.rotation.y = n * 2.3
			for wing: MeshInstance3D in bird.get_children():
				wing.material_override = world._matte(Color("3a302a"))
	for i: int in [44, 90, 150, 200, 404, 452, 506, 552, 590, 650, 690, 750, 800]:
		world._place("tumbleweed", [Transform3D(Basis(), Vector3.DOWN * 0.6)])
		var weed := Node3D.new()
		weed.set_meta("middle", _at(i, 0.0))
		world.add_child(weed)
		world.get_child(-2).reparent(weed, false)
		world.tumbleweeds.append(weed)


# ---------- Drawings ----------

## A shape with its middle at a place, the way the camera sees it: x to the right, y towards the viewer.
func _sign(at: Vector3, corners: Array, color: Color) -> void:
	flat.set_color(color)
	for n in corners.size():
		for c: Vector2 in [Vector2.ZERO, corners[n], corners[(n + 1) % corners.size()]]:
			flat.add_vertex(Vector3(at.x + c.x, track.terrain(at.x + c.x, at.z + c.y) + 0.12, at.z + c.y))


## The badge of this highway: the sun over a mesa.
func _draw_shield(i: int) -> void:
	const INK := Color("4b4743")
	var at := _at(i, 0.0)
	var badge := [Vector2(-4, -4.6), Vector2(-2, -4.1), Vector2(0, -4.9), Vector2(2, -4.1), Vector2(4, -4.6), Vector2(4.7, -1), Vector2(3.6, 2.8), Vector2(0, 5.2), Vector2(-3.6, 2.8), Vector2(-4.7, -1)]
	_sign(at, badge, WORN)
	_sign(at, badge.map(func(c: Vector2) -> Vector2: return c * 0.87), INK)
	_sign(at + Vector3(0.9, 0, -1.2), range(12).map(func(n: int) -> Vector2: return Vector2.from_angle(n * TAU / 12.0) * 1.7), Color("a8794a"))
	_sign(at + Vector3(0, 0, 0.9), [Vector2(-3.7, 0.9), Vector2(-2.5, 0.5), Vector2(-2.0, -1.0), Vector2(1.1, -1.0), Vector2(1.6, 0.5), Vector2(3.7, 0.9)], Color("8d5c45"))
	_sign(at + Vector3(0, 0, 2.3), [Vector2(-3.3, -0.25), Vector2(3.3, -0.25), Vector2(2.9, 0.25), Vector2(-2.9, 0.25)], WORN)


## The road ends at the slot canyon: sand has drifted over the asphalt there, the edge is bare rock, and signs warn of it.
func _draw_edges() -> void:
	const PIECE := 0.7 # Metres across.
	var rock: Color = world.LAYERS[5]
	var gap := range(track.count).filter(track.is_over_river)
	var stones: Array = []
	for side: Array in [[gap[0] - 1, 1.0], [gap[-1] + 1, -1.0]]:
		var edge: int = side[0]
		var out: float = side[1] / Track.STEP
		var half: float = track.halves[edge] + 1.0
		var phase := rng.randf() * TAU
		var drift := func(across: float) -> float: # Metres before the edge where the sand begins: in tongues, longer at the sides.
			return 12.5 + 2.6 * sin(across * 0.75 + phase) + 1.3 * sin(across * 1.9 - phase) + 5.0 * pow(absf(across) / half, 2.0)
		var bare := 2.5
		for n in ceili(2.0 * half / PIECE):
			var sides := Vector2(n, n + 1) * PIECE - Vector2.ONE * half
			var sand := Vector2(drift.call(sides.x), drift.call(sides.y))
			for layer: Array in [[2.4, 0.3], [1.1, 0.5], [0.0, 1.0]]: # It thins out.
				_cover(edge, out, sides, sand + Vector2.ONE * layer[0], Color(world.ROAD_SAND, layer[1]))
			var next := clampf(bare + rng.randf_range(-1.3, 1.3), 1.2, 4.5)
			_cover(edge, out, sides, Vector2(bare, next), rock.darkened(rng.randf_range(0.0, 0.1)))
			bare = next
		for lane: Vector2 in [Vector2(-4, -3), Vector2(-1.5, 0.5), Vector2(1, -0.5), Vector2(4.5, 3)]: # Of all who have jumped here.
			_tyres(edge - out * 15.0, edge - out * 0.5, lane.x, lane.y, 0.5, 1.7, Color(rock.darkened(0.25), 0.45))
		for n in 26:
			stones.append(Vector3(edge - out * rng.randf_range(0.0, 9.0), rng.randf_range(-half, half), rng.randf_range(0.6, 1.2)))
	_pebbles(stones, rock)
	world._put("danger", [Vector3(gap[0] - 22, 3, 0), Vector3(gap[0] - 22, -3, 0), Vector3(gap[0] - 5, 3, 0), Vector3(gap[0] - 5, -3, 0)].map(func(p: Vector3) -> Transform3D:
		return Transform3D(Basis(Vector3.UP, 0.2), Village._beside(world, p).origin)))


## Covers a strip of road, from so many metres before its end, on each side of the strip, to the end.
func _cover(edge: int, out: float, sides: Vector2, before: Vector2, color: Color) -> void:
	var pieces := ceili(maxf(before.x, before.y) / 1.5)
	flat.set_color(color)
	for n in pieces:
		var corners: Array[Vector3] = []
		for c: Vector2i in [Vector2i(0, n), Vector2i(1, n), Vector2i(1, n + 1), Vector2i(0, n + 1)]:
			corners.append(_at(edge + out * lerpf(-before[c.x], 0.15, float(c.y) / pieces), sides[c.x], 0.2))
		for k: int in [0, 1, 2, 0, 2, 3]:
			flat.add_vertex(corners[k])


## The dirt road: loose stones, treads of heavy tyres, earth pushed aside, and what wheels carry onto the asphalt.
func _draw_dirt() -> void:
	var stones: Array = []
	for i in range(304, 392, 4):
		var side := rng.randf_range(-7.0, 7.0)
		_blob(i, side, rng.randf_range(3, 7), rng.randf_range(1.5, 3), Color("7d6a55", 0.8) if i % 8 else Color("54463a", 0.7))
		for n in 3:
			stones.append(Vector3(i + rng.randfn(0.0, 0.7), side + rng.randfn(0.0, 1.5), rng.randf_range(0.2, 0.4)))
	_berms(304, 392, Color("75624e"), stones)
	_pebbles(stones, Color("75634f"))
	for s: float in [-2.7, 2.7]:
		_tyres(303, 289, s, s * 0.8, 0.8, 0.9, Color("6b5948", 0.6))
		_tyres(394, 411, s, s * 1.3, 0.8, 0.9, Color("6b5948", 0.6))


## The dried floor breaks into plates. Cars that take the straight way have left their tracks, between stakes.
func _draw_lake() -> void:
	const PLATE := Vector2(2.9, 4.2)
	var nodes := {}
	for x in range(5, 42):
		for z in range(44, 94):
			nodes[Vector2i(x, z)] = (Vector2(x, z) + Vector2(rng.randf_range(-0.38, 0.38), rng.randf_range(-0.4, 0.4))) * PLATE
	for node: Vector2i in nodes:
		for other: Vector2i in [node + Vector2i.RIGHT] + ([node + Vector2i.DOWN] if (node.x + node.y) % 2 else []):
			var middle: Vector2 = nodes[node]
			if other in nodes and track.from_lake(middle.x, middle.y) < -2.0 and world._road_gap(middle.x, middle.y) > 3.0 and track.terrain(middle.x, middle.y) < 4.6 and rng.randf() < 0.88:
				var along: Vector2 = nodes[other] - middle
				var side := along.orthogonal().normalized() * rng.randf_range(0.05, 0.13)
				_sign(Vector3(middle.x, 0, middle.y), [side, along + side * 0.5, along - side * 0.5, -side], SALT_LINE)
	for p in track.path:
		path.append(Vector2(p.x, p.y))
	var last := path.size() - 2.0
	for lane: Vector4 in [Vector4(0, last, -1, 2), Vector4(0, last, 3, -3), Vector4(0, last, 0, 0.5), Vector4(4, 40, -5, -2), Vector4(20, last, 4.5, 4), Vector4(0, 34, 2, 5)]:
		_tyres(lane.x, lane.y, lane.z, lane.w, 0.4, 1.7, Color(0.3, 0.27, 0.22, 0.4))
	var stakes: Array = []
	var rags: Array = []
	for i in range(8, int(last) - 6, 5):
		for s: float in [-9.8, 9.8]:
			var at := _at(i + rng.randf_range(-0.4, 0.4), s + rng.randf_range(-0.5, 0.5), 0.6)
			if world._road_gap(at.x, at.z) < 2.0:
				continue
			stakes.append(Transform3D(Basis(Vector3.BACK, rng.randf_range(-0.12, 0.12)).scaled(Vector3(0.14, 1.6, 0.14)), at))
			rags.append(Transform3D(Basis(Vector3.UP, rng.randf_range(-0.4, 0.4)).scaled(Vector3(0.9, 0.5, 0.06)), at + Vector3(0.45, 0.5, 0)))
	world._boxes(stakes, Color("6b5745"))
	world._boxes(rags, Color("8f4a36"))
	path.clear()
