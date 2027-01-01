class_name DesertTrack
extends Track
## Rattlesnake Rim, in the red desert: out of a small town, round a gorge, up through a slot canyon to an oil field, along the rim,
## then a jump over the slot canyon and past a salt lake. Design: docs/design/desert.md.
## It has the measures of the valley.

const HIGHWAY: Array[Vector4] = [
	Vector4(212, 366, 6, 19),
	Vector4(246, 374, 6, 18),
	Vector4(272, 398, 6.1, 17),
	Vector4(306, 415, 6.4, 17),
	Vector4(346, 412, 7, 17),
	Vector4(378, 390, 7.6, 17),
	Vector4(412, 380, 8, 16),
	Vector4(450, 396, 8.6, 16),
	Vector4(494, 412, 9, 17),
	Vector4(533, 408, 10, 18),
	Vector4(562, 388, 11, 18),
	Vector4(578, 354, 12, 18),
	Vector4(573, 318, 12.5, 18),
	Vector4(548, 300, 12.5, 17),
	Vector4(523, 310, 12, 16),
	Vector4(509, 340, 11.5, 16),
	Vector4(484, 360, 11, 18),
	Vector4(452, 348, 10.5, 19),
	Vector4(438, 316, 10, 18),
	Vector4(410, 299, 9, 20),
	Vector4(376, 298, 7.5, 20),
	Vector4(348, 283, 6, 20),
	Vector4(330, 254, 5, 18),
	Vector4(326, 220, 5, 16),
	Vector4(325, 188, 5, 16),
	Vector4(323, 164, 5, 16),
	Vector4(312, 144, 7, 16),
	Vector4(293, 134, 9, 16),
	Vector4(268, 146, 11.6, 17),
	Vector4(246, 154, 14.3, 20),
	Vector4(223, 136, 17.1, 22),
	Vector4(215, 104, 20.7, 20),
	Vector4(230, 76, 23.8, 17),
	Vector4(258, 64, 26, 17),
	Vector4(288, 68, 27.4, 16),
	Vector4(312, 94, 28, 16),
	Vector4(350, 112, 28, 16),
	Vector4(388, 96, 28, 16),
	Vector4(414, 64, 28, 16),
	Vector4(452, 50, 28, 17),
	Vector4(488, 66, 28, 16),
	Vector4(514, 92, 28, 16),
	Vector4(542, 90, 28, 17),
	Vector4(569, 66, 27.5, 18),
	Vector4(597, 82, 27, 18),
	Vector4(597, 117, 25.5, 21),
	Vector4(577, 143, 24, 22),
	Vector4(542, 155, 22.5, 20),
	Vector4(511, 172, 20.5, 16),
	Vector4(478, 192, 18.2, 16),
	Vector4(440, 186, 15.8, 16),
	Vector4(404, 170, 14, 17),
	Vector4(370, 176, 13.8, 17),
	Vector4(342, 187, 17.6, 18),
	Vector4(325, 189, 19, 18),
	Vector4(302, 191, 11.4, 19),
	Vector4(266, 194, 11.2, 18),
	Vector4(228, 204, 10.6, 17),
	Vector4(192, 210, 10, 16),
	Vector4(154, 196, 9, 16),
	Vector4(116, 180, 8, 17),
	Vector4(80, 186, 7, 18),
	Vector4(61, 214, 6, 18),
	Vector4(72, 248, 5, 17),
	Vector4(104, 270, 4.6, 17),
	Vector4(122, 300, 4.4, 17),
	Vector4(108, 332, 4.3, 17),
	Vector4(76, 350, 4.2, 18),
	Vector4(60, 382, 4.4, 18),
	Vector4(82, 412, 4.8, 18),
	Vector4(118, 414, 5.1, 18),
	Vector4(146, 392, 5.5, 18),
	Vector4(176, 370, 5.9, 19),
]
## Straight over the salt, shorter but slower: x, z, height.
const SALT_TRAIL: Array[Vector3] = [Vector3(62, 216, 6), Vector3(61, 250, 4.4), Vector3(59, 290, 4), Vector3(59, 335, 4), Vector3(60, 378, 4.4)]
const TRAIL_WIDTH := 16.0
const LAKE: Array[Vector2] = [Vector2(62, 270), Vector2(56, 325)]
const LAKE_REACH := 36.0
const SALT := 4.0 ## Its height.
const SHELVES: Array[Vector4] = [Vector4(212, 166, 30, 22), Vector4(600, 158, 38, 24.5)] ## Outside two bends, so that a wide slide does not end on the road below: a wall, and open rock: x, z, radius, height.
const LAKE_ROCK := Vector3(91, 301, 9)
const LEAP := Vector2(325, 189)
const LEAP_HALF := 15.0
## The pipeline over the gorge joins the road at both ends.
const PIPE_FROM := Vector3(556, 12.4, 303)
const PIPE_TO := Vector3(425, 9.1, 303)
const PIPE_WIDTH := 10.0
const PIPE_OPEN := Vector2(40, 102) ## Metres from PIPE_FROM between which the pipe is above the ground. A dirt track leads to it on both sides.
## The canyon that the road drives through, and the deep ones beside it, from which there is no way out: middle lines.
const CANYON: Array[Vector2] = [Vector2(640, 318), Vector2(594, 318), Vector2(530, 306), Vector2(470, 310), Vector2(412, 292), Vector2(350, 288), Vector2(327, 250), Vector2(326, 150)]
const GORGE: Array[Vector2] = [Vector2(470, 304), Vector2(500, 300), Vector2(484, 326)]
const CHASM: Array[Vector2] = [Vector2(372, 143), Vector2(414, 138), Vector2(446, 124), Vector2(482, 130), Vector2(524, 125)]
const DEEP := -14.0 ## Their floor.
const FALL := 7.0 ## Height: a car below it in the chasm is lost, and in the gorge 3 m lower.

