extends "res://sandbox/world.gd"
## The training ground as it looks: concrete with painted exercises, hangars, tower, ramps, the clay
## loop around its hill, and a bank with trees. Places are metres from its middle.

const PAINT := Color(0.78, 0.76, 0.71)
const FAINT := Color(0.78, 0.76, 0.71, 0.45)
const YELLOW := Color("b98f35")
const JOINT := Color(0.05, 0.05, 0.06, 0.22)
const RUBBER := Color(0.05, 0.05, 0.06, 0.3)
const SKID_PAD := Vector2(-92, -8)
const EIGHT: Array[Vector2] = [Vector2(-26, -8), Vector2(6, -8)]
const CHUNK := 16 # Cells of the ground in one mesh, each way.
const STRIP := 72.0 # Of the sprint, across the whole ground.
const SEGMENTS: Array[String] = ["abcdef", "bc", "abged", "abgcd", "fgbc", "afgcd", "afgedc", "abc", "abcdefg", "abcdfg"] # Of the painted digits.

## Buildings: metres east and south of the middle, degrees, paint. At 0 the front looks south.
const HOUSES := {
	"cottage": [Vector4(40, -89, 4, 0), Vector4(113, -89, -4, 1), Vector4(408, -76, -10, 0)],
	"house": [Vector4(53, -89, 0, 0), Vector4(98, -89, 3, 1)],
	"shop": [Vector4(67, -89, 0, 0), Vector4(-122, -87, 0, 1)],
	"farmhouse": [Vector4(82.5, -89, 0, 1), Vector4(330, -80, 6, 0)],
	"barn": [Vector4(128, -89, 0, 1), Vector4(350, -78, -8, 0)],
}
## The same for what stands around them.
const LIFE := {
	"villagers": [
		Vector3(-101, -46, 0), Vector3(-83, -46, 0), Vector3(-77.5, -45.5, 8), Vector3(-116, -75, 30), Vector3(-127, -73, -20), Vector3(-45, -71.5, 8), Vector3(-31, -72.5, -10), # Skid pad and club.
		Vector3(-26, -30.5, 0), Vector3(-19, -30.8, 5), Vector3(3, -30.5, 0), Vector3(9, -30.7, -6), # Figure of eight.
		Vector3(62, 56.5, 180), Vector3(69, 56.7, 175), Vector3(78, 56.5, 185), Vector3(86, 56.6, 180), # Ramps.
		Vector3(-122, 89, 180), Vector3(-115, 89, 172), Vector3(-60, 89, 180), Vector3(-10, 89, 186), Vector3(40, 89, 180), Vector3(106, 89, 180), Vector3(114, 89, 175), Vector3(121, 89, 184), # Sprint.
		Vector3(46.5, -79, 10), Vector3(66, -78.5, 0), Vector3(90, -79.5, -15), Vector3(105.5, -80, 20), Vector3(120, -79, 0), # Hamlet.
		Vector3(181, -62.5, 0), Vector3(188, -62, -8), Vector3(226, -62.4, 0), Vector3(234, -62.6, 5), Vector3(243, -62.4, 0), Vector3(252, -62.5, -6), Vector3(268, -62.4, 0), # Fair.
		Vector3(171, -34, 90), Vector3(171, -27, 95), Vector3(222, -34, 0), Vector3(232, -34, 180), Vector3(234, -2, 90), Vector3(222, 30, 0), Vector3(230, 32, 175), Vector3(281, -8, -90), Vector3(281, 1, -84), # Hairpins.
		Vector3(226, 61, 180), Vector3(240, 61.4, 176), Vector3(290, 63.5, 180), Vector3(346, 64, 180), Vector3(356, 64, 186), Vector3(318, -62, 0), Vector3(340, -57, 0),
	],
	"grandstand": [Vector3(-92, -48, 0), Vector3(202, -66, 0), Vector3(214.5, -66, 0)],
	"stall": [Vector3(228, -72, 0), Vector3(236, -73, 6), Vector3(244, -72.5, -5), Vector3(252, -73, 3), Vector3(59.5, -80, 10), Vector3(-110, -79, -8), Vector3(260.5, -72, -8)],
	"table": [Vector3(-127, -78, 0), Vector3(-121, -77, 40), Vector3(-116.5, -80, 15), Vector3(-132, -75, 60), Vector3(71, -79, 0), Vector3(76, -80, 30), Vector3(231, -67, 20), Vector3(240, -67.5, 0), Vector3(248, -67, 50), Vector3(256.5, -67, 10)],
	"bench": [Vector3(38, -81, 0), Vector3(98, -81, 0), Vector3(327, -72, 0), Vector3(-104, -84, 0)],
	"lantern": [Vector3(34, -77, 0), Vector3(52, -77, 0), Vector3(80, -77.5, 0), Vector3(110, -78, 0), Vector3(-134, -70, 0), Vector3(-112, -70, 0), Vector3(222, -64.5, 0), Vector3(262, -64.5, 0)],
	"bikes": [Vector3(48.6, -83, 0), Vector3(-114, -86, 0), Vector3(174, -62, 0), Vector3(62, -84, 0)],
	"handcart": [Vector3(72.5, -83, 20), Vector3(222, -69, -15), Vector3(-107, -74, 25)],
	"crates": [Vector3(61, -86, 0), Vector3(-116, -90, 0), Vector3(265, -71, 10), Vector3(134.5, -85, 0), Vector3(-26, -78, 0)],
	"woodpile": [Vector3(46.5, -90, 0), Vector3(120, -90, 0), Vector3(358, -80, 0)],
	"garden": [Vector3(90.5, -87, 0), Vector3(105.5, -88, 0), Vector3(320, -80, 0)],
	"laundry": [Vector3(46, -86, 10), Vector3(120, -86, -8), Vector3(340, -73, 5), Vector3(400, -77, 15)],
	"well": [Vector3(75.5, -84, 0), Vector3(338, -69, 0)],
	"van": [Vector3(158, -52, 90), Vector3(158, -47, 90), Vector3(158, -42, 88), Vector3(158.5, -32, 92), Vector3(166, -10, 60), Vector3(274, -76, 20), Vector3(280, -76, 15), Vector3(-96, -86, 0)],
	"camp": [Vector3(288, -70, 0), Vector3(262, 76, 200)],
	"wagon": [Vector3(364, -72, 20)],
	"tractor": [Vector3(358, -66, -30), Vector3(140, -80, 200)],
	"trailer": [Vector3(300, -78, 10)],
	"hay": [Vector3(366, -78, 10), Vector3(371, -75, 50), Vector3(306, -70, 0), Vector3(214, 70, 20), Vector3(330, 74, -10)],
	"crops": [Vector3(308, -86, 0), Vector3(318, -88, 0), Vector3(384, -84, 0)],
	"scarecrow": [Vector3(312, -83, 10), Vector3(390, -79, -15)],
	"cow": [Vector3(378, -64, 0), Vector3(384, -70, 130), Vector3(390, -62, -30), Vector3(396, -69, 80), Vector3(372, -61, 200), Vector3(304, 76, 40), Vector3(311, 80, 170), Vector3(318, 73, -60), Vector3(190, 78, 20), Vector3(198, 82, 150)],
	"logtruck": [Vector3(172, 74, 8)],
	"forklift": [Vector3(-34, -72, 40)],
	"fingerpost": [Vector3(156, 20, 0), Vector3(282, -58, 30)],
	"pennant": [Vector3(-125, 84, 0), Vector3(125, 84, 0), Vector3(196, -60, 0), Vector3(220.5, -60, 0), Vector3(153, 38, 0), Vector3(153, 22, 0), Vector3(-99, -42, 0), Vector3(-85, -42, 0)],
	"bunting": [Vector3(-125, STRIP, 90), Vector3(125, STRIP, 90), Vector3(-122, -72, 0), Vector3(-58, -71.5, 0), Vector3(43, -78, 0), Vector3(66, -77.6, 0), Vector3(95, -78.4, 0), Vector3(153, 30, 90), Vector3(232, -65.5, 0), Vector3(253, -65.5, 0)],
	"tree": [Vector3(34, -91, 0), Vector3(60, -92, 90), Vector3(90, -93, 40), Vector3(106, -93, 200), Vector3(-134, -88, 0), Vector3(-108, -90, 70), Vector3(322, -87, 0), Vector3(342, -88, 120), Vector3(376, -82, 60), Vector3(236, 80, 0), Vector3(280, 74, 40), Vector3(210, -84, 0), Vector3(246, -84, 130), Vector3(168, -76, 20)],
}
const GUARDS: Array[Array] = [
	[Vector2(-104, -42), Vector2(-74, -42)], [Vector2(-29, -28), Vector2(13, -28)], [Vector2(57, 54), Vector2(93, 54)],
	[Vector2(-125, 86), Vector2(-107, 86)], [Vector2(-66, 86), Vector2(-51, 86)], [Vector2(-16, 86), Vector2(-1, 86)], [Vector2(34, 86), Vector2(49, 86)], [Vector2(101, 86), Vector2(125, 86)],
	[Vector2(176, -59.5), Vector2(272, -59.5)], [Vector2(173.5, -37), Vector2(173.5, -22)], [Vector2(219, 58.5), Vector2(246, 58.5)], [Vector2(338, 61.5), Vector2(362, 61.5)],
]
const FENCES: Array[Array] = [[Vector2(314, -66), Vector2(334, -66)], [Vector2(368, -57), Vector2(402, -57)], [Vector2(402, -57), Vector2(402, -72)], [Vector2(296, 70), Vector2(324, 70)], [Vector2(296, 70), Vector2(296, 86)], [Vector2(324, 70), Vector2(324, 86)]]

