extends RefCounted
## The town on the old highway: start, main street and the signs along the road.

const Village := preload("res://sandbox/places/village.gd")

## Along the road, as in village.gd: segment, metres from its edge (negative on the left), turn in degrees.
const BESIDE := {
	# Main street, all on its north side: the camera looks at the fronts.
	"diner": [Vector3(7, -12.5, 0)], "dinersign": [Vector3(12.2, -6.5, 12)], "watertower": [Vector3(847, -15, 0)],
	"motel": [Vector3(21, -13.5, 0)], "motelsign": [Vector3(27.6, -3.6, 20)], "pool": [Vector3(31, -9.5, 0)],
	# Between the station and the water tower an unmarked way leads from the lake to the finish.
	"station": [Vector3(839, -11, 0)], "garage": [Vector3(835, -24, 25)],
	"kiosk": [Vector3(3, -6, 0), Vector3(74, -5, -10), Vector3(466, -5, 10)],
	"parasol": [Vector3(4.2, -9, 0), Vector3(10.2, -6.6, 0), Vector3(30.3, -4, 0), Vector3(72.3, -5, 0), Vector3(463, -6, 0), Vector3(117, -5, 0)],
	"bleachers": [Vector3(24, 6, 0), Vector3(842, 6, 0)],
	# Homes.
	"adobe": [Vector3(64, -14, -15), Vector3(70, -13, 10), Vector3(111, -11, 0), Vector3(124, -12, -10), Vector3(816, -14, 40)],
	"caravan": [Vector3(58.5, -8, 20), Vector3(458, -8, 10), Vector3(116, -8, 50), Vector3(129, -8, 25)],
	# Signs of the highway.
	"billboard": [Vector3(44, -7, 10), Vector3(646, 8, -10)], "arrowsign": [Vector3(50, -4, 20), Vector3(782, -5, 60)],
	"snake": [Vector3(450, 10, 0)], "lookout": [Vector3(471, 7.5, 0)],
	"ghoststation": [Vector3(679, 11, 0)],
	"laundry": [Vector3(118, -13, 15)],
}
## Parked, in the paint of their body.
const CARS := {
	"oldcar": {
		Color("78453a"): [Vector3(19, -5, -35), Vector3(461, -5, 80)], Color("6f8580"): [Vector3(23, -5.2, -35), Vector3(836.6, -6, 80)],
		Color("8f8468"): [Vector3(848, -8, 60), Vector3(36, 5, 100), Vector3(468.5, -5, 75)], Color("9c9482"): [Vector3(16.6, -5, -35), Vector3(121, -4, 100)],
	},
	"oldpickup": {
		Color("5f7471"): [Vector3(25, -5, -30), Vector3(67, -4, 80), Vector3(474, 4, 90)], Color("7b5a42"): [Vector3(834.4, -4.5, 60), Vector3(77, -5, 110), Vector3(786, 3.6, 75), Vector3(107, -4.5, 80), Vector3(127, -5, 85)],
	},
}
## Left behind by their owners: rust, half sunk in the sand.
const WRECKS := { "oldcar": [Vector3(652, -5, 70), Vector3(690, 8, 130), Vector3(686, -4.5, 35)], "oldpickup": [Vector3(673, 4, 105), Vector3(92, 7, 40)] }
const RUST := { "paint": Color("6b4936"), "roof": Color("735341"), "chrome": Color("5f5348"), "white": Color("54483d"), "lamp": Color("4a423a"), "glass": Color("35322f") }
const POLES: Array[float] = [3, 11, 19, 27.5, 37, 46, 54.5, 63.5, 72]
## Groups of people: segment, metres from the edge, how many.
const CROWD: Array[Vector3] = [
	Vector3(9, -3, 6), Vector3(14, -2.5, 5), Vector3(5.3, 2.4, 5), Vector3(7.6, 2.4, 7), Vector3(12, 2.6, 6), Vector3(17, 2.6, 4),
	Vector3(73, -3, 4), Vector3(784, 2.4, 3), Vector3(30, -3, 4), Vector3(837, 3, 5), Vector3(847, 3, 6), Vector3(840, -2, 5), Vector3(832.5, -3, 3),
	Vector3(471, 4, 4), Vector3(464, -3.4, 7), Vector3(456, -2.6, 4), Vector3(118, -4, 3), Vector3(125, -4.5, 5),
]


static func build(world: Node3D) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	Village._pave(world, 0, 14, -2.6, 2.6)
	Village._pave(world, 15, 30, -4.0, 4.0)
	Village._pave(world, 834, 846, -4.5, 4.5)
	var start := Village._beside(world, Vector3(0.6, -1, 0))
	world._put("startarch", [start * Transform3D(Basis(), Vector3.BACK * (world.track.halves[0] + 1.0))])
	for prop: String in BESIDE:
		world._put(prop, _spots(world, BESIDE[prop]))
	for prop: String in CARS:
		for color: Color in CARS[prop]:
			world._put(prop, _spots(world, CARS[prop][color]), { "paint": color })
		world._put(prop, _spots(world, WRECKS[prop]).map(func(spot: Transform3D) -> Transform3D:
			return spot * Transform3D(Basis(Vector3.BACK, rng.randf_range(-0.14, 0.14)) * Basis(Vector3.RIGHT, 0.06), Vector3(0, -0.34, 0))), RUST)
	world._put("billboard", _spots(world, [Vector3(746, -8, -15)]), { "sky": Color("7f9a98"), "sun": Color("c9c0a4"), "far": Color("6d5a4c") })
	_build_line(world, rng)
	var people: Array = []
	for stand: Transform3D in _spots(world, BESIDE.bleachers):
		people.append_array(world._seated(stand, rng).filter(func(_seat: Transform3D) -> bool: return rng.randf() < 0.65))
	for group in CROWD:
		for n in int(group.z):
			var spot := Vector3(group.x + rng.randf_range(-1.3, 1.3), group.y + signf(group.y) * rng.randf_range(-0.4, 2.8), rng.randf_range(-40, 40))
			people.append(Village._beside(world, Vector3(maxf(spot.x, 0.0), spot.y, spot.z)))
	world._place_people(people)


static func _spots(world: Node3D, places: Array) -> Array:
	return places.map(func(p: Vector3) -> Transform3D: return Village._beside(world, p))


## Power poles along the highway, and the wires that hang between them.
static func _build_line(world: Node3D, rng: RandomNumberGenerator) -> void:
	const PIECES := 4
	var poles := POLES.map(func(i: float) -> Transform3D:
		return Village._beside(world, Vector3(i, 3.4, 0)) * Transform3D(Basis(Vector3.BACK, rng.randf_range(-0.05, 0.05)), Vector3.ZERO))
	world._put("pole", poles)
	var wires: Array = []
	for n in poles.size() - 1:
		for side: float in [-1.1, -0.5, 1.1]:
			var hook := Vector3(0.14, 8.15, side)
			var points := range(PIECES + 1).map(func(k: int) -> Vector3:
				var t := float(k) / PIECES
				return (poles[n] * hook).lerp(poles[n + 1] * hook, t) + Vector3.DOWN * 4.4 * t * (1.0 - t))
			for k in PIECES:
				var piece: Vector3 = points[k + 1] - points[k]
				wires.append(Transform3D(Basis.looking_at(piece) * Basis.from_scale(Vector3(0.05, 0.05, piece.length())), (points[k] + points[k + 1]) / 2.0))
	world._boxes(wires, Color("2b2826"))