## A wall of rock between the road out of town and the road round the gorge, so that nobody looks for a way through.
const RIDGE: Array[Vector2] = [Vector2(262, 300), Vector2(322, 354), Vector2(370, 350), Vector2(405, 353), Vector2(425, 363), Vector2(446, 375), Vector2(460, 381), Vector2(474, 386), Vector2(490, 388), Vector2(505, 383), Vector2(523, 367), Vector2(537, 350), Vector2(549, 328)]
const BUTTES: Array[Vector3] = [Vector3(256, 288, 32), Vector3(322, 358, 24), Vector3(178, 292, 24), Vector3(118, 92, 30), Vector3(70, 130, 20), Vector3(590, 232, 26), Vector3(470, 238, 22)] ## x, z, radius.


func _route() -> Array[Vector4]:
	return HIGHWAY


func _trail() -> Array[Vector3]:
	return SALT_TRAIL


func _trail_width() -> float:
	return TRAIL_WIDTH


func _shortcut_gates() -> Array[int]:
	return []


## Before both shortcuts and behind the jump.
func _key_points() -> Array[Vector2]:
	return [Vector2(600, 340), Vector2(326, 235), Vector2(408, 78), Vector2(192, 210), Vector2(64, 205)]


func _crossing() -> Vector2:
	return LEAP


func _shape_ground() -> void:
	super()
	var along := PIPE_TO - PIPE_FROM
	var ahead := Vector2(along.x, along.z).normalized()
	for k in ground_points.size():
		var at := BOUNDS.position + Vector2(k % columns, floori(float(k) / columns)) * CELL
		# The dirt tracks are as high as the pipe.
		var from := at - Vector2(PIPE_FROM.x, PIPE_FROM.z)
		var distance := from.dot(ahead)
		var near := 0
		for i in count if at.distance_to(LEAP) < LEAP_HALF + 12.0 or distance > 16.0 and distance < 118.0 and absf(from.cross(ahead)) < 12.0 else 0:
			if heights[i] > 7.0 and at.distance_squared_to(Vector2(xs[i], zs[i])) < at.distance_squared_to(Vector2(xs[near], zs[near])):
				near = i
		var beside := at.distance_to(Vector2(xs[near], zs[near])) - halves[near]
		if beside > 1.0 and absf(from.cross(ahead)) < PIPE_WIDTH / 2.0 + CELL and distance > 16.0 and distance < 118.0 and not (distance > PIPE_OPEN.x + CELL and distance < PIPE_OPEN.y - CELL):
			ground_points[k] = PIPE_FROM.y + along.y * distance / Vector2(along.x, along.z).length() - 0.1
		# Nothing sticks out of the road where it breaks off.
		while is_over_river(near) and at.x < LEAP.x: # The side where cars land.
			near += 1
		if at.distance_to(LEAP) < LEAP_HALF + 12.0 and heights[near] > 10.0 and not is_over_river(near) and beside < CELL:
			ground_points[k] = minf(ground_points[k], heights[near])