var flyer: Node3D # A plane that goes round overhead.
var flat := SurfaceTool.new()
var rng := RandomNumberGenerator.new()


func _map() -> Track:
	return TrainingGround.new()


func _ready() -> void:
	rng.seed = 3
	_build_ground()
	_paint()
	for deck in track.decks:
		var at: Vector3 = (deck.a + deck.b) / 2.0
		if deck.look == "ramp":
			_build_ramp(deck.a, deck.b, deck.width)
		else:
			_place(deck.look, [Transform3D(Basis(), Vector3(at.x, 0, at.z))])
	var details := preload("res://sandbox/places/clay_details.gd").new()
	details.world = self
	details.track = track
	details._draw()
	_build_props()
	_build_life()
	_plant()


func _at(at: Vector2, height := 0.0) -> Vector3:
	return Vector3(TrainingGround.MIDDLE.x + at.x, height, TrainingGround.MIDDLE.y + at.y)


func _turned(at: Vector2, degrees := 0.0) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, deg_to_rad(degrees)), _at(at))


## Concrete slabs of slightly different greys, the dirt field, the clay, and the land around, green in the west and steppe in the east.
## Chunks are computed on all cores, or the player would wait for seconds.
func _build_ground() -> void:
	const CHUNKS := Vector2i(19, 9)
	var pieces: Array[SurfaceTool] = []
	pieces.resize(CHUNKS.x * CHUNKS.y)
	var group := WorkerThreadPool.add_group_task(func(n: int) -> void: pieces[n] = _ground_chunk(Vector2i(n % CHUNKS.x - 6, n / CHUNKS.x) * CHUNK - Vector2i(0, 72)), pieces.size())
	WorkerThreadPool.wait_for_group_task_completion(group)
	for n in pieces.size():
		_add_mesh(pieces[n].commit(), _matte(Color.WHITE), n % CHUNKS.x > 10) # The hill throws a shadow.


