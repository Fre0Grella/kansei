## The sawmill at the start, the wood with its trail, the broken bridge and the meadows.
## A place is Vector3(segment, metres to the right of the middle of the road, turn in degrees).

## Turned with the road: at 0 the right side of a prop points along it and its front to the right.
const ALONG := {
	"gantry": [Vector3(0, 0, 90)],
	"grandstand": [Vector3(649, -17.5, 0)],
	"bale": [Vector3(3, -13.6, 0), Vector3(5, -13.6, 0), Vector3(7, -13.4, 0), Vector3(9, -13.2, 0), Vector3(11, -13, 0), Vector3(13, -13, 0), Vector3(646, -13.6, 0), Vector3(641, 14, 0), Vector3(643, 14, 0), Vector3(645, 14, 0), Vector3(3, 14, 0), Vector3(5, 14, 0), Vector3(7, 14, 0)],
	"tyres": [Vector3(17, 13, 0), Vector3(18, 13, 0), Vector3(19, 13, 0), Vector3(20, 13, 0), Vector3(21, 13, 0), Vector3(22, 13, 0), Vector3(23, 13, 0), Vector3(24, 13, 0), Vector3(25, 13, 0), Vector3(26, 13, 0), Vector3(22, -12, 0), Vector3(24, -12, 0)],
	"barrier": [Vector3(10, 13.4, 0), Vector3(11, 13.4, 0), Vector3(12, 13.4, 0), Vector3(13, 13.4, 0), Vector3(60, -9.6, 20), Vector3(61, -9.4, 0), Vector3(62, -9.2, 0), Vector3(60, 9.6, -20), Vector3(61, 9.4, 0), Vector3(62, 9.2, 0), Vector3(86, -9.6, 0), Vector3(87, -9.8, 0), Vector3(90, 11.4, 0), Vector3(91, 11.6, 0)],
	"cone": [Vector3(58, -9.4, 0), Vector3(59, -9.6, 0), Vector3(58, 9.4, 0), Vector3(59, 9.6, 0), Vector3(88, -10.4, 0), Vector3(89, -10.6, 0), Vector3(29, -11.6, 0), Vector3(33, -11.2, 0)],
	"grapple": [Vector3(31, -15.5, -72)],
	"logtruck": [Vector3(43, -14.5, 0)],
	"fieldgate": [Vector3(53, -13, 0), Vector3(101, 13.5, 180)],
	"leaner": [Vector3(617, 17.5, 80)],
	"trunk": [Vector3(556, 14, 80), Vector3(608, 18, 8), Vector3(626, -15, 95), Vector3(570, 15.5, 20), Vector3(596, -15, 70), Vector3(565, -15.5, 75)],
	"logs": [Vector3(32, 17, 90)],
}
## Turned to the camera: at 0 the front of a prop looks south.
const FREE := {
	"boards": [Vector3(15, -17, -12), Vector3(18, -16.5, -20), Vector3(561, 21, 25), Vector3(39, 15.5, 30)],
	"forklift": [Vector3(10, -19, -25)],
	"barrel": [Vector3(6, -18.5, 0), Vector3(6, -19.6, 0), Vector3(7, -19, 0), Vector3(34, -11.6, 0), Vector3(34, -12.6, 0)],
	"tractor": [Vector3(55, 17, 14), Vector3(106, -17, 200)],
	"wagon": [Vector3(53, 17.2, 8), Vector3(98, -19, 160)],
	"cow": [Vector3(49, -17, 20), Vector3(51, -21, 160), Vector3(55, -17, -20), Vector3(57, -20, 200), Vector3(58, -15.5, 60), Vector3(94, -17, 10), Vector3(96, -14.8, 170), Vector3(101, -17, -30), Vector3(103, -20, 120), Vector3(109, 17, 30), Vector3(112, 16, 190), Vector3(114, 19, 80)],
	"hay": [Vector3(47, 15, 20), Vector3(50, 18, -30), Vector3(59, 16, 10), Vector3(93, -22, 15), Vector3(107, -22, -20), Vector3(97, 16, 10), Vector3(106, 16.5, 40), Vector3(116, 15, -10)],
	"shrine": [Vector3(48, -12.5, 0), Vector3(118, -14, 20)],
	"fingerpost": [Vector3(91, -11.6, 10), Vector3(570, -11.6, -20), Vector3(634, -14, 15)],
	"camp": [Vector3(609, -20, 5)],
	"hide": [Vector3(593, 16, 0), Vector3(569, -17, -10)],
	"deer": [Vector3(560, -14.5, 200), Vector3(562, -16.5, 20), Vector3(579, 14, 0), Vector3(581, 16, 160), Vector3(603, 15, -20), Vector3(619, -15, 180), Vector3(621, -17.5, 20)],
	"stump": [Vector3(555, 12.5, 0), Vector3(559, 14, 0), Vector3(561, 15.5, 0), Vector3(558, 18, 0), Vector3(567, -12.5, 0), Vector3(572, -14, 0), Vector3(589, -12.5, 0), Vector3(591, -14.5, 0), Vector3(600, -13, 0), Vector3(604, -14, 0), Vector3(613, -13, 0), Vector3(623, -13, 0), Vector3(630, 14, 0), Vector3(37, -13, 0)],
	"mushroom": [Vector3(553, 12, 0), Vector3(566, 12.5, 90), Vector3(574, 11.5, 40), Vector3(587, 12, 0), Vector3(590, -12, 120), Vector3(598, -12.5, 60), Vector3(606, 13, 0), Vector3(614, -13.8, 200), Vector3(618, 13, 0), Vector3(625, -12.6, 20), Vector3(631, 12.5, 0)],
	"sawyer": [Vector3(8, -18.4, 40), Vector3(16, -14.6, 0), Vector3(32, -12.6, 60), Vector3(29, -13, 20), Vector3(41, -11.6, 0), Vector3(557, 15.5, 200), Vector3(562, 17.5, -30), Vector3(612, -18.5, 200), Vector3(611, -22, -40), Vector3(54, 14.6, 120)],
}
## On the river: x, z, turn.
const WRECKS: Array[Vector3] = [Vector3(344, 339, 35), Vector3(319, 344, -20)]
const DRIFTWOOD: Array[Vector3] = [Vector3(341, 333, 70), Vector3(346, 344, 130), Vector3(339, 344, 20), Vector3(322, 377, 60), Vector3(326, 380, 15)]
const FENCES: Array[Vector3] = [Vector3(50, 52, -13), Vector3(54, 60, -13), Vector3(46, 60, 12.5), Vector3(90, 118, -13), Vector3(90, 100, 13.5), Vector3(102, 118, 13.5)] ## First and last segment, offset.
const SHIRTS: Array[Color] = [Color("b23a2a"), Color("2f5d86"), Color("d3a233"), Color("4b7a4a")]


