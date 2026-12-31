extends RefCounted
## Drawings and dirt on the road, the gravel along the quarry road, and the footpath in the wood.
## A place is (segment, metres to the right of the middle); a shape around it is (metres along, metres across).

const PAINT := Color(0.78, 0.76, 0.71)
const RUBBER := Color(0.05, 0.05, 0.06, 0.3)
const REPAIR := Color(0.05, 0.05, 0.06, 0.2)
const CRACK := Color(0.08, 0.08, 0.08, 0.6)
const WATER := Color("4a565c")
const MUD := Color("4c4031")
const EARTH := Color("62523e")
const SAWDUST := Color("b39363")
const STRAW := Color("b99b4e")
const NEEDLES := Color("5f4a34")

## Segment and side (1 = right) of the bends that a driver should know about.
const ARROWS: Array[Vector2i] = [
	Vector2i(9, -1), Vector2i(351, -1), Vector2i(372, 1), Vector2i(419, 1), Vector2i(438, -1),
	Vector2i(513, -1), Vector2i(534, -1), Vector2i(559, 1), Vector2i(599, -1), Vector2i(630, -1),
]
## Where cars slide: first segment, last segment, metres across there.
const SLIDES: Array[Vector4] = [
	Vector4(16, 27, -3, 5), Vector4(46, 56, 3, -4), Vector4(95, 104, -2, 4.5), Vector4(334, 347, -3, 4),
	Vector4(357, 367, -4, 3), Vector4(376, 385, 4, -3), Vector4(426, 434, 2, -4), Vector4(442, 447, -3, 3),
	Vector4(519, 529, -4, 4), Vector4(537, 545, -4, 5), Vector4(566, 577, 4, -4), Vector4(603, 612, -4, 5),
]

var world: Node3D
var track: Track
var path := PackedVector2Array() # Set while the footpath is drawn, empty for the road.
var flat := SurfaceTool.new()
var solid := SurfaceTool.new()
var rng := RandomNumberGenerator.new()


static func build(sandbox: Node3D) -> void:
	var details := new()
	details.world = sandbox
	details.track = sandbox.track
	details._draw()


func _draw() -> void:
	rng.seed = 5
	flat.begin(Mesh.PRIMITIVE_TRIANGLES)
	flat.set_normal(Vector3.UP)
	solid.begin(Mesh.PRIMITIVE_TRIANGLES)
	solid.set_smooth_group(-1)
	_draw_start()
	_draw_wear()
	_draw_village()
	_draw_quarry()
	_draw_field_gate()
	_draw_mouth(578.6, -7.8)
	_draw_mouth(641.5, -9.6)
	_draw_footpath()
	var paint := ShaderMaterial.new()
	paint.shader = preload("res://sandbox/decal.gdshader")
	paint.render_priority = -1 # Under tyre marks and smoke.
	world._add_mesh(flat.commit(), paint)
	solid.generate_normals()
	world._add_mesh(solid.commit(), world._matte(Color.WHITE))


# ---------- Tools ----------

func _at(i: float, across: float, lift := 0.12) -> Vector3:
	var a := floori(i)
	var p: Vector3
	if path.is_empty():
		var n := track.count
		p = world._side(posmod(a, n), across, 0.0).lerp(world._side(posmod(a + 1, n), across, 0.0), i - a)
	else:
		a = clampi(a, 0, path.size() - 2)
		var along := (path[mini(a + 2, path.size() - 1)] - path[maxi(a - 1, 0)]).normalized()
		var on := path[a].lerp(path[a + 1], i - a)
		p = Vector3(on.x - along.y * across, 0.0, on.y + along.x * across)
	p.y = track.terrain(p.x, p.z)
	if path.is_empty() and track.is_viaduct(posmod(a, track.count), 46.0):
		p.y = maxf(p.y, lerpf(track.heights[a], track.heights[a + 1], i - a))
	return p + Vector3.UP * lift


func _shape(i: float, across: float, corners: Array, color: Color) -> void:
	var points := corners.map(func(c: Vector2) -> Vector3: return _at(i + c.x / Track.STEP, across + c.y))
	flat.set_color(color)
	for n in points.size():
		for p: Vector3 in [_at(i, across), points[n], points[(n + 1) % points.size()]]:
			flat.add_vertex(p)