func _ground_chunk(first: Vector2i) -> SurfaceTool:
	const CELL := 2.5
	const SLAB := 10.0
	const ROW := CHUNK + 1
	var points: Array[Vector3] = []
	for n in ROW * ROW:
		var p := _at(Vector2(first.x + n % ROW, first.y + n / ROW) * CELL)
		p.y = track.terrain(p.x, p.z)
		points.append(p)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for n in CHUNK * CHUNK:
		var cell := Vector2(first.x + n % CHUNK, first.y + n / CHUNK)
		var a := n / CHUNK * ROW + n % CHUNK
		for face: Array in [[a, a + 1, a + ROW + 1], [a, a + ROW + 1, a + ROW]]:
			var middle := (points[face[0]] + points[face[1]] + points[face[2]]) / 3.0
			var normal := (points[face[2]] - points[face[0]]).cross(points[face[1]] - points[face[0]]).normalized()
			st.set_normal(normal)
			st.set_color(_vivid(_color(middle, (cell * CELL / SLAB).floor(), 1.0 - normal.y)))
			for k: int in face:
				st.add_vertex(points[k])
	return st


## `steep` is 0 on level ground and 1 on a wall.
func _color(at: Vector3, slab: Vector2, steep: float) -> Color:
	var spread: float = patches.get_noise_2d(at.x * 3.0, at.z * 3.0)
	var from := Vector2(at.x, at.z) - TrainingGround.MIDDLE
	var grass := Color("4b562b").lerp(Color("645f36"), clampf(0.4 + spread * 1.6, 0.0, 1.0))
	var steppe := Color("6b5a38").lerp(Color("7d6c43"), clampf(0.5 + spread * 1.6, 0.0, 1.0))
	if at.y > 2.2 and from.distance_to(TrainingGround.HILL_TOP) < 36.0: # Layers of rock.
		return Color("7b5a42").lerp(Color("94745a"), 0.5 + 0.5 * sin(at.y * 1.7)).lerp(steppe, 0.7 if steep < 0.35 else 0.0)
	var land := grass.lerp(steppe, track.dryness(at.x, at.z))
	if from.x > 30.0 and from.x < 148.0 and from.y + spread * 6.0 < -84.0: # Under the houses.
		return land
	var inside := TrainingGround.HALF - from.abs()
	if minf(inside.x, inside.y) > 0.0:
		var concrete := Color("6b6964").darkened(fposmod(sin(slab.x * 12.9 + slab.y * 78.2) * 437.5, 1.0) * 0.09)
		if absf(from.y - STRIP) < 10.0:
			concrete = Color("515153") # Asphalt.
		var dirt := Color("54442f").lerp(Color("675640"), clampf(0.4 + spread * 2.0, 0.0, 1.0)).darkened(0.12 if at.y < 0.3 else 0.0)
		concrete = dirt.lerp(concrete, smoothstep(0.93, 1.1, track.field(at.x, at.z))) # Cars carry it out onto the concrete.
		# The land creeps over the edges, and the wind blows sand far in from the steppe.
		var creep := smoothstep(4.0, 0.0, minf(inside.x, inside.y) + spread * 9.0)
		var sand := smoothstep(26.0, 0.0, TrainingGround.HALF.x - from.x + spread * 45.0)
		land = concrete.lerp(land, maxf(creep, sand * 0.75))
	var clay := Color("6b4d38").lerp(Color("7a5b43"), clampf(0.4 + spread * 1.5, 0.0, 1.0))
	return clay.lerp(land, smoothstep(-2.0, 5.0, track.loop_gap(at.x, at.z) + spread * 5.0))