static func build(world: Node3D) -> void:
	for prop: String in ALONG:
		_put(world, prop, ALONG[prop].map(func(p: Vector3) -> Transform3D: return _beside(world, p, true)))
	for prop: String in FREE:
		_put(world, prop, FREE[prop].map(func(p: Vector3) -> Transform3D: return _beside(world, p, false)))
	world._place("jetty", [_afloat(Vector3(317, 329, 48), 0.0)])
	world._place("boat", WRECKS.map(func(p: Vector3) -> Transform3D: return _afloat(p, 0.0) * Transform3D(Basis(Vector3.BACK, 0.35).scaled(Vector3.ONE * 1.5), Vector3.DOWN * 0.3)))
	world._place("trunk", DRIFTWOOD.map(func(p: Vector3) -> Transform3D: return _afloat(p, -0.4)))
	_put(world, "arch", [_across_trail(world, 24), _across_trail(world, 61)])
	var sawdust: Transform3D = _beside(world, Vector3(22, -15.8, 60), false)
	_put(world, "heap", [sawdust.scaled_local(Vector3.ONE * 0.5)], { "gravel": Color("b08d58") })
	_build_fences(world)
	_build_crowd(world)
	# Men at the saw line, on the floor of the hall.
	var hall := Transform3D(Basis(Vector3.UP, -atan2(15.0, 53.0)), Vector3(164.5, world.track.terrain(164.5, 358.5) + 0.3, 358.5))
	world._place("sawyer", [Vector3(-3, 0, 5.9), Vector3(4, 0, 1.6), Vector3(12.5, 0, 5.9), Vector3(-12, 0, 5.9), Vector3(21, 0, 2.6)].map(
		func(at: Vector3) -> Transform3D: return hall * Transform3D(Basis(Vector3.UP, 0.0 if at.z < 3.0 else PI).scaled(Vector3.ONE * 1.25), at)))