## An uneven spot with straight sides.
func _blob(i: float, across: float, length: float, width: float, color: Color) -> void:
	var corners: Array = []
	for n in 9:
		corners.append(Vector2.from_angle((n + rng.randf_range(-0.25, 0.25)) * TAU / 9.0) * Vector2(length, width) / 2.0 * rng.randf_range(0.72, 1.1))
	_shape(i, across, corners, color)


func _box(i: float, across: float, length: float, width: float, color: Color, turn := 0.0) -> void:
	_shape(i, across, [Vector2(-length, -width), Vector2(length, -width), Vector2(length, width), Vector2(-length, width)].map(
		func(c: Vector2) -> Vector2: return (c / 2.0).rotated(turn)), color)


## A stripe through places on the road, thin at both ends.
func _stripe(places: Array, width: float, color: Color) -> void:
	flat.set_color(color)
	var left: Array[Vector3] = []
	var right: Array[Vector3] = []
	for n in places.size():
		var along: Vector2 = (places[mini(n + 1, places.size() - 1)] - places[maxi(n - 1, 0)]) * Vector2(Track.STEP, 1.0)
		var side := along.normalized().orthogonal() * width / 2.0
		if n == 0 or n == places.size() - 1:
			side *= 0.15
		left.append(_at(places[n].x + side.x / Track.STEP, places[n].y + side.y))
		right.append(_at(places[n].x - side.x / Track.STEP, places[n].y - side.y))
	for n in places.size() - 1:
		for p: Vector3 in [left[n], right[n], right[n + 1], left[n], right[n + 1], left[n + 1]]:
			flat.add_vertex(p)


## Two tyre tracks that drift from one side to the other.
func _tyres(from: float, to: float, across_from: float, across_to: float, width: float, gauge: float, color: Color) -> void:
	for s: float in [-0.5, 0.5]:
		var places: Array = []
		var pieces := ceili(absf(to - from))
		for n in pieces + 1:
			var t := float(n) / pieces
			places.append(Vector2(lerpf(from, to, t) + s * 0.6, lerpf(across_from, across_to, smoothstep(0.0, 1.0, t)) + s * gauge))
		_stripe(places, width, color)


func _crack(i: float, across: float, length: float) -> void:
	var places: Array = [Vector2(i, across)]
	while places.size() < 7:
		places.append(places[-1] + Vector2(rng.randf_range(0.1, 0.5), rng.randf_range(0.3, 1.0) * signf(length)) * absf(length) / 6.0)
	_stripe(places, 0.16, CRACK)
	_stripe([places[3], places[3] + Vector2(0.3, 0.1), places[3] + Vector2(0.75, -0.3 * signf(length))], 0.12, CRACK)


func _puddle(i: float, across: float, size: float) -> void:
	_blob(i, across, size * 1.35, size * 0.85, Color(0.05, 0.05, 0.06, 0.25))
	_blob(i, across, size, size * 0.55, WATER)
	_shape(i + 0.06 * size / 3.0, across - size * 0.06, [Vector2(-0.3, 0), Vector2(0, -0.09), Vector2(0.25, 0), Vector2(0, 0.05)].map(
		func(c: Vector2) -> Vector2: return c * size), WATER.lightened(0.12))


## Many small pieces, thick in the middle of their area: straw, bark, needles, clods.
func _litter(i: float, across: float, reach: Vector2, amount: int, size: Vector2, color: Color) -> void:
	for n in amount:
		var spot := Vector2(rng.randfn(0.0, 0.45), rng.randfn(0.0, 0.45)) * reach
		_box(i + spot.x / Track.STEP, across + spot.y, size.x * rng.randf_range(0.6, 1.3), size.y, color.darkened(rng.randf_range(0.0, 0.25)), rng.randf() * PI)