# ---------- Paint ----------

func _quad(at: Vector2, size: Vector2, color: Color, turn := 0.0) -> void:
	var corners := [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)].map(
		func(c: Vector2) -> Vector3: return _at(at + (c * size / 2.0).rotated(turn), 0.06))
	flat.set_color(color)
	for k: int in [0, 1, 2, 0, 2, 3]:
		flat.add_vertex(corners[k])


func _line(from: Vector2, to: Vector2, width: float, color: Color) -> void:
	_quad((from + to) / 2.0, Vector2(from.distance_to(to), width), color, (to - from).angle())


## Every second piece is left out for a dashed ring.
func _ring(middle: Vector2, radius: float, width: float, color: Color, dashed := false) -> void:
	var pieces := roundi(radius * 1.6 / 2.0) * 4
	for n in range(0, pieces, 2 if dashed else 1):
		_line(middle + Vector2.from_angle(n * TAU / pieces) * radius, middle + Vector2.from_angle((n + 1) * TAU / pieces) * radius, width, color)


## Metres painted on the ground, to be read from the south.
func _number(value: int, at: Vector2) -> void:
	const SIDES := { "a": Vector3(0, -2, 0), "g": Vector3(0, 0, 0), "d": Vector3(0, 2, 0), "f": Vector3(-1, -1, 1), "b": Vector3(1, -1, 1), "e": Vector3(-1, 1, 1), "c": Vector3(1, 1, 1) }
	var digits := str(value)
	for n in digits.length():
		for side in SEGMENTS[int(digits[n])]:
			var place: Vector3 = SIDES[side]
			_quad(at + Vector2((n - (digits.length() - 1) / 2.0) * 3.2 + place.x, place.y), Vector2(0.45, 2.4) if place.z else Vector2(2.4, 0.45), PAINT)


