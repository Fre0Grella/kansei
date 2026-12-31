extends "res://sandbox/places/road_details.gd"
## The ground of the training ground close up, drawn like the footpath of the valley: trodden edges, worn wheel
## tracks, stones and pushed-up clay on the tracks; cracks, puddles, sand and grass on the concrete.

const EARTHS: Array[Color] = [Color("76573f"), Color("7f5f46"), Color("6e503a"), Color("876850")]
const WORN := Color(0.66, 0.5, 0.36, 0.5)
const RUT := Color(0.2, 0.12, 0.07, 0.36)
const SPRINT := 72.0

var stones: Array = []
var tufts: Array = []


func _draw_all() -> void:
	_draw_concrete()
	var middle := TrainingGround.MIDDLE + TrainingGround.HILL_TOP
	var west: Array[Vector3] = []
	for n in 33:
		var on := middle + Vector2.from_angle(PI / 2.0 + n * PI / 32.0) * TrainingGround.RING
		west.append(Vector3(on.x, on.y, 8.0))
	var way_in: Array[Vector3] = []
	for at in TrainingGround.WAY_IN:
		way_in.append(Vector3(TrainingGround.MIDDLE.x + at.x, TrainingGround.MIDDLE.y + at.y, 6.0))
	var long_way: Array[Vector3] = []
	for p: Vector3 in track.loop + track.loop.slice(0, 2):
		long_way.append(p + Vector3(TrainingGround.MIDDLE.x, TrainingGround.MIDDLE.y, 0.0))
	var lines := [way_in, west, long_way].map(_every_step)
	for line: Array in lines:
		_draw_clay(line)
	for line: Array in lines: # Over all of the clay, or a line would cover the edges of another.
		_draw_edges(line)
		_draw_tracks(line)
	_draw_bends(lines[2])
	world._place("pebble", stones.map(func(at: Vector3) -> Transform3D: return world._spot(at, rng, 0.35, 0.95)), { "stone": Color("80634c") })
	world._place("tuft", tufts, { "leaf": Color("7a7440") })


## The same line with a point every Track.STEP.
func _every_step(line: Array) -> Array:
	var points := [line[0]]
	for n in range(1, line.size()):
		while Vector2(points[-1].x, points[-1].y).distance_to(Vector2(line[n].x, line[n].y)) >= Track.STEP:
			var before: Vector3 = points[-1]
			points.append(before.lerp(line[n], Track.STEP / Vector2(before.x, before.y).distance_to(Vector2(line[n].x, line[n].y))))
	return points


func _follow(line: Array) -> void:
	path = PackedVector2Array(line.map(func(p: Vector3) -> Vector2: return Vector2(p.x, p.y)))


func _earth() -> Color:
	return world._vivid(EARTHS[rng.randi() % EARTHS.size()])


func _draw_clay(line: Array) -> void:
	_follow(line)
	for i in line.size() - 1:
		for n in 4:
			flat.set_color(_earth().lerp(world._vivid(EARTHS[0]), 0.7))
			var corners := [Vector2i(0, n), Vector2i(1, n), Vector2i(1, n + 1), Vector2i(0, n + 1)].map(func(c: Vector2i) -> Vector3:
				return _at(i + c.x, (c.y / 2.0 - 1.0) * line[i + c.x].z))
			for k: int in [0, 1, 2, 0, 2, 3]:
				flat.add_vertex(corners[k])


func _draw_edges(line: Array) -> void:
	_follow(line)
	for i in line.size() - 1:
		for s: float in [-1.0, 1.0]:
			var edge: float = s * line[i].z
			var at := _at(i, edge)
			if track.loop_gap(at.x, at.z) < -1.2: # Another line goes on here.
				continue
			_blob(i + rng.randf(), edge + rng.randf_range(-0.7, 0.7), rng.randf_range(2.6, 5.5), rng.randf_range(1.2, 2.6), _earth())
			_blob(i + rng.randf(), edge - s * rng.randf_range(0.5, 2.0), rng.randf_range(1.6, 3.4), rng.randf_range(0.6, 1.3), _earth().darkened(0.08))
			if rng.randf() < 0.55:
				stones.append(_at(i + rng.randf(), edge + s * rng.randf_range(0.3, 2.4), 0.02))
			if rng.randf() < 0.4:
				tufts.append(world._spot(_at(i + rng.randf(), edge + s * rng.randf_range(0.8, 2.4), 0.0), rng, 0.6, 1.2))
		if i % 2:
			_litter(i, 0.0, Vector2(3.0, line[i].z), 6, Vector2(0.45, 0.14), _earth().darkened(0.18))


## Pale where the wheels have worn the clay smooth, dark where they have dug.
func _draw_tracks(line: Array) -> void:
	_follow(line)
	for n in line.size() / 4:
		var length := mini(rng.randi_range(9, 20), line.size() - 2)
		var from := rng.randi_range(0, line.size() - 1 - length)
		var across := rng.randf_range(-0.6, 0.6)
		var bow := rng.randf_range(-0.22, 0.22)
		var dug := n % 3 == 0
		for s: float in [-0.8, 0.8]:
			_stripe(range(from, from + length).map(func(i: int) -> Vector2: return Vector2(i, (across + bow * sin((i - from) * 0.22)) * line[i].z + s)),
				0.38 if dug else 0.62, RUT if dug else WORN)