## A low ridge with three edges, standing on the ground: x segment, y metres across, z height.
## Its foot is wider where it is higher.
func _ridge(places: Array, width: float, color: Color) -> void:
	for n in places.size() - 1:
		var rows: Array = []
		for k: int in [n, n + 1]:
			var along: Vector2 = Vector2(places[mini(k + 1, places.size() - 1)].x - places[maxi(k - 1, 0)].x, places[mini(k + 1, places.size() - 1)].y - places[maxi(k - 1, 0)].y) * Vector2(Track.STEP, 1.0)
			var side: Vector2 = along.normalized().orthogonal() * width * (0.35 + places[k].z)
			var p: Vector3 = places[k]
			rows.append([_at(p.x - side.x / Track.STEP, p.y - side.y, -0.1), _at(p.x, p.y, p.z), _at(p.x + side.x / Track.STEP, p.y + side.y, -0.1)])
		for k in 2:
			solid.set_color(color.darkened(rng.randf_range(0.0, 0.14)))
			for p: Vector3 in [rows[0][k], rows[1][k], rows[1][k + 1], rows[0][k], rows[1][k + 1], rows[0][k + 1]]:
				solid.add_vertex(p)


func _pebbles(spots: Array, color: Color) -> void:
	world._place("pebble", spots.map(func(s: Vector3) -> Transform3D:
		return Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * s.z), _at(s.x, s.y, 0.02))), { "stone": color })


# ---------- Asphalt ----------

## A box for each car, and what falls off the timber lorries.
func _draw_start() -> void:
	for row in range(1, 6):
		for side: float in [-3.0, 3.0]:
			var i := -row * 7.0 / Track.STEP
			_box(i + 0.8, side, 0.22, 2.9, PAINT)
			for s: float in [-1.34, 1.34]:
				_box(i + 0.5, side + s, 1.8, 0.22, PAINT)
	for spot: Vector4 in [Vector4(7, -7, 9, 4), Vector4(13.5, -6.5, 7, 5), Vector4(24, -5.5, 10, 4), Vector4(31, -6.5, 8, 4)]: # At the hall and at the log stacks.
		_blob(spot.x, spot.y, spot.z, spot.w, Color(SAWDUST, 0.55))
		_blob(spot.x + 0.3, spot.y - 0.6, spot.z * 0.55, spot.w * 0.55, SAWDUST)
		_litter(spot.x, spot.y, Vector2(spot.z, spot.w * 0.9), 16, Vector2(0.65, 0.2), Color("5c412b"))
	_tyres(24, 36, -5.5, -3.5, 0.45, 2.0, Color(SAWDUST, 0.4))


func _draw_wear() -> void:
	for a in ARROWS:
		for s: float in [-0.5, 0.5]:
			var t := a.y
			var i := float(a.x)
			var across := s * track.halves[a.x]
			for part: Array in [
					[Vector2(-3.0, -0.24), Vector2(0.4, -0.24), Vector2(0.4, 0.24), Vector2(-3.0, 0.24)],
					[Vector2(0.4, -0.24 * t), Vector2(1.9, 0.85 * t), Vector2(1.5, 1.2 * t), Vector2(0.4, 0.24 * t)],
					[Vector2(2.35, 0.25 * t), Vector2(2.6, 2.2 * t), Vector2(0.75, 1.65 * t)]]:
				var middle: Vector2 = part.reduce(func(sum: Vector2, c: Vector2) -> Vector2: return sum + c) / part.size()
				_shape(i + middle.x / Track.STEP, across + middle.y, part.map(func(c: Vector2) -> Vector2: return c - middle), PAINT)
	for slide in SLIDES:
		_tyres(slide.x, slide.y, slide.z, slide.w, 0.34, 1.6, RUBBER)
		_tyres(slide.x + 2.5, slide.y + 1.5, slide.z * 0.4, slide.w * 0.75, 0.3, 1.6, Color(RUBBER, 0.18))
	for patch: Vector4 in [Vector4(41, 4, 7, 3.4), Vector4(61, -4, 5, 4), Vector4(327, 3.8, 6, 3.5), Vector4(390, -3.5, 9, 3),
			Vector4(456, 3.6, 6, 3), Vector4(497, -3.6, 8, 3.2), Vector4(549, 4, 6, 4), Vector4(588, 4, 9, 3.4), Vector4(620, -4, 6, 4)]: # Repairs.
		_box(patch.x, patch.y, patch.z, patch.w, REPAIR, 0.05)
		_box(patch.x + patch.z / 6.0 + 0.4, patch.y + 0.6, 2.6, patch.w * 0.6, REPAIR, 0.05)
	for crack: Vector3 in [Vector3(43.5, 2, 5), Vector3(64, -2, -5), Vector3(330, -2, -6), Vector3(393, -2, 5), Vector3(499.5, -2, 5), Vector3(551.5, 2, 6), Vector3(591, 5, -5), Vector3(622, -6, 5)]:
		_crack(crack.x, crack.y, crack.z)
	for puddle: Vector3 in [Vector3(58, 5.5, 3), Vector3(354.5, -6, 3.4), Vector3(405, 4.2, 3), Vector3(415, -4.6, 2.4), Vector3(480.5, 5.2, 2.6), Vector3(555, 6, 3), Vector3(616, 7, 3.6)]:
		_puddle(puddle.x, puddle.y, puddle.z)
	for i in range(397, 433, 5): # Joints between the blocks of the dam.
		_box(i, 0.0, 0.2, 2.0 * track.halves[i] - 1.8, REPAIR.darkened(0.2))