func _paint() -> void:
	flat.begin(Mesh.PRIMITIVE_TRIANGLES)
	flat.set_normal(Vector3.UP)
	for x in range(-140, 150, 10): # Joints between the slabs, not on the asphalt or in the field.
		for z in range(-95, 95, 10):
			var middle := _at(Vector2(x, z + 5))
			if absf(z + 5 - STRIP) > 12.0 and track.field(middle.x, middle.z) > 1.1:
				_quad(Vector2(x, z + 5), Vector2(0.16, 10), JOINT)
				_quad(Vector2(x + 5, z), Vector2(10, 0.16), JOINT)
	# Sprint: a line every 50 m, and the stripes of the old runway at both ends.
	for side: float in [-1.0, 1.0]:
		_line(Vector2(-148, STRIP + side * 9.3), Vector2(148, STRIP + side * 9.3), 0.4, PAINT)
		for n in 6:
			_quad(Vector2(side * 141, STRIP - 7.0 + n * 2.8), Vector2(10, 1.2), PAINT)
	for x in range(-120, 130, 12):
		_quad(Vector2(x, STRIP), Vector2(5, 0.35), PAINT)
	for n in 6:
		var x := -125.0 + n * 50.0
		_quad(Vector2(x, STRIP), Vector2(0.8 if n in [0, 5] else 0.4, 18), PAINT)
		_number(n * 50, Vector2(x + 6.0 if n < 5 else x - 6.0, STRIP + 5.0))
	# Skid pad, and a figure of eight around two islands.
	for radius: float in [10.0, 20.0, 30.0]:
		_ring(SKID_PAD, radius, 0.4, PAINT if radius == 20.0 else FAINT, radius != 20.0)
	for radius: float in [14.2, 15.8, 23.4, 25.0]:
		_ring(SKID_PAD + Vector2(rng.randf(), rng.randf()), radius, 0.32, RUBBER)
	for middle in EIGHT:
		_ring(middle, 16.0, 0.4, YELLOW)
		_ring(middle + Vector2(0.4, 0.3), 11.5, 0.3, RUBBER)
	# Slalom on the way to the ramps.
	for n in 24:
		var from := -134.0 + n * 6.5
		_line(Vector2(from, 45 - 4.5 * sin(from * PI / 20.0)), Vector2(from + 3.4, 45 - 4.5 * sin((from + 3.4) * PI / 20.0)), 0.35, FAINT)
	for n in 3: # Arrows to the ramps.
		for side: float in [-1.0, 1.0]:
			_quad(Vector2(27 + n * 5, 45 + side * 1.6), Vector2(4.4, 0.6), YELLOW, side * -0.8)
	# The start boxes, bays at the hangars and a lead-in line.
	for at in TrainingGround.STARTS:
		if at.x > TrainingGround.HALF.x: # No paint on clay.
			continue
		var turn := deg_to_rad(at.z)
		for box: Vector4 in [Vector4(0, -1.7, 5.6, 0.2), Vector4(0, 1.7, 5.6, 0.2), Vector4(2.9, 0, 0.2, 3.6)]:
			_quad(Vector2(at.x, at.y) + Vector2(box.x, box.y).rotated(turn), Vector2(box.z, box.w), PAINT, turn)
	for n in 9:
		_quad(Vector2(-84 + n * 4.0, -66), Vector2(0.2, 6), FAINT)
	_line(Vector2(-58, -58), Vector2(40, -58), 0.25, YELLOW)
	_paint_wear()
	var paint := ShaderMaterial.new()
	paint.shader = preload("res://sandbox/decal.gdshader")
	paint.render_priority = -2 # Under the dirt.
	_add_mesh(flat.commit(), paint)


## What years of driving left: starts and stops on the sprint, repairs and oil.
func _paint_wear() -> void:
	for n in 7:
		var x := -126.0 + rng.randf_range(0, 6)
		for s: float in [-0.8, 0.8]:
			_quad(Vector2(x + 9, STRIP + (n - 3) * 2.2 + s), Vector2(rng.randf_range(12, 26), 0.34), RUBBER, rng.randf_range(-0.03, 0.03))
			_quad(Vector2(108 + rng.randf_range(0, 14), STRIP + (n - 3) * 2.2 + s), Vector2(rng.randf_range(10, 20), 0.34), Color(RUBBER, 0.2), rng.randf_range(-0.05, 0.05))
	for spot: Vector4 in [Vector4(-60, 20, 20, 10), Vector4(30, 20, 10, 20), Vector4(-110, -50, 20, 10), Vector4(60, 5, 10, 10), Vector4(-20, 90, 30, 10), Vector4(90, 20, 20, 10)]:
		_quad(Vector2(spot.x, spot.y), Vector2(spot.z, spot.w), Color(0.05, 0.05, 0.06, 0.13)) # Slabs cast again.
	for n in 16: # Oil in the bays and where the cars wait.
		var at := Vector2(-82 + (n % 8) * 4.0, -66) if n < 8 else Vector2(rng.randf_range(-40, 30), rng.randf_range(-66, -46))
		for k in 3:
			_quad(at + Vector2(rng.randf(), rng.randf()), Vector2(rng.randf_range(0.6, 1.8), rng.randf_range(0.5, 1.4)), Color(0.05, 0.05, 0.06, 0.16), rng.randf() * PI)