## What the cars push out of the sharp bends, and the water that stays inside them.
func _draw_bends(line: Array) -> void:
	_follow(line)
	var bank: Array = []
	var side := 0.0
	for i in range(1, line.size() - 1):
		var bend := (path[i] - path[i - 1]).angle_to(path[i + 1] - path[i])
		if absf(bend) > 0.12:
			side = -signf(bend)
			bank.append(Vector3(i, side * (line[i].z + 0.4 + rng.randf_range(-0.25, 0.25)), rng.randf_range(0.25, 0.45)))
		elif bank.size() > 0:
			if bank.size() > 5:
				bank[0].z = -0.05
				bank[-1].z = -0.05
				_ridge(bank, 2.0, _earth())
				var middle: float = bank[bank.size() / 2].x
				_blob(middle, -side * (line[i].z - 1.5), 6.0, 3.4, _earth().darkened(0.25))
				_puddle(middle, -side * (line[i].z - 1.4), 2.8)
			bank.clear()


# ---------- Concrete ----------

## Places here are metres east and south of the middle of the ground.
func _draw_concrete() -> void:
	path.clear()
	for n in 160:
		path.append(TrainingGround.MIDDLE + Vector2(-160.0 + n * Track.STEP, 0.0))
	var i := func(x: float) -> float: return (x + 160.0) / Track.STEP
	for crack: Vector3 in [Vector3(-132, 20, 7), Vector3(-104, 32, -6), Vector3(-60, -30, 7), Vector3(-50, 28, -8), Vector3(-34, 14, 6), Vector3(-8, 26, 7), Vector3(18, 12, -7), Vector3(30, -40, 6), Vector3(44, 14, 8), Vector3(56, -20, -6), Vector3(-140, -40, 6), Vector3(-70, 56, 6), Vector3(10, 56, -6), Vector3(110, 18, 7), Vector3(-90, 90, -5), Vector3(20, 90, -5)]:
		_crack(i.call(crack.x), crack.y, crack.z)
	for puddle: Vector3 in [Vector3(-136, 4, 3.6), Vector3(-54, 8, 3), Vector3(36, -16, 3.8), Vector3(-40, 56, 3), Vector3(-6, -66, 2.6), Vector3(112, 56, 3.4)]:
		_puddle(i.call(puddle.x), puddle.y, puddle.z)
	# Grass and sand over the edges.
	var half := TrainingGround.HALF
	for n in 170:
		var t := rng.randf_range(-1.0, 1.0)
		var at: Vector2 = [Vector2(t * half.x, -half.y), Vector2(t * half.x, half.y), Vector2(-half.x, t * half.y)][n % 3] + Vector2(rng.randf_range(-1.5, 1.5), rng.randf_range(-1.5, 1.5))
		_blob(i.call(at.x), at.y, rng.randf_range(3, 8), rng.randf_range(2, 4), _land(at))
	for n in 110:
		var at := Vector2(half.x - absf(rng.randfn(0.0, 9.0)), rng.randf_range(-70, 95))
		if absf(at.y - SPRINT) > 11.0 or at.x > 143.0:
			_blob(i.call(at.x), at.y, rng.randf_range(3, 9), rng.randf_range(1.2, 3.5), Color(_land(at), rng.randf_range(0.5, 0.95)))
	# The dirt field: an uneven rim, clods, and tracks of who went through.
	for n in 70:
		var way := Vector2.from_angle(n * TAU / 70.0)
		var reach := 0.6
		while reach < 1.4 and track.field(TrainingGround.MIDDLE.x + TrainingGround.FIELD.x + way.x * TrainingGround.FIELD_HALF.x * reach, TrainingGround.MIDDLE.y + TrainingGround.FIELD.y + way.y * TrainingGround.FIELD_HALF.y * reach) < 1.03:
			reach += 0.02
		var at := TrainingGround.FIELD + way * TrainingGround.FIELD_HALF * reach
		_blob(i.call(at.x), at.y, rng.randf_range(3, 6), rng.randf_range(2, 4), MUD.lerp(EARTH, rng.randf()))
		_litter(i.call(at.x), at.y, Vector2(5, 5), 4, Vector2(0.5, 0.18), MUD)
		if n % 2:
			stones.append(_at(i.call(at.x + way.x * 2.0), at.y + way.y * 2.0, 0.02))
	for tyres: Vector4 in [Vector4(76, 128, -30, -44), Vector4(74, 126, -50, -28), Vector4(80, 130, -12, -34)]:
		_tyres(i.call(tyres.x), i.call(tyres.y), tyres.z, tyres.w, 0.5, 1.6, Color(MUD.darkened(0.25), 0.6))
	for tyres: Vector4 in [Vector4(72, 40, -34, -26), Vector4(76, 46, -48, -54), Vector4(150, 104, 30, 18), Vector4(150, 96, 31, 36), Vector4(150, 112, 28, 4), Vector4(150, 118, 30, 56)]: # Carried out onto the concrete.
		_tyres(i.call(tyres.x), i.call(tyres.y), tyres.z, tyres.w, 0.5, 1.6, Color(_earth(), 0.55))
	_litter(i.call(140.0), 30.0, Vector2(16, 9), 50, Vector2(0.5, 0.16), EARTHS[2])


func _land(at: Vector2) -> Color:
	var dry: float = track.dryness(TrainingGround.MIDDLE.x + at.x, TrainingGround.MIDDLE.y + at.y)
	return world._vivid(Color("545d2f").lerp(Color("74643e"), dry).lightened(rng.randf_range(0.0, 0.06)))