## Paving at both ends and before the church, a zebra crossing and manholes.
func _draw_village() -> void:
	for band: Vector2i in [Vector2i(449, 3), Vector2i(486, 9), Vector2i(511, 3)]: # Segment and rows of stones.
		var half := track.halves[band.x] - 1.0
		_paving(band.x, band.y, half)
	for n in range(-6, 7):
		if absf(n * 1.15) < track.halves[464] - 1.2:
			_box(464.1, n * 1.15, 4.2, 0.6, PAINT)
	for hole: Vector2 in [Vector2(454, -3), Vector2(470, 2.8), Vector2(478, -3), Vector2(493.5, 3), Vector2(505, -2.6)]:
		for ring: Array in [[0.85, Color("4a4946")], [0.62, Color("6a6863")]]:
			_shape(hole.x, hole.y, range(10).map(func(n: int) -> Vector2: return Vector2.from_angle(n * TAU / 10.0) * ring[0]), ring[1])
		for s: float in [-0.25, 0.0, 0.25]:
			_box(hole.x + s / Track.STEP, hole.y, 0.09, 0.7, Color("4a4946"))


func _paving(i: float, rows: int, half: float) -> void:
	const DEEP := 1.15
	for n in rows: # The joints show between the stones.
		var at := i + (n - (rows - 1) / 2.0) * DEEP / Track.STEP
		_box(at, 0.0, DEEP + 0.02, half * 2.0, Color("5d574e"))
		var across := -half + 0.08
		while across < half - 0.4:
			var width := minf(rng.randf_range(1.0, 1.9), half - 0.08 - across)
			_box(at, across + width / 2.0, DEEP - 0.14, width - 0.12, Color("827b6e").darkened(rng.randf_range(0.0, 0.16)))
			across += width


## Mud and straw that a tractor carries onto the road.
func _draw_field_gate() -> void:
	for spot: Vector4 in [Vector4(105.6, -14.5, 5, 6), Vector4(107, -11.5, 6, 5), Vector4(105.4, -9.6, 7, 4.5)]:
		_blob(spot.x, spot.y, spot.z, spot.w, Color("5f5138", 0.7))
	_tyres(105.8, 106.4, -17, -9, 0.6, 2.0, Color(MUD, 0.8))
	_blob(106.5, -6.5, 6, 3.5, Color(MUD, 0.7))
	_tyres(105.5, 117, -10, -3.8, 0.55, 2.0, Color(MUD, 0.6))
	_blob(108.5, -6, 3, 1.8, STRAW.darkened(0.12))
	_litter(108.5, -5.5, Vector2(9, 4), 45, Vector2(0.9, 0.12), STRAW)


# ---------- Quarry ----------