## A place on the loop: `part` of the way from its middle to the outer edge, and metres more.
func _on_loop(i: int, part: float, more := 0.0) -> Vector2:
	var loop: Array[Vector3] = track.loop
	var at := loop[posmod(i, loop.size())]
	var along := loop[posmod(i + 1, loop.size())] - loop[posmod(i - 1, loop.size())]
	return Vector2(at.x, at.y) + Vector2(-along.y, along.x).normalized() * (at.z * part + more)


# ---------- Things ----------

## A wooden ramp on posts, from its low end `a` to its lip `b`.
func _build_ramp(a: Vector3, b: Vector3, width: float) -> void:
	var along := (b - a).normalized()
	var side := along.cross(Vector3.UP).normalized()
	var turn := Basis(side, side.cross(along), -along)
	var boards := [[], []]
	var length := a.distance_to(b)
	for n in int(length / 0.9):
		boards[rng.randi() % 2].append(Transform3D(turn * Basis.from_scale(Vector3(width + rng.randf_range(-0.2, 0.2), 0.2, 0.84)), a + along * (n + 0.5) * 0.9 + Vector3.DOWN * 0.06))
	_boxes(boards[0], Color("7d6a4e"))
	_boxes(boards[1], Color("6f5c44"))
	var timber: Array = []
	for s: float in [-1.0, 0.0, 1.0]:
		timber.append(Transform3D(turn * Basis.from_scale(Vector3(0.3, 0.35, length - 1.0)), a + along * (length / 2.0 + 0.4) + side * s * (width / 2.0 - 0.3) + Vector3.DOWN * 0.3))
		for n in range(1, 7):
			var top := a + along * n * length / 6.0 + side * s * (width / 2.0 - 0.3) + Vector3.DOWN * 0.2
			timber.append(Transform3D(Basis.from_scale(Vector3(0.3, top.y, 0.3)), Vector3(top.x, top.y / 2.0, top.z)))
	_boxes(timber, Color("54442f"))
	_boxes([Transform3D(turn * Basis.from_scale(Vector3(width, 0.36, 0.25)), b + Vector3.DOWN * 0.08)], Color("b8482f")) # The lip, to be seen from afar.


