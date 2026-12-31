## The meadow farm, the dam with its lake, and the village. The houses are in Track.HOUSES.

## Along the road: segment, metres from its edge (negative on the left of the driving
## direction), turn in degrees. At 0 the front looks at the road.
const BESIDE := {
	"villagers": [
		Vector3(379, 4.2, 0), Vector3(381, 4.6, 8), # Watching the jump from the crane.
		Vector3(446.2, 3.6, 0), Vector3(475, 3.6, 0), Vector3(480.7, 3.5, 5), Vector3(484.6, 3.5, 0),
		Vector3(486.5, 4.1, 180), Vector3(488.4, 3.4, 6), Vector3(511.6, 4.8, 0), Vector3(529.6, 3.7, 0), Vector3(541.5, 3.9, 0), Vector3(543.4, 3.9, 180), Vector3(545.2, 3.9, 0),
		Vector3(448, -3.6, 0), Vector3(459.2, -3.6, 0), Vector3(476, -3.6, 0), Vector3(483.4, -7, 0), Vector3(485.2, -7, 180), Vector3(496.4, -3.6, 0), Vector3(522.5, -3.7, 0), Vector3(543.6, -3.9, 0), Vector3(431.2, -4.1, 200),
	],
	"lantern": [
		Vector3(402, 2.0, 0), Vector3(406, 2.0, 0), Vector3(411, 2.0, 0), Vector3(419, 2.0, 0), Vector3(424, 2.0, 0), # Dam.
		Vector3(440, 1.0, 0), Vector3(451.2, 1.0, 0), Vector3(459.6, 1.0, 0), Vector3(469.2, 1.0, 0), Vector3(478, 1.0, 0), Vector3(492.6, 1.0, 0),
		Vector3(503, 1.0, 0), Vector3(511, 1.0, 0), Vector3(517, 1.0, 0), Vector3(525, 1.0, 0), Vector3(535, 1.0, 0),
		Vector3(442, -1.0, 0), Vector3(465, -1.0, 0), Vector3(487.5, -1.0, 0), Vector3(508, -1.0, 0), Vector3(530, -1.0, 0), Vector3(540, -1.0, 0),
	],
	"table": [Vector3(476.4, 4.2, 0), Vector3(477.9, 3.9, 40), Vector3(479.4, 4.4, 15), Vector3(480.8, 5.8, 60), Vector3(503.2, 4.6, 0), Vector3(507, 3.6, 30), Vector3(487.2, -4.2, 20), Vector3(491.2, -4.4, 0), Vector3(430.6, -7, 10), Vector3(432.6, -6, 50)],
	"fountain": [Vector3(482.8, 6.4, 0)],
	"stall": [Vector3(487.6, 5.6, -8), Vector3(489.4, 6.2, 6)],
	"bench": [Vector3(484.9, 6.6, 0), Vector3(455, 2.2, 0), Vector3(465, 2.4, 0), Vector3(521, 2.4, 0), Vector3(453.6, -2.4, 0), Vector3(514.2, -2.4, 0), Vector3(470.6, -2.4, 0)],
	"handcart": [Vector3(451.4, 3.0, 15), Vector3(491.4, 3.6, -20), Vector3(507.4, 2.4, 10), Vector3(498.7, 3.4, 20), Vector3(464.8, -3.6, 25), Vector3(524.6, -3.2, -15)],
	"bikes": [Vector3(447.5, 2.6, 0), Vector3(473, 2.4, 0), Vector3(503.8, 2.2, 0), Vector3(516.8, 2.6, 0), Vector3(491, -2.4, 180)],
	"crates": [Vector3(450.8, 5.4, 0), Vector3(468.6, 6.2, 10), Vector3(489.0, 3.4, 0), Vector3(530.2, 5.6, 0), Vector3(453.2, -4.8, 0), Vector3(496, -4.0, 20), Vector3(388.6, 9, 0), Vector3(429.6, 4.4, 20)],
	"woodpile": [Vector3(440.4, 5.4, 0), Vector3(459.4, 6.4, 0), Vector3(498.8, 9, 0), Vector3(534.6, 4.0, 0), Vector3(448.6, -7, 180), Vector3(491.8, -7, 160), Vector3(502.6, -5.4, 180), Vector3(536.8, -4.4, 180), Vector3(399.3, -8, 170)],
	"garden": [Vector3(455.2, 7, 0), Vector3(511.8, 7.4, 0), Vector3(441, -5.6, 0), Vector3(459.4, -7, 0), Vector3(476, -7, 0), Vector3(481.6, -9, 0), Vector3(522.4, -7, 0), Vector3(382.4, 9, 12), Vector3(394.2, -7, 0)],
	"laundry": [Vector3(465, 8, 10), Vector3(474.4, 8, 0), Vector3(521.2, 8, 0), Vector3(465, -7, -20), Vector3(496.6, -6, 0), Vector3(537, -5, 10), Vector3(382, 15, 20)],
	"well": [Vector3(441, 9, 0), Vector3(499.3, 7, 0), Vector3(514.4, -6, 0), Vector3(388.4, 13, 0)],
	"van": [Vector3(447, 6.6, 70), Vector3(474.6, 5.4, 80), Vector3(525, 4.6, 95), Vector3(485, -11, 90), Vector3(428.6, -6.4, 70)],
	"valve": [Vector3(404, -3.4, 180), Vector3(408.5, -3.4, 180), Vector3(421, -3.2, 180), Vector3(403.6, 4.4, 0), Vector3(421.6, 4.2, 0)],
	"angler": [Vector3(400.4, 6, 170), Vector3(405, 6, 190), Vector3(420.2, 6, 175)],
	"reeds": [
		Vector3(398, 16, 30), Vector3(399, 14, 90), Vector3(400, 12.4, 200), Vector3(401.4, 9.6, 60), Vector3(402, 10.2, 140), Vector3(404.6, 9.8, 0),
		Vector3(411.2, 9.6, 80), Vector3(418.8, 9.7, 10), Vector3(419.5, 10, 120), Vector3(422.6, 9.6, 50), Vector3(423.3, 10, 220), Vector3(429.4, 12.5, 0), Vector3(431, 15, 100),
	],
	"boat": [Vector3(394.4, 6.4, 75), Vector3(395.6, 7.4, 100)], # Pulled up on the grass.
	"cow": [
		Vector3(383.6, -7, 0), Vector3(386, -9.4, 130), Vector3(388, -6.4, -30), Vector3(390.4, -10, 80), Vector3(393.6, 7, 15), Vector3(395, 9.5, 190),
	],
	"hay": [Vector3(383.4, 5.4, -10), Vector3(385, -6.6, 15), Vector3(391.8, -6.8, 10), Vector3(540.4, -4.4, 0)],
	"tractor": [Vector3(388, 5.2, 10)],
	"trailer": [Vector3(389.9, 4.6, 2)],
	"crops": [Vector3(396.6, 9.4, 0)],
	"scarecrow": [Vector3(396.4, 7.2, 10)],
	"bush": [Vector3(436, 3.6, 0), Vector3(446, 9, 40), Vector3(494.6, 9, 0), Vector3(517, 6, 90), Vector3(440, -9, 0), Vector3(470.8, -6, 60), Vector3(519.6, -4.6, 0), Vector3(393, 5, 0), Vector3(426, -5, 0)],
	"tree": [Vector3(481.9, 10.2, 0), Vector3(487.6, 10.4, 60)],
}
## Panels in a row along the road: length of one, then first and last segment and metres from the edge.
const ROWS := {
	"guard": [3.0, [445, 446, 2.4], [474, 475, 2.4], [480, 481, 2.3], [484, 488, 2.3], [510, 512, 3.6], [529, 530, 2.5], [541, 545, 2.6],
		[447, 448, -2.4], [458, 460, -2.4], [475, 476, -2.4], [483, 485, -5.8], [495, 496, -2.4], [521, 523, -2.5]],
	"fence": [4.0, [393, 398, 4.2], [383, 393, -4.2]],
	"railing": [3.0, [402, 428, 1.0], [402, 428, -1.0]],
}
## Lines of flags over the street, at these segments.
const BUNTING: Array[int] = [447, 458, 474, 481, 489, 499, 512, 529, 541]
## On the lake: x, z, turn.
const AFLOAT := {
	"boat": [Vector3(349, 95.4, 80), Vector3(355.5, 89.4, 100), Vector3(383, 94, 65), Vector3(341.5, 96, 20)],
	"buoy": [Vector3(364, 93, 0), Vector3(374, 91.5, 0), Vector3(391, 94.5, 0), Vector3(400, 92, 0)],
	"boardwalk": [Vector3(349, 92, 90)],
	"boathouse": [Vector3(336, 91.5, 78)],
}