func _draw_quarry() -> void:
	# Lorries carry the dirt out onto the asphalt, more of it near the quarry.
	for way: Vector3 in [Vector3(123, 108, 0.6), Vector3(121, 113, 1.0), Vector3(316, 332, 0.6), Vector3(317, 326, 1.0)]:
		for s: float in [-2.7, 2.7]:
			_tyres(way.x, way.y, s, s * 0.9, way.z * 0.8, 0.9, Color("5c4d3b", 0.65))
	for end: Vector2 in [Vector2(119.5, -1), Vector2(319, 1)]:
		for n in 4:
			_blob(end.x + end.y * rng.randf_range(0.0, 5.0), rng.randf_range(-7.0, 7.0), rng.randf_range(2.0, 4.0), rng.randf_range(1.0, 2.0), Color("7f7462"))
		_crack(end.x + end.y * 3.0, -1.0, -6.0)
		_crack(end.x + end.y * 4.5, 1.5, 6.0)
		_litter(end.x, 0.0, Vector2(14, 8), 24, Vector2(0.45, 0.35), Color("70634f"))
	var stones: Array = []
	for i in range(130, 308, 5):
		if world._surface(i) != 1.0:
			continue
		var side := rng.randf_range(-6.0, 6.0)
		match i / 5 % 4:
			0: # Wet hollow in a rut.
				side = 2.7 * signf(side)
				_blob(i, side, rng.randf_range(6, 9), rng.randf_range(2.6, 3.6), MUD)
				_blob(i + 0.2, side, 3.4, 1.3, WATER.darkened(0.25))
			1, 3: # Fresh gravel.
				_blob(i, side, rng.randf_range(4, 7), rng.randf_range(2, 3.4), Color("8e8370"))
				for n in 5:
					stones.append(Vector3(i + rng.randfn(0.0, 0.7), side + rng.randfn(0.0, 1.2), rng.randf_range(0.25, 0.45)))
			2: # Tread of a big tyre.
				for n in 22:
					for s: float in [-0.36, 0.36]:
						_box(i + n * 0.24, 2.7 * signf(side) + s, 0.26, 0.62, Color(MUD, 0.75), signf(s) * 0.5)
	for side: float in [-1.0, 1.0]:
		var places: Array = []
		for i in range(122, 318):
			var across := side * (track.halves[i] + 0.3 + rng.randf_range(-0.4, 0.4))
			var at := _at(i, across)
			var free: bool = world._surface(i) <= 1.0 and not track.decks.any(func(d: Dictionary) -> bool: return track._deck_height(d, at.x, at.z) > at.y - 1.5 and track._deck_height(d, at.x, at.z) < at.y + 1.5)
			if free:
				places.append(Vector3(i, across, maxf(0.02, 0.28 + 0.22 * sin(i * 0.7 + side) + rng.randf_range(-0.12, 0.12)) * world._surface(i)))
				if rng.randf() < 0.5:
					stones.append(Vector3(i + rng.randf(), across + side * rng.randf_range(-1.0, 1.4), rng.randf_range(0.4, 1.0)))
			if places.size() > 1 and (not free or i == 317):
				places[0].z = 0.0
				places[-1].z = 0.0
				_ridge(places, 3.0, Color("7d715d"))
			if not free:
				places = []
	_pebbles(stones, Color("858071"))


# ---------- Footpath ----------

## Where the footpath meets the road: earth over the painted line, and prints of tyres.
func _draw_mouth(i: float, edge: float) -> void:
	_blob(i, edge, 9.5, 5.0, EARTH)
	_blob(i + 0.5, edge + 2.4, 6.5, 3.2, Color(EARTH, 0.65))
	_tyres(i - 5.5, i + 0.3, edge + 6.0, edge, 0.45, 1.5, Color(EARTH, 0.6))
	_tyres(i + 6.0, i - 0.3, edge + 6.0, edge, 0.45, 1.5, Color(EARTH, 0.6))
	_litter(i, edge + 1.5, Vector2(9, 4), 26, Vector2(0.5, 0.12), NEEDLES)