func _build_props() -> void:
	const PROPS := { # Metres east and south of the middle, degrees; at 0 the front looks south.
		"windsock": [Vector3(4, -86, 0)], "plane": [Vector3(24, -80, 28)],
		"van": [Vector3(-82, -67, 180), Vector3(-66, -67, 0)],
		"barrel": [Vector3(-28.6, -76, 0), Vector3(-27.6, -76.6, 0), Vector3(-28, -75, 0), Vector3(12, -88, 0), Vector3(13, -87.4, 0)],
		"boards": [Vector3(-57.8, -78, 90)], "flood": [Vector3(-146, -91, 40), Vector3(147, -60, -60), Vector3(-146, 60, 90), Vector3(146, 60, -90)],
		"heap": [Vector3(142, -70, 30)], "logs": [Vector3(160, -12, 80)], 
		"bench": [Vector3(-2, -80, 0)],
	}
	for prop: String in PROPS:
		_place(prop, PROPS[prop].map(func(p: Vector3) -> Transform3D: return _turned(Vector2(p.x, p.y), p.z)))
	var tyres: Array = []
	for middle: Vector2 in EIGHT + [SKID_PAD]:
		for n in 8:
			var a := n * TAU / 8.0
			tyres.append(_turned(middle + Vector2.from_angle(a) * 3.6, 90.0 - rad_to_deg(a)))
			track.add_obstacle(TrainingGround.MIDDLE.x + middle.x + cos(a) * 3.6, TrainingGround.MIDDLE.y + middle.y + sin(a) * 3.6, 0.8)
	for n in 9: # Behind the start of the sprint.
		tyres.append(_turned(Vector2(-154, STRIP - 12.0 + n * 3.0), 90.0))
	_place("tyres", tyres)
	var cones := range(8).map(func(n: int) -> Transform3D: return _turned(Vector2(-130 + n * 20, 45)).scaled_local(Vector3.ONE * 1.6))
	for deck_x: float in [46, 104]:
		for side: float in [-1.0, 1.0]:
			cones.append(_turned(Vector2(deck_x, 45 + side * 6.0)).scaled_local(Vector3.ONE * 1.6))
	_place("cone", cones)
	_place("barrier", range(6).map(func(n: int) -> Transform3D: return _turned(Vector2(-20 + n * 3.2, -73))))
	for n in 2: # Mechanics and teachers.
		var people := [Vector3(-31, -62, 60), Vector3(-16, -71, 10), Vector3(-6, -71, -20), Vector3(-70, -70, 40), Vector3(19, -73, 30), Vector3(-76, -71, -60), Vector3(172, -9, 60), Vector3(174, -7, 40)]
		_place("sawyer", range(n, 8, 2).map(func(k: int) -> Transform3D: return _turned(Vector2(people[k].x, people[k].y), people[k].z).scaled_local(Vector3.ONE * 1.2)), { "shirt": [Color("2f5d86"), Color("b0622c")][n] })

	# The loop: arrows outside the bends, bales inside them, an old fence on the edge of the hollow.
	var arrows: Array = []
	var bales: Array = []
	var posts: Array = []
	var loop: Array[Vector3] = track.loop
	for i in loop.size():
		var ahead := _on_loop(i + 1, 0.0) - _on_loop(i, 0.0)
		var bend := (_on_loop(i, 0.0) - _on_loop(i - 1, 0.0)).angle_to(ahead)
		var outer := -signf(bend)
		var turn := -rad_to_deg(ahead.angle())
		var long_bend := loop[i].x > TrainingGround.HILL_TOP.x + 20.0
		if long_bend:
			posts.append(_on_ground(_on_loop(i, 1.0, 3.4), turn))
		if (long_bend or absf(bend) > 0.13) and _on_loop(i, 0.0).distance_to(TrainingGround.WAY_IN[1]) > 13.0:
			if i % 4 == 0:
				arrows.append(_on_ground(_on_loop(i, outer, 1.8 * outer), turn))
			if i % 3 == 0:
				bales.append(_on_ground(_on_loop(i, -outer, -1.5 * outer), turn))
	_place("chevron", arrows)
	_place("bale", bales)
	_place("fence", posts)
	var rocks: Array = []
	for attempt in 500:
		var at := Vector2(rng.randf_range(315, 385), rng.randf_range(-31, 39))
		var p := _at(at)
		if rocks.size() < 34 and track.outside(p.x, p.z) == 0.0 and track.loop_gap(p.x, p.z) > 4.0 and at.distance_to(TrainingGround.HILL_TOP) < 34.0:
			rocks.append(_spot(_on_ground(at, 0).origin, rng, 0.5, 1.7))
	_place("rock", rocks, { "stone": Color("80634c") })


## Panels of one prop in a row, `length` metres each.
func _row(prop: String, from: Vector2, to: Vector2, length: float) -> void:
	var amount := maxi(1, roundi(from.distance_to(to) / length))
	var turn := -rad_to_deg((to - from).angle())
	_place(prop, range(amount).map(func(n: int) -> Transform3D: return _on_ground(from.lerp(to, (n + 0.5) / amount), turn)))


