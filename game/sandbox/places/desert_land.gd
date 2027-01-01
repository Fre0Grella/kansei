extends "res://sandbox/places/road_details.gd"
## Nature and wear: plants, stones, the salt lake, and what years of sun and races left on the road.

const Village := preload("res://sandbox/places/village.gd")
const KEEP := Color.TRANSPARENT # The colours of the model.
const SALT_LINE := Color(0.33, 0.3, 0.25, 0.5)
const WORN := Color("a39a86") # Old paint.

## Bends to warn of: segment, 1 for right.
const TURNS: Array[Vector2i] = [Vector2i(267, 1), Vector2i(312, -1), Vector2i(511, 1), Vector2i(622, -1), Vector2i(678, 1)]
const RUBBER_MARKS: Array[Vector4] = [
	Vector4(8, 22, -4, 3), Vector4(51, 62, 3, -4), Vector4(247, 261, 4, -4), Vector4(277, 290, -5, 2), Vector4(291, 306, -4, 5),
	Vector4(317, 329, 5, -2), Vector4(331, 345, 3, -6), Vector4(349, 362, 2, -5), Vector4(486, 496, 3, -3), Vector4(516, 532, -5, 3), Vector4(534, 549, -3, 5),
	Vector4(561, 577, -5, 3), Vector4(582, 597, -4, 4), Vector4(628, 640, 5, -3), Vector4(642, 654, 4, -5), Vector4(657, 667, 3, -4),
	Vector4(682, 693, -5, 3), Vector4(695, 707, -4, 5),
]
const PATCHES: Array[Vector4] = [
	Vector4(32, 4, 8, 3.4), Vector4(69, -4, 6, 4), Vector4(83, 3.5, 7, 3), Vector4(273, 5, 8, 4), Vector4(345, -5, 9, 3.5), Vector4(383, 4, 7, 3.4),
	Vector4(404, -4, 10, 3), Vector4(464, 3.5, 7, 3.5), Vector4(502, -4, 8, 4), Vector4(557, 5, 9, 4), Vector4(604, -5, 7, 3.4), Vector4(671, 4, 9, 4), Vector4(710, -5, 6, 4),
]
const SPLITS: Array[Vector3] = [
	Vector3(27, -6, 5), Vector3(40, 2, 6), Vector3(75, 6, -6), Vector3(91, -6, 5), Vector3(256, 2, 7), Vector3(284, 8, -7), Vector3(313, -8, 6), Vector3(327, 2, 6),
	Vector3(354, 7, -6), Vector3(376, -7, 6), Vector3(392, 6, -7), Vector3(415, -6, 6), Vector3(422, 6, -6), Vector3(467, -6, 5), Vector3(494, 7, -6), Vector3(523, -8, 7),
	Vector3(543, 3, 7), Vector3(572, -8, 6), Vector3(599, 8, -7), Vector3(615, -3, 6), Vector3(636, 8, -6), Vector3(661, -8, 7), Vector3(689, 2, 6), Vector3(703, 8, -7),
]
## Along the road: segment, metres from its edge (negative on the left of the driving direction), turn in degrees.
const BESIDE := {
	"hoodoo": [Vector3(70, 11, 0), Vector3(131, -15, 70), Vector3(261, -13, 0), Vector3(305, -16, 120), Vector3(411, 9, 40), Vector3(466, -10, 200), Vector3(606, 17, 60), Vector3(646, -15, 0), Vector3(649, -21, 90), Vector3(660, -15, 0)],
	"ledge": [
		Vector3(80, 7, 0), Vector3(126, 9, 0), Vector3(272, -12, 0), Vector3(351, 7, 0), Vector3(414, -9, 0), Vector3(462, 9, 0), Vector3(516, -10, 0),
		Vector3(572, -14, 0), Vector3(630, -6, 8), Vector3(662, 9, 0), Vector3(667, -14, 0), Vector3(703, -12, 0),
	],
	"rubble": [
		Vector3(28, -9, 0), Vector3(396, 9, 0), Vector3(590, -13, 70), Vector3(635, -5.5, 200), Vector3(682, 11, 0),
		Vector3(73, 6, 20), Vector3(83.5, -6, 200), Vector3(122, -9, 0), Vector3(258, -8, 40), Vector3(275, -9, 90), Vector3(349, 11, 0), Vector3(417, 7, 0), Vector3(432, -6, 120), Vector3(457, 9, 60),
		Vector3(470, 8, 0), Vector3(520, -7, 0), Vector3(604, 8, 150), Vector3(626, -5, 30), Vector3(641, -9, 0), Vector3(659, 8, 200), Vector3(691, -10, 0), Vector3(706, -9, 70),
	],
	"boulder": [
		Vector3(26, -12, 0), Vector3(36, 9, 80), Vector3(401, 12, 0), Vector3(404, -8, 200), Vector3(583, -9, 0), Vector3(593, -16, 90), Vector3(684, 8, 40), Vector3(714, 11, 0),
		Vector3(66, -9, 0), Vector3(68, 7, 60), Vector3(119, 8, 0), Vector3(254, -14, 30), Vector3(264, -9, 200), Vector3(288, -8, 0), Vector3(308, -10, 90), Vector3(325, 12, 0), Vector3(346, -12, 40), Vector3(366, -10, 0),
		Vector3(409, 6, 0), Vector3(435, 6.5, 30), Vector3(438, -5, 100), Vector3(440.4, 4.4, 200), Vector3(454, -5, 0), Vector3(459, -7, 50), Vector3(472, -8, 0), Vector3(489, -9, 0), Vector3(514, 9, 30), Vector3(566, -11, 0),
		Vector3(602, 11, 0), Vector3(616, 12, 0), Vector3(638, 9, 40), Vector3(652, -12, 0), Vector3(666, 7, 0), Vector3(663, -9, 120), Vector3(700, -8, 0),
	],
	"bones": [Vector3(284, 22, 200), Vector3(360, -9, 0), Vector3(424, 8, 60), Vector3(613, -13, 20)],
	"vulture": [Vector3(284.9, 20, 20), Vector3(283.4, 24.6, 190), Vector3(360.9, -7, 30), Vector3(359.3, -11, 200), Vector3(613.8, -11, 0)],
	"snag": [Vector3(44, 8, 0), Vector3(587, -10, 0), Vector3(271, 16, 0), Vector3(302, -8, 90), Vector3(357, -7, 40), Vector3(398, -12, 0), Vector3(428, 10, 200), Vector3(497, -9, 0), Vector3(611, -10, 120), Vector3(655, 10, 0)],
}
## Plants: how many, smallest and largest, metres off the road, metres apart.
const PLANTS := {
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
	_draw_shield(61)
	_draw_shield(608)
	_draw_take_off()
	_draw_dirt()
	for prop: String in BESIDE:
		world._put(prop, BESIDE[prop].map(func(p: Vector3) -> Transform3D: return Village._beside(world, p)))
	var arch: Transform3D = Village._beside(world, Vector3(477, 0.01, 90)) # Across the road.
	arch.origin = world._side(477, 0.0, track.heights[477] - 0.3)
	world._put("stonearch", [arch])
	# Boards on the outside of the two sharp bends to the left. They face the viewer.
	world._put("chevron", [330, 334, 338, 641, 645, 649].map(func(i: int) -> Transform3D:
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
	for spot: Vector3 in [Vector3(284, 22, 15), Vector3(424, 14, 15), Vector3(613, -14, 14), Vector3(530, 30, 15)]: # Segment, metres from the edge, height.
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
	for i: int in [40, 78, 262, 318, 362, 398, 426, 468, 508, 560, 618, 664]:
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


## Somebody has painted where to fly off.
func _draw_take_off() -> void:
	const RED := Color("75402f")
	var edge := 436
	while not track.is_over_river(edge + 1):
		edge += 1
	for n in range(-8, 8):
		if absf(n + 0.5) * 1.1 < track.halves[edge] - 0.8:
			_box(edge - 0.3, (n + 0.5) * 1.1, 1.8, 1.1, RED if n % 2 else WORN)
	for n in 4:
		for s: float in [-1.0, 1.0]:
			_shape(edge - 4.0 - n * 4.0, s * 1.9, [Vector2(1.9, -1.9 * s), Vector2(0.4, -1.9 * s), Vector2(-1.9, 1.9 * s), Vector2(-0.4, 1.9 * s)], Color(WORN, 0.9 - n * 0.15))


## The dirt road: loose stones, treads of heavy tyres, earth pushed aside, and what wheels carry onto the asphalt.
func _draw_dirt() -> void:
	var stones: Array = []
	for i in range(112, 242, 4):
		var side := rng.randf_range(-7.0, 7.0)
		_blob(i, side, rng.randf_range(3, 7), rng.randf_range(1.5, 3), Color("7d6a55", 0.8) if i % 8 else Color("54463a", 0.7))
		for n in 3:
			stones.append(Vector3(i + rng.randfn(0.0, 0.7), side + rng.randfn(0.0, 1.5), rng.randf_range(0.2, 0.4)))
	_berms(112, 241, Color("75624e"), stones)
	_pebbles(stones, Color("75634f"))
	for s: float in [-2.7, 2.7]:
		_tyres(111, 97, s, s * 0.8, 0.8, 0.9, Color("6b5948", 0.6))
		_tyres(243, 260, s, s * 1.3, 0.8, 0.9, Color("6b5948", 0.6))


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
