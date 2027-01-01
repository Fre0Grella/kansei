class_name DesertTrack
extends Track
## The red desert, a figure of eight: out of a small town and through a cutting, past an oil field,
## over a salt lake, then a jump across the cutting and up and down a mesa. Design: docs/design/desert.md.
## It has the measures of the valley.

const HIGHWAY: Array[Vector4] = [
	Vector4(552, 423, 6.0, 20), Vector4(511, 416, 5.7, 20), Vector4(478, 390, 5.4, 19), Vector4(455, 356, 5.2, 19),
	Vector4(429, 322, 4.7, 19), Vector4(397, 295, 4.2, 18), Vector4(365, 268, 3.7, 18), Vector4(335, 236, 3.5, 17),
	Vector4(309, 204, 3.7, 18), Vector4(278, 176, 4.1, 18), Vector4(241, 155, 4.7, 19), Vector4(210, 126, 5.3, 19),
	Vector4(185, 92, 5.9, 20), Vector4(152, 66, 6.5, 20), Vector4(110, 62, 6.2, 21), Vector4(73, 80, 5.9, 22),
	Vector4(51, 116, 5.7, 23), Vector4(48, 158, 5.3, 23), Vector4(62, 197, 4.7, 23), Vector4(91, 227, 4.3, 22),
	Vector4(119, 259, 4.1, 22), Vector4(125, 300, 4.0, 22), Vector4(104, 336, 4.1, 22), Vector4(78, 368, 4.2, 23),
	Vector4(86, 408, 4.4, 22), Vector4(125, 422, 4.6, 22), Vector4(166, 413, 5.1, 21), Vector4(202, 392, 5.9, 19),
	Vector4(242, 351, 7.0, 18), Vector4(270, 312, 10.4, 18), Vector4(296, 276, 13.6, 18), Vector4(323, 242, 18.2, 18),
	Vector4(345, 215, 12.2, 18), Vector4(369, 191, 12.0, 18), Vector4(407, 164, 15.5, 18), Vector4(431, 146, 18.0, 18),
	Vector4(458, 114, 21.5, 19), Vector4(485, 81, 24.9, 20), Vector4(522, 61, 28.1, 21), Vector4(563, 65, 28.7, 22),
	Vector4(596, 90, 28.7, 23), Vector4(613, 129, 28.2, 22), Vector4(607, 170, 27.1, 22), Vector4(581, 203, 25.3, 22),
	Vector4(544, 223, 23.4, 22), Vector4(509, 246, 21.6, 22), Vector4(494, 284, 19.7, 22), Vector4(515, 319, 17.3, 22),
	Vector4(555, 335, 14.8, 23), Vector4(587, 361, 11.4, 23), Vector4(587, 401, 8.5, 22),
]
## Straight over the salt, shorter but slower: x, z, height.
const SALT_TRAIL: Array[Vector3] = [Vector3(63, 198, 4.5), Vector3(70, 240, 4), Vector3(62, 290, 4), Vector3(62, 340, 4), Vector3(76, 390, 4.3)]
const TRAIL_WIDTH := 18.0
const LAKE: Array[Vector2] = [Vector2(66, 262), Vector2(64, 320)] ## Middle line,
const LAKE_REACH := 44.0 ## and its shore from there.
const SALT := 4.0 ## Its height.
const LAKE_ROCK := Vector3(96, 292, 11) ## x, z, radius.
const LEAP := Vector2(331, 232) ## Here the road jumps over the cutting, in which it runs itself.
const LEAP_HALF := 15.0
## The pipeline over the ravine joins the road at both ends.
const PIPE_FROM := Vector3(600, 26.3, 190)
const PIPE_TO := Vector3(572, 14.2, 336)
const PIPE_WIDTH := 7.0
const RAVINE: Array[Vector2] = [Vector2(640, 254), Vector2(560, 258), Vector2(556, 290), Vector2(640, 306)]
## The mesa falls in terraces, each with a stretch of road.
const TERRACES: Array[Vector3] = [Vector3(176, 28, 462), Vector3(226, 24, 452), Vector3(300, 19, 440), Vector3(362, 13, 470)] ## Lower edge (z), height, western end (x).
## Oil on the bends of the oil field, beside the usual line: segment, metres to the right, radius.
const SLICKS: Array[Vector3] = [Vector3(172, -6, 3.8), Vector3(196, 5.8, 3.6), Vector3(222, -6, 3.8)]
const BUTTES: Array[Vector3] = [Vector3(330, 88, 30), Vector3(330, 372, 30), Vector3(160, 200, 30)] ## x, z, radius.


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
	return [Vector2(75, 212), Vector2(433, 146), Vector2(606, 180)]