## The desert before anyone built a road.
func _wild_ground(x: float, z: float) -> float:
	var rough := noise.get_noise_2d(x * 2.0, z * 2.0) * 9.0
	var fine := noise.get_noise_2d(x * 4.0, z * 4.0) * 5.0
	# Three plateaus, each a cliff above the last; the western end falls to the salt.
	var height := 6.5 + noise.get_noise_2d(x, z) * 2.0
	var east := smoothstep(150.0, 200.0, x + rough)
	height += 3.5 * smoothstep(330.0, 420.0, x + rough)
	height = maxf(height, lerpf(height, lerpf(11.0, 19.0, smoothstep(330.0, 420.0, x)), _step(262.0 - z + rough) * east))
	height = maxf(height, lerpf(height, 27.5, _step(138.0 - z + rough * 0.6) * smoothstep(120.0, 150.0, x + rough)))
	# The canyon cuts through them, in steps.
	var canyon := _from_line(Vector2(x, z), CANYON) + rough * 0.5
	var floor_height := lerpf(5.0, 11.0, smoothstep(350.0, 520.0, x))
	height = lerpf(minf(floor_height, height), height, 0.35 * smoothstep(13.0, 16.0, canyon) + 0.35 * smoothstep(21.0, 24.0, canyon) + 0.3 * smoothstep(29.0, 32.0, canyon))
	for line: Array[Vector2] in [GORGE, CHASM]: # Four ledges on the way down.
		var deep := _from_line(Vector2(x, z), line) + fine * 0.5
		height = lerpf(DEEP, height, 0.25 * (smoothstep(5.0, 6.5, deep) + smoothstep(9.0, 10.5, deep) + smoothstep(13.0, 14.5, deep) + smoothstep(17.0, 18.5, deep)))
	height = lerpf(SALT, height, smoothstep(0.0, 12.0, from_lake(x, z)))
	for rock: Vector3 in BUTTES + [LAKE_ROCK]:
		var from := Vector2(x - rock.x, z - rock.y).length() + fine * 1.3
		height += 8.0 * smoothstep(rock.z, rock.z - 4.0, from) + 9.0 * smoothstep(rock.z - 7.0, rock.z - 11.0, from)
	var ridge := _from_line(Vector2(x, z), RIDGE) + fine * 0.4
	height += 5.0 * smoothstep(5.5, 4.0, ridge) + 4.0 * smoothstep(3.0, 1.5, ridge)
	for shelf in SHELVES:
		height = lerpf(height, shelf.w, smoothstep(shelf.z, shelf.z - 4.0, Vector2(x - shelf.x, z - shelf.y).length() + fine * 0.5))
	var to_edge := minf(minf(x - BOUNDS.position.x, BOUNDS.end.x - x), minf(z - BOUNDS.position.y, BOUNDS.end.y - z))
	return height + 13.0 * smoothstep(20.0, 9.0, to_edge + noise.get_noise_2d(x * 4.0, z * 4.0) * 6.0)


## Up a wall in three steps: 0 before it, 1 on top.
static func _step(into: float) -> float:
	return 0.35 * smoothstep(-2.0, 1.0, into) + 0.35 * smoothstep(7.0, 10.0, into) + 0.3 * smoothstep(16.0, 19.0, into)


static func _from_line(at: Vector2, line: Array[Vector2]) -> float:
	var best := INF
	for n in line.size() - 1:
		best = minf(best, at.distance_to(Geometry2D.get_closest_point_to_segment(at, line[n], line[n + 1])))
	return best


## Metres outside the uneven shore of the salt lake, negative on it.
func from_lake(x: float, z: float) -> float:
	return _from_line(Vector2(x, z), LAKE) - LAKE_REACH + noise.get_noise_2d(x * 2.0, z * 2.0) * 16.0


func is_rock(x: float, z: float) -> bool:
	return z < 215.0 and x > 150.0 or _from_line(Vector2(x, z), CANYON) < 45.0 or _from_line(Vector2(x, z), RIDGE) < 32.0


func is_over_river(i: int) -> bool:
	return heights[i] > 10.0 and Vector2(xs[i], zs[i]).distance_to(LEAP) < LEAP_HALF


func is_viaduct(_i: int, _reach := 0.0) -> bool:
	return false


func _build_bridge_and_dam() -> void:
	add_deck(PIPE_FROM, PIPE_TO, PIPE_WIDTH, 2.0, "pipeline")


func _build_places() -> void:
	pass


## Outside the world, down in a deep canyon, or short of the other side of the slot canyon: cars below are lower than that.
func is_lost(x: float, z: float, height: float) -> bool:
	var at := Vector2(x, z)
	return not BOUNDS.has_point(at) or height < FALL - 3.0 and _from_line(at, GORGE) < 22.0 or height < FALL and _from_line(at, CHASM) < 22.0 \
		or height > 5.5 and height < 9.0 and at.distance_to(LEAP) < LEAP_HALF


func is_landing(_x: float, _z: float) -> bool:
	return false