static func _beside(world: Node3D, p: Vector3, along: bool) -> Transform3D:
	var at: Vector3 = world._side(int(p.x), p.y, 0.0)
	at.y = world.track.terrain(at.x, at.z) - 0.08
	return Transform3D(Basis(Vector3.UP, deg_to_rad(p.z) - (world.track.direction(int(p.x)) if along else 0.0)), at)


static func _afloat(p: Vector3, height: float) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, deg_to_rad(p.z)), Vector3(p.x, height, p.y))


static func _across_trail(world: Node3D, i: int) -> Transform3D:
	var at: Vector3 = world.track.path[i] # x, z, height.
	var on: Vector3 = world.track.path[i + 1] - at
	return Transform3D(Basis(Vector3.UP, atan2(on.x, on.y)), Vector3(at.x, world.track.terrain(at.x, at.y) - 0.1, at.y))


## Places a prop and keeps the scattered trees off it, further off the big ones.
static func _put(world: Node3D, prop: String, spots: Array, paint := {}) -> void:
	for spot: Transform3D in spots:
		for d: Vector2 in [Vector2.ZERO, Vector2(4, 0), Vector2(-4, 0), Vector2(0, 4), Vector2(0, -4)] if world.SOLID.has(prop) else [Vector2.ZERO]:
			world.taken.append(Vector2(spot.origin.x, spot.origin.z) + d)
	world._place(prop, spots, paint)


## Two segments a piece, stretched to meet the next one.
static func _build_fences(world: Node3D) -> void:
	var pieces: Array = []
	for run in FENCES:
		for i in range(int(run.x), int(run.y), 2):
			var a: Vector3 = _beside(world, Vector3(i, run.z, 0), true).origin
			var b: Vector3 = _beside(world, Vector3(i + 2, run.z, 0), true).origin
			pieces.append(Transform3D(Basis((b - a) / 4.0, Vector3.UP * 1.15, (b - a).cross(Vector3.UP).normalized()), (a + b) / 2.0))
	world._place("fence", pieces)


## Spectators on the grandstand and behind the bales, in shirts of several colours.
static func _build_crowd(world: Node3D) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var people: Array = []
	var stand := _beside(world, ALONG.grandstand[0], true)
	for row in 4:
		for seat in 9:
			if rng.randf() < 0.8:
				people.append(stand * Transform3D(Basis(Vector3.UP, rng.randf_range(-0.4, 0.4)), Vector3(-4.6 + seat * 1.15, 1.08 + row * 0.75, 1.9 - row * 1.4)))
	for i in [2, 3, 4, 5, 6, 8, 9, 11, 12, 13, 646, 647]:
		people.append(_beside(world, Vector3(i, -15.2 - rng.randf(), rng.randf_range(-20, 20)), true))
	for i in [641, 642, 644, 645, 3, 4, 6, 7, 10, 12, 13, 18, 19, 21, 23, 25]:
		people.append(_beside(world, Vector3(i, 15.4 + rng.randf(), 180 + rng.randf_range(-20, 20)), true))
	for n in SHIRTS.size():
		var some := range(n, people.size(), SHIRTS.size()).map(func(k: int) -> Transform3D: return people[k] * Transform3D(Basis.from_scale(Vector3.ONE * 1.2), Vector3.ZERO))
		world._place("person", some, { "shirt": SHIRTS[n] })