func _crossing() -> Vector2:
	return LEAP


## The desert before anyone built a road.
func _wild_ground(x: float, z: float) -> float:
	var height := 6.5 + noise.get_noise_2d(x, z) * 2.5
	var rough := noise.get_noise_2d(x * 2.0, z * 2.0) * 9.0
	# A ridge of rock that the cutting goes through.
	height = maxf(height, lerpf(height, 14.0, smoothstep(64.0, 40.0, Vector2(x, z).distance_to(LEAP) + rough)))
	for terrace in TERRACES:
		var into := minf(terrace.x + 2.0 - z, x - terrace.z) + rough * 0.6
		height = maxf(height, lerpf(height, terrace.y, 0.45 * smoothstep(-6.0, -2.0, into) + 0.55 * smoothstep(1.0, 5.0, into)))
	height = lerpf(12.0, height, smoothstep(9.0, 22.0, _from_line(Vector2(x, z), RAVINE) + rough * 0.5))
	height = lerpf(SALT, height, smoothstep(0.0, 12.0, from_lake(x, z)))
	for rock: Vector3 in BUTTES + [LAKE_ROCK]:
		var from := Vector2(x - rock.x, z - rock.y).length() + noise.get_noise_2d(x * 4.0, z * 4.0) * 7.0
		height += 8.0 * smoothstep(rock.z, rock.z - 4.0, from) + 9.0 * smoothstep(rock.z - 7.0, rock.z - 11.0, from)
	var to_edge := minf(minf(x - BOUNDS.position.x, BOUNDS.end.x - x), minf(z - BOUNDS.position.y, BOUNDS.end.y - z))
	return height + 13.0 * smoothstep(20.0, 9.0, to_edge + noise.get_noise_2d(x * 4.0, z * 4.0) * 6.0)


static func _from_line(at: Vector2, line: Array[Vector2]) -> float:
	var best := INF
	for n in line.size() - 1:
		best = minf(best, at.distance_to(Geometry2D.get_closest_point_to_segment(at, line[n], line[n + 1])))
	return best


## Metres outside the uneven shore of the salt lake, negative on it.
func from_lake(x: float, z: float) -> float:
	return _from_line(Vector2(x, z), LAKE) - LAKE_REACH + noise.get_noise_2d(x * 2.0, z * 2.0) * 16.0


func is_rock(x: float, z: float) -> bool:
	return x > 400.0 and z < 275.0 or Vector2(x, z).distance_to(LEAP) < 60.0


func is_over_river(i: int) -> bool:
	return heights[i] > 10.0 and Vector2(xs[i], zs[i]).distance_to(LEAP) < LEAP_HALF


func is_viaduct(_i: int, _reach := 0.0) -> bool:
	return false


func _build_bridge_and_dam() -> void:
	add_deck(PIPE_FROM, PIPE_TO, PIPE_WIDTH, 2.0, "pipeline")


func _build_places() -> void:
	pass


## Outside the world, down in the ravine, or short of the other side of the cutting: cars below are lower than that.
func is_lost(x: float, z: float, height: float) -> bool:
	return not BOUNDS.has_point(Vector2(x, z)) or height < 14.0 and _from_line(Vector2(x, z), RAVINE) < 14.0 or height > 5.5 and height < 9.0 and Vector2(x, z).distance_to(LEAP) < LEAP_HALF


func is_oil(x: float, z: float) -> bool:
	return SLICKS.any(func(s: Vector3) -> bool:
		var middle := _at(int(s.x), s.y, 0.0)
		return Vector2(x - middle.x, z - middle.z).length() < s.z)


func is_landing(_x: float, _z: float) -> bool:
	return false