func _draw_footpath() -> void:
	for p in track.path:
		path.append(Vector2(p.x, p.y))
	var stones: Array = []
	var stumps: Array = []
	for i in range(18, 70):
		# Trodden edges and fallen needles break the outline.
		for s: float in [-1.0, 1.0]:
			_blob(i + rng.randf(), s * rng.randf_range(1.3, 1.9), rng.randf_range(1.6, 3.2), rng.randf_range(0.7, 1.4), [EARTH, EARTH.darkened(0.12), NEEDLES][rng.randi() % 3])
			if rng.randf() < 0.7:
				stones.append(Vector3(i + rng.randf(), s * rng.randf_range(2.1, 3.1), rng.randf_range(0.35, 0.95)))
		_litter(i, 0.0, Vector2(2.5, 2.8), 5, Vector2(0.45, 0.09), NEEDLES)
	for s: float in [-0.65, 0.65]:
		for from in range(17, 65, 6): # Worn away here and there.
			_stripe(range(from, from + 7 - rng.randi() % 3).map(func(i: int) -> Vector2: return Vector2(i, s + 0.18 * sin(i * 1.3 + s))), 0.6, Color("8a7860", 0.55))
	for i: float in [24.0, 27.5, 41.0, 44.5, 57.0, 62.5]: # Roots across the way.
		var s := -1.0 if rng.randf() < 0.5 else 1.0
		var bend := rng.randf_range(-0.5, 0.5)
		_ridge([Vector3(i, -2.9 * s, 0.32), Vector3(i + 0.25, -1.4 * s, 0.2), Vector3(i + bend * 0.4, 0.0, 0.17), Vector3(i + 0.3, 1.3 * s, 0.12), Vector3(i + bend, 2.4 * s, -0.08)], 0.7, Color("4d3828"))
		_ridge([Vector3(i + 0.25, -1.4 * s, 0.16), Vector3(i + 0.7, -0.3 * s, 0.12), Vector3(i + 0.8, 0.8 * s, -0.08)], 0.55, Color("4d3828"))
	for i: float in [21.5, 25.6, 32.0, 39.0, 46.5, 53.0, 60.0, 66.0]: # Flat stones to step on.
		for n in 3:
			_blob(i + n * 0.4, rng.randf_range(-0.9, 0.9), rng.randf_range(0.7, 1.1), rng.randf_range(0.6, 0.9), Color("8a8578").darkened(rng.randf_range(0.0, 0.15)))
	var boards: Array = []
	for walk: Vector2 in [Vector2(34, 9), Vector2(49.5, 7)]: # Boards over the wet places.
		_blob(walk.x + walk.y * 0.12, 0.0, walk.y * 0.75 + 3.0, 5.0, MUD)
		for n in int(walk.y):
			boards.append(_block(walk.x + n * 0.26, rng.randf_range(-0.15, 0.15), 0.24, Vector3(rng.randf_range(2.7, 3.2), 0.14, 0.52), rng.randf_range(-0.06, 0.06)))
	world._boxes(boards, Color("7d6447"))
	var posts: Array = []
	var bands: Array = []
	for post: Vector2 in [Vector2(20.5, -3.4), Vector2(20.5, 3.4), Vector2(67, -3.4), Vector2(67, 3.4)]: # Seen from the road.
		posts.append(_block(post.x, post.y, 0.6, Vector3(0.36, 1.5, 0.36)))
		bands.append(_block(post.x, post.y, 1.42, Vector3(0.42, 0.3, 0.42)))
	world._boxes(posts, Color("5a4431"))
	world._boxes(bands, Color("c9b98f"))
	for spot: Vector2 in [Vector2(22.5, 4.4), Vector2(30, -4.2), Vector2(37, 4.2), Vector2(47, -4.3), Vector2(55, 4.2), Vector2(64.5, -4.4)]:
		var at := _at(spot.x, spot.y, -0.05)
		stumps.append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(0.8, 1.15)), at))
		track.add_obstacle(at.x, at.z, 0.6)
		world.taken.append(Vector2(at.x, at.z))
	world._place("stump", stumps)
	_pebbles(stones, Color("7f7b70"))
	world._place("tuft", range(23, 66).map(func(i: int) -> Transform3D:
		return Transform3D(Basis(Vector3.UP, rng.randf() * TAU), _at(i, (2.9 if i % 2 else -2.9) + rng.randf_range(-0.5, 0.9), 0.0))), { "leaf": Color("55602f") })


## A box across the footpath: size is across, up, along.
func _block(i: float, across: float, lift: float, size: Vector3, turn := 0.0) -> Transform3D:
	var side := (_at(i, across + 0.5) - _at(i, across - 0.5)).normalized().rotated(Vector3.UP, turn)
	var along := side.cross(Vector3.UP).normalized()
	return Transform3D(Basis(side, along.cross(side), along) * Basis.from_scale(size), _at(i, across, lift))