## The hamlet, the club and the farm. People come to watch, as in the village of the valley.
func _build_life() -> void:
	for building: String in HOUSES:
		for n in 2:
			var spots: Array = HOUSES[building].filter(func(p: Vector4) -> bool: return int(p.w) == n).map(func(p: Vector4) -> Transform3D: return _on_ground(Vector2(p.x, p.y), p.z))
			_place(building, spots, HOUSE_PAINT[building][n])
			for spot: Transform3D in spots:
				for x: float in [-2.6, 0.0, 2.6]:
					var at := spot * Vector3(x, 0, 0)
					track.add_obstacle(at.x, at.z, 3.4)
	for prop: String in LIFE:
		_place(prop, LIFE[prop].map(func(p: Vector3) -> Transform3D:
			taken.append(TrainingGround.MIDDLE + Vector2(p.x, p.y))
			return _on_ground(Vector2(p.x, p.y), p.z)))
	var people: Array = []
	for stand: Vector3 in LIFE.grandstand:
		people.append_array(_seated(_on_ground(Vector2(stand.x, stand.y), stand.z), rng))
	_place_people(people)
	for row: Array in GUARDS:
		_row("guard", row[0], row[1], 3.0)
	for row: Array in FENCES:
		_row("fence", row[0], row[1], 4.0)
	for n in 6:
		_build_bird(rng)
		var circle: Vector4 = birds[-1].get_meta("circle")
		birds[-1].set_meta("circle", Vector4(TrainingGround.MIDDLE.x - 120.0 + n * 100.0, TrainingGround.MIDDLE.y + rng.randf_range(-60, 60), circle.z, circle.w))
	_place("plane", [Transform3D()], {}, false)
	flyer = get_child(-1)


func _process(delta: float) -> void:
	super(delta)
	const ROUND := Vector2(230, 85) # Metres, about the whole ground.
	var a := clock * 0.17
	var ahead := Vector3(-sin(a) * ROUND.x, 0, cos(a) * ROUND.y).normalized()
	flyer.basis = Basis.looking_at(ahead, Vector3.UP, true).rotated(ahead, 0.3)
	flyer.position = _at(Vector2(140 + cos(a) * ROUND.x, sin(a) * ROUND.y), 27.0)


func _on_ground(at: Vector2, degrees: float) -> Transform3D:
	var spot := _turned(at, degrees)
	spot.origin.y = track.terrain(spot.origin.x, spot.origin.z) - 0.05
	return spot


## Trees and bushes on the bank, grass on the verge.
func _plant() -> void:
	var spots := { "tree": [[], [], [], []], "pine": [[], [], [], []], "bush": [[], [], [], []], "tuft": [[], [], [], []] }
	var trees: Array[Vector2] = []
	for attempt in 5600:
		var at := Vector2(rng.randf_range(-200, 500), rng.randf_range(-150, 150))
		var p := _at(at)
		var out: float = track.outside(p.x, p.z)
		p.y = track.terrain(p.x, p.z) - 0.1
		var prop := ""
		var dry: bool = rng.randf() < track.dryness(p.x, p.z)
		if at.x > 152.0 and out == 0.0: # Scrub around the loop.
			if track.loop_gap(p.x, p.z) > 2.0 and p.y < 9.0:
				if taken.any(func(o: Vector2) -> bool: return o.distance_squared_to(Vector2(p.x, p.z)) < 16.0):
					continue
				prop = "tuft" if rng.randf() < 0.6 else "bush"
				spots[prop][3].append(_spot(p, rng, 0.6, 1.3))
			continue
		if out > 1.0 and out < TrainingGround.VERGE:
			prop = "tuft" if rng.randf() < 0.75 else "bush"
		elif out > TrainingGround.VERGE + 7.0:
			if dry and rng.randf() < 0.88: # The wood thins out into the steppe.
				prop = "tuft" if rng.randf() < 0.6 else "bush"
			elif at.y > 0.0 and out < 22.0: # Between the camera and the ground only low plants.
				prop = "bush"
			elif trees.all(func(o: Vector2) -> bool: return o.distance_squared_to(at) > 30.0):
				trees.append(at)
				prop = "pine" if patches.get_noise_2d(p.x * 2.0, p.z * 2.0) > 0.0 else "tree"
		if prop:
			spots[prop][3 if dry else rng.randi() % 4].append(_spot(p, rng, 0.8, 1.5))
	for n in 130: # Grass in the joints, away from the exercises.
		var at := Vector2(rng.randi_range(-14, 14) * 10.0, rng.randf_range(-94, -62) if n % 2 else rng.randf_range(84, 94))
		spots["tuft"][n % 4].append(_spot(_at(at), rng, 0.5, 1.0))
	const GREENS := { "tree": LEAVES, "pine": [Color("37482f"), Color("3f5032"), Color("465733"), Color("3b4a30")] }
	for prop: String in spots:
		for n in 4:
			_place(prop, spots[prop][n], { "leaf": GREENS.get(prop, [Color("5c6432"), Color("56682f"), Color("69703a"), Color("7a7440")])[n] }, false) # Out of reach.