static func build(world: Node3D) -> void:
	for prop: String in BESIDE:
		var spots: Array = BESIDE[prop].map(func(p: Vector3) -> Transform3D: return _beside(world, p))
		for spot: Transform3D in spots:
			world.taken.append(Vector2(spot.origin.x, spot.origin.z))
		world._place(prop, spots, { "leaf": Color("80693c") } if prop == "tree" else {})
	for prop: String in ROWS:
		var panels: Array = []
		for row: Array in ROWS[prop].slice(1):
			for i in range(row[0], row[1] + 1):
				var a := _beside(world, Vector3(i, row[2], 0)).origin
				var b := _beside(world, Vector3(i + 1, row[2], 0)).origin
				var along: Vector3 = (b - a) / ROWS[prop][0]
				panels.append(Transform3D(Basis(along, Vector3.UP, along.cross(Vector3.UP).normalized()), (a + b) / 2.0))
		world._place(prop, panels)
	world._place("bunting", BUNTING.map(func(i: int) -> Transform3D:
		return Transform3D(_beside(world, Vector3(i, 1, 0)).basis.rotated(Vector3.UP, PI / 2.0), world._side(i, 0.0, world.track.heights[i]))))
	for prop: String in AFLOAT:
		world._place(prop, AFLOAT[prop].map(func(p: Vector3) -> Transform3D:
			return Transform3D(Basis(Vector3.UP, deg_to_rad(p.z)), Vector3(p.x, Track.LAKE_LEVEL - 0.15, p.y))))
	world._place("angler", [Transform3D(Basis(Vector3.UP, 2.6), Vector3(383, Track.LAKE_LEVEL + 0.5, 94))])
	# Built into the dam, level with its road.
	for part: Array in [["intake", Vector3(408, 5.6, 0)], ["sluice", Vector3(415, 5.4, 0)], ["spillway", Vector3(415, -4.2, 180)]]:
		var spot := _beside(world, part[1])
		spot.origin.y = world.track.heights[int(part[1].x)]
		world._place(part[0], [spot])
	# Paving: the church square, and a footpath on both sides of the street.
	_pave(world, 476, 492, 4.1, 4.1)
	_pave(world, 436, 476, 0.7, 0.7)
	_pave(world, 492, 540, 0.7, 0.7)
	_pave(world, 436, 540, -0.7, 0.7)


## Where a row of BESIDE puts its prop.
static func _beside(world: Node3D, p: Vector3) -> Transform3D:
	var i := int(p.x)
	var offset: float = p.y + signf(p.y) * world.track.halves[i]
	var at: Vector3 = world._side(i, offset, 0.0).lerp(world._side(i + 1, offset, 0.0), p.x - i)
	at.y = world.track.ground(at.x, at.z) - 0.05
	var front: Vector3 = (world._side(i, 0.0, 0.0) - world._side(i, offset, 0.0)).normalized()
	return Transform3D(Basis(Vector3.UP.cross(front), Vector3.UP, front).rotated(Vector3.UP, deg_to_rad(p.z)), at)


static func _pave(world: Node3D, from: int, to: int, offset: float, half: float) -> void:
	var middle := PackedVector2Array()
	var halves := PackedFloat64Array()
	for i in range(from, to + 1):
		var at: Vector3 = world._side(i, offset + signf(offset) * world.track.halves[i], 0.0)
		middle.append(Vector2(at.x, at.z))
		halves.append(half)
	world._add_mesh(world._way(middle, halves, 0.14), world._matte(Color("7d786c")))
