extends "res://sandbox/world.gd"
## Rattlesnake Rim, the red desert, as it looks. Each place has its own script. Design: docs/design/desert.md

## Two tones of each kind of ground, mixed by noise. Later kinds cover the earlier ones.
const GROUND := {
	"dust": [Color("78654f"), Color("83705a")], "sand": [Color("877660"), Color("8e7e66")], "scrub": [Color("645f4b"), Color("6e6753")],
	"clay": [Color("807463"), Color("897d6c")], "red": [Color("69513f"), Color("755b48")],
	"town": [Color("766754"), Color("80715d")], "oil": [Color("483e35"), Color("5b4d40")], "salt": [Color("88847a"), Color("929086")],
}
## Kinds of ground that belong to a place: x, z, radius of circles that join.
const AREAS: Dictionary[String, Array] = {
	"town": [Vector3(205, 350, 38), Vector3(265, 385, 26)], "oil": [Vector3(252, 104, 40), Vector3(190, 90, 26), Vector3(566, 110, 24)],
	"salt": [Vector3(60, 270, 32), Vector3(56, 325, 32)],
}
## Of bare rock, from below: muted reds and ochres with two pale bands.
const LAYERS: Array[Color] = [Color("775640"), Color("836349"), Color("6e4e3b"), Color("8f7c60"), Color("7b5941"), Color("876c52"), Color("6d4d3a"), Color("7f5e46")]
const ROAD_SAND := Color("7f6d57")

var pumps: Array[Node3D] = [] # Oil pumps at work: each holds its beam, its rods and its cranks.
var vultures: Array[Node3D] = [] # Middles of the circles they fly in.
var tumbleweeds: Array[Node3D] = []


func _map() -> Track:
	return DesertTrack.new()


func _init() -> void:
	for n in LAYERS.size():
		rock_layers[n] = Vector3(LAYERS[n].r, LAYERS[n].g, LAYERS[n].b)
	road_look = {
		"asphalt": Color("5b5854"), "paint": Color("9f9786"), "sand": Color(ROAD_SAND, 0.8),
		"dirt": Color("69584a"), "rut": Color("56483c"), "gravel": Color("75644f"),
	}


func build() -> void:
	_build_land(Color("7d776b"))
	built = 0.4
	preload("res://sandbox/places/oil_field.gd").build(self)
	preload("res://sandbox/places/desert_town.gd").build(self)
	built = 0.6
	preload("res://sandbox/places/desert_land.gd").build(self) # Last: plants keep off what the others placed.
	biomes.clear()


func _trail_half(i: int) -> float:
	return 7.0 + 0.5 * sin(i * 0.9) + 0.4 * sin(i * 2.3)


## Of the road at segment i: 0 asphalt, 1 the dirt of the oil field.
func _surface(i: int) -> float:
	return smoothstep(300.0, 310.0, i) * smoothstep(398.0, 388.0, i)


## The last metres before and after the jump are rock and sand.
func _is_bare(i: int) -> bool:
	return range(-3, 4).any(func(n: int) -> bool: return track.is_over_river(posmod(i + n, track.count)))


func _face_color(color: Color, _middle: Vector3, _normal: Vector3) -> Color:
	return color


func _biomes(at: Vector3) -> Dictionary:
	var bend := patches.get_noise_2d(at.x * 2.0, at.z * 2.0) * 30.0 + patches.get_noise_2d(at.x * 7.0, at.z * 7.0) * 9.0
	var red := maxf(smoothstep(9.0, 19.0, at.y + bend * 0.25), smoothstep(0.15, 0.6, _slope(at.x, at.z)))
	var scrub := smoothstep(-0.02, 0.2, patches.get_noise_2d(at.x, at.z + 1500.0))
	var sand := smoothstep(0.0, 0.25, patches.get_noise_2d(at.x * 1.5 + 700.0, at.z * 2.5))
	red *= 1.0 - 0.5 * sand
	var found := {
		"dust": 1.0, "sand": sand,
		"scrub": scrub * 0.8, "clay": smoothstep(0.18, 0.32, patches.get_noise_2d(at.x * 2.0 + 300.0, at.z * 2.0 + 300.0)) * (1.0 - red), "red": red,
	}
	for kind: String in AREAS:
		var outside := INF
		for circle: Vector3 in AREAS[kind]:
			outside = minf(outside, Vector2(at.x, at.z).distance_to(Vector2(circle.x, circle.y)) - circle.z)
		found[kind] = smoothstep(14.0, -14.0, outside + bend)
	found["plants"] = (0.22 + 0.78 * scrub) * (1.0 - found["salt"]) * (1.0 - 0.7 * found["oil"])
	return found


func _ground_color(at: Vector3, biome: Dictionary) -> Color:
	var fine := clampf(0.5 + 1.4 * patches.get_noise_2d(at.x * 5.0, at.z * 5.0 + 900.0), 0.0, 1.0)
	var color := Color.WHITE
	for kind: String in GROUND:
		color = color.lerp(GROUND[kind][0].lerp(GROUND[kind][1], fine), biome[kind])
	# The sand on the road comes from beside it.
	return color.lerp(ROAD_SAND, 0.75 * smoothstep(5.0, -1.0, _road_gap(at.x, at.z) + (fine - 0.5) * 9.0))


## The wind rolls tumbleweeds over the road, always along the same lines.
## The cranks of the pumps turn, and the rods between them and the end of the beam make it nod.
func _process(delta: float) -> void:
	const END := Vector2(-3.2, 0.1) # Of the beam, from its bearing.
	const CRANK := 0.9
	super(delta)
	for middle in vultures:
		middle.rotation.y = -clock * 0.22
	for n in tumbleweeds.size():
		_roll(tumbleweeds[n], clock * 5.0 + n * 37.0)
	for pump in pumps:
		var turn := clock * 1.7 + pump.position.x
		var tilt := -asin(sin(turn) * CRANK / -END.x)
		var end := Vector2(0, 5.2) + END.rotated(tilt)
		var pin := Vector2(END.x, 1.9) + Vector2.from_angle(turn) * CRANK
		pump.get_child(0).rotation.z = tilt
		pump.get_child(1).position = Vector3(end.x, end.y, 0)
		pump.get_child(1).rotation.z = (pin - end).angle() + PI / 2.0
		pump.get_child(2).rotation.z = turn


func _roll(weed: Node3D, way: float) -> void:
	const WIND := Vector3(-0.8, 0, 0.6)
	const WAY := 110.0 # It begins and ends out of view.
	var at: Vector3 = weed.get_meta("middle") + WIND * (fposmod(way, WAY) - WAY / 2.0)
	at.y = track.ground(at.x, at.z) + 0.6 + 0.9 * absf(sin(way * 0.35))
	weed.transform = Transform3D(Basis(WIND.cross(Vector3.UP), -way / 0.6), at)
