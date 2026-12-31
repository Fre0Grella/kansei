extends Node3D
## Throwaway sandbox to race on the first map on the phone.
## The player car drives itself until the screen is touched, and again after the finish.

const CARS := 8
const LOOK_AHEAD := Vector3(0.26, 0, 0.16) # Seconds of travel, across and up the screen.
const CAMERA_OFFSET := Vector3(0, 45, 33)
const PAINTS: Array[Color] = [
	Color("8e1c17"), Color("b58a35"), Color("1f3f6b"), Color("c9c7c0"),
	Color("2b5344"), Color("4b4358"), Color("9c5330"), Color("2b2d31"),
]
const LEAVES: Array[Color] = [Color("5d6a35"), Color("6f7440"), Color("80693c"), Color("754e33")]
const VIVID := 1.15 # Saturation of every colour.
const SKIDS := 6000 # Enough for 8 cars; the oldest mark is replaced after it has faded.
const SKID_STEP := 1.5 # Metres.
const SKID_CLOCK := 240.0 # Birth times wrap here: the phone stores them with 16 bits.
const STATS: Array[Array] = [ # Label and how to read it from Tuning.
	["SPEED", "top_speed"], ["ACCEL", "acceleration"], ["TURN", "turn_rate"],
	["GRIP", "drift_grip"], ["BOOST", "boost_factor"], ["OFF-ROAD", "verge_factor"],
]
## Solid circles of each prop: x, z, radius. Props not listed are soft.
const SOLID := {
	"tree": [Vector3(0, 0, 0.5)], "pine": [Vector3(0, 0, 0.7)], "rock": [Vector3(0, 0, 1.0)],
	"crusher": [Vector3(0, 0, 4.2), Vector3(6.5, 0, 3.4), Vector3(-6, 0, 1.6), Vector3(-9, 0, 1.6), Vector3(-12, 0, 1.6)],
	"digger": [Vector3(0, 0, 2.9)], "dumper": [Vector3(0, -2.4, 2.1), Vector3(0, 0, 2.1), Vector3(0, 2.4, 2.1)],
	"watermill": [Vector3(0, 0, 3.6)], "fountain": [Vector3(0, 0, 2.4)], "stall": [Vector3(-1.2, 0, 1.1), Vector3(1.2, 0, 1.1)], "well": [Vector3(0, 0, 1.2)],
	"van": [Vector3(0, -1.2, 1.0), Vector3(0, 1.2, 1.0)], "handcart": [Vector3(0, 0, 0.9)], "woodpile": [Vector3(-0.8, 0, 0.8), Vector3(0.8, 0, 0.8)],
	"guard": [Vector3(-1, 0, 0.5), Vector3(0, 0, 0.5), Vector3(1, 0, 0.5)],
	"trailer": [Vector3(-1.2, 0, 1.1), Vector3(1.2, 0, 1.1)],
	"heap": [Vector3(0, 0, 4.4), Vector3(3, -1.6, 2.6)],
	"reacher": [Vector3(0, 0, 2.9)], "hut": [Vector3(-1.8, 0, 1.4), Vector3(0, 0, 1.4), Vector3(1.8, 0, 1.4)],
	"pipes": [Vector3(0, 0, 2.3)], "beams": [Vector3(-2, 0, 1.6), Vector3(2, 0, 1.6)], "blocks": [Vector3(-1.3, 0, 1.2), Vector3(1.3, 0, 1.2)],
	"gate": [Vector3(-11.6, 0, 1.0), Vector3(11.6, 0, 1.0)], "flood": [Vector3(0, 0, 0.8)],
	"conveyor": [Vector3(-1.9, -13.4, 0.5), Vector3(1.9, -13.4, 0.5), Vector3(-1.9, 13.4, 0.5), Vector3(1.9, 13.4, 0.5)],
	"crane": [Vector3(5.6, -1.6, 0.6), Vector3(5.6, 1.6, 0.6), Vector3(-5.6, -1.6, 0.6), Vector3(-5.6, 1.6, 0.6), Vector3(6.4, 9.9, 1.2), Vector3(-6.4, 9.9, 1.2)],
	# Sawmill, meadow and wood.
	"grapple": [Vector3(0, 0, 2.4)], "gantry": [Vector3(-14.4, 0, 1.4), Vector3(14.4, 0, 1.4)],
	"grandstand": [Vector3(-3.6, 0, 2.8), Vector3(0, 0, 2.8), Vector3(3.6, 0, 2.8)],
	"boards": [Vector3(-1.5, 0, 1.6), Vector3(1.5, 0, 1.6)], "forklift": [Vector3(0, 0, 1.4)],
	"logtruck": [Vector3(-4.5, 0, 1.5), Vector3(-1.5, 0, 1.5), Vector3(1.5, 0, 1.5), Vector3(5, 0, 1.5)],
	"wagon": [Vector3(-1.3, 0, 1.4), Vector3(1.3, 0, 1.4)], "tractor": [Vector3(-0.6, 0, 1.2), Vector3(1, 0, 0.9)],
	"shrine": [Vector3(0, 0, 0.9)], "logs": [Vector3(0, -4.5, 2.4), Vector3(0, 0, 2.4), Vector3(0, 4.5, 2.4)], "camp": [Vector3(-1.8, -1.5, 2.2)], "hide": [Vector3(0, 0, 2.0)],
	"leaner": [Vector3(0, 0, 1.2), Vector3(4.2, -0.9, 0.7)], "arch": [Vector3(-7.6, 0, 0.9), Vector3(7.6, 0, 0.9)],
}
const HOUSE_PAINT := {
	"house": [{ "wall": Color("b5ab95"), "roof": Color("6b382b") }, { "wall": Color("a08a62"), "roof": Color("4b4a4c"), "plank": Color("6e5238") }],
	"farmhouse": [{ "wall": Color("b3a88f"), "roof": Color("57342b") }, { "wall": Color("9f8f7c"), "roof": Color("744331"), "plank": Color("a3957d") }],
	"shop": [{ "wall": Color("a87e55"), "roof": Color("4b4a4c") }, { "wall": Color("8f9a8a"), "roof": Color("6b382b"), "cloth": Color("35584f") }],
	"barn": [{ "roof": Color("5d3b2c") }, { "roof": Color("55504a"), "plank": Color("6a3a2b") }],
	"cottage": [{ "wall": Color("b9ad94"), "roof": Color("744331") }, { "wall": Color("a8876f"), "roof": Color("4f4c4b") }],
}
const AMBER := Color("eab22f")
const RED := Color("d2452b")
const FAR := 40.0
const PLACE_DELAY := 0.5 # Seconds a new place must last before it shows, so that a close race does not flicker.

var track := Track.new()
var tunings: Array[Tuning] = []
var my_model := 0
var show_stats := 8.0 # Seconds left.
var race: Race
var paused := false
var shown_place := 0
var place_age := 0.0 # Seconds since the real place differs from the shown one.
var clock := 0.0 # Seconds shown; stands still during a pause.
var cars: Array[CarState] = []
var previous: Array[Vector4] = [] # x, height, z, heading one step ago
var nodes: Array[Dictionary] = []
var birds: Array[Node3D] = []
var leaves: GPUParticles3D
var skids := MultiMesh.new()
var next_skid := 0
var skid_material := ShaderMaterial.new()
var taken: Array[Vector2] = [] # Placed props.
var road_gaps := PackedFloat32Array() # Metres from each ground point to the road edge, at most FAR.
var biomes := {} # Ground point (column, row) -> what _biomes() says there.
var patches := _noise(0.012) # Bends the borders of the biomes and gathers plants in groups.
var camera := Camera3D.new()
var focus := Vector3.ZERO
var hud := Control.new()
var font := FontVariation.new()
var outline: PackedVector2Array # The track, for the map.

var touches := {}
var touched := false
var want_boost := false

var best := INF # Lap of the player with this car, over all races.


func _ready() -> void:
	for i in track.count + 1:
		outline.append(Vector2(track.xs[i % track.count], track.zs[i % track.count]))
	_build_world()
	_build_skids()
	for i in CARS:
		tunings.append(Cars.tuning(Cars.LIST[i % Cars.LIST.size()]))
		nodes.append(_build_model(Cars.LIST[i % Cars.LIST.size()], PAINTS[i]))
	_start_race()
	camera.fov = 40.0
	add_child(camera)
	font.base_font = ThemeDB.fallback_font
	font.variation_embolden = 0.9
	var layer := CanvasLayer.new()
	add_child(layer)
	hud.set_anchors_preset(Control.PRESET_FULL_RECT)
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.draw.connect(_draw_hud)
	layer.add_child(hud)


# ---------- World ----------

func _vivid(color: Color) -> Color:
	color.s = minf(1.0, color.s * VIVID)
	return color


func _matte(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = _vivid(color)
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.roughness = 1.0
	m.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


## Car paint, glass and rims: they mirror the sky.
func _glossy(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = _vivid(color)
	m.metallic = 0.15
	m.roughness = 0.5
	return m


func _noise(frequency: float) -> FastNoiseLite:
	var noise := FastNoiseLite.new()
	noise.frequency = frequency
	return noise


func _add_mesh(mesh: Mesh, material: Material, shadow := false) -> void:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = material
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadow else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)


func _side(i: int, offset: float, y: float) -> Vector3:
	var a := (i - 1 + track.count) % track.count
	var b := (i + 1) % track.count
	var along := Vector2(track.xs[b] - track.xs[a], track.zs[b] - track.zs[a]).normalized()
	return Vector3(track.xs[i] - along.y * offset, y, track.zs[i] + along.x * offset)


## A way laid on the ground through these points. It leaves out what a bridge carries.
## UV is metres across and along it, UV2 half its width and its surface (see the shader).
## The dirt road has no straight edge.
func _way(points: PackedVector2Array, halves: PackedFloat64Array, lift: float) -> ArrayMesh:
	const PIECES := 5 # Across, so that it follows the ground.
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var closed := points[0] == points[-1]
	var last := points.size() - 1
	for i in last:
		if closed and (track.is_over_river(i) or track.is_over_river((i + 1) % last)):
			continue
		for n in PIECES:
			var corners: Array = []
			for at: Vector2i in [Vector2i(i, n), Vector2i(i, n + 1), Vector2i(i + 1, n + 1), Vector2i(i + 1, n)]:
				var before := points[posmod(at.x - 1, last)] if closed else points[maxi(at.x - 1, 0)]
				var after := points[(at.x + 1) % last] if closed else points[mini(at.x + 1, last)]
				var surface := _surface(at.x % last) if closed else 0.0
				var offset := (2.0 * at.y / PIECES - 1.0) * halves[at.x]
				if at.y % PIECES == 0 and surface > 0.0 and surface <= 1.0:
					offset *= 1.0 + surface * (0.07 * sin(at.x * 2.1 + at.y) + 0.05 * sin(at.x * 5.3))
				var p := points[at.x] + (after - before).normalized().orthogonal() * -offset
				var y: float = maxf(track.heights[at.x % last], track.terrain(p.x, p.y)) if closed and track.is_viaduct(at.x % last, 46.0) else track.terrain(p.x, p.y)
				for d: Vector2 in [Vector2(1.5, 0), Vector2(-1.5, 0), Vector2(0, 1.5), Vector2(0, -1.5)]: # No bump sticks out, slopes stay.
					y = maxf(y, track.terrain(p.x + d.x, p.y + d.y) - 0.12)
				corners.append([Vector3(p.x, y + lift, p.y), Vector2(offset, at.x * Track.STEP), Vector2(halves[at.x], surface)])
			for k: int in [0, 2, 1, 0, 3, 2]:
				st.set_uv(corners[k][1])
				st.set_uv2(corners[k][2])
				st.add_vertex(corners[k][0])
	st.generate_normals()
	return st.commit()


## Of the road at segment i: 0 asphalt, 1 dirt of the quarry, 2 deck of the viaduct, -1 paving of the village.
func _surface(i: int) -> float:
	if i >= 436 and i <= 541:
		return -1.0
	if track.is_viaduct(i, 46.0):
		return 2.0
	return smoothstep(118.0, 129.0, i) * smoothstep(320.0, 309.0, i)


func _build_world() -> void:
	var env := Environment.new()
	var sky := ProceduralSkyMaterial.new()
	sky.sky_top_color = Color("6f8fb3")
	sky.sky_horizon_color = Color("c3ccd2")
	sky.ground_horizon_color = Color("8f8b7c")
	sky.ground_bottom_color = Color("4b4a3c")
	env.sky = Sky.new()
	env.sky.sky_material = sky
	env.background_mode = Environment.BG_SKY
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("a9b1cf") # Bluish, so shaded sides and shadows are not black.
	env.ambient_light_energy = 0.75
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_white = 4.0
	var world := WorldEnvironment.new()
	world.environment = env
	add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-58, 145, 0) # High, from the far right: short shadows fall towards the viewer.
	sun.light_color = Color("fff0dc")
	sun.light_energy = 0.9
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 95.0
	sun.shadow_opacity = 0.75
	add_child(sun)

	_build_ground()
	var road := ShaderMaterial.new()
	road.shader = preload("res://sandbox/road.gdshader")
	var middle := PackedVector2Array(outline)
	_add_mesh(_way(middle, track.halves + PackedFloat64Array([track.halves[0]]), 0.1), road)
	middle = PackedVector2Array(track.path.map(func(p: Vector3) -> Vector2: return Vector2(p.x, p.y)))
	var halves := PackedFloat64Array()
	for i in middle.size(): # A footpath, narrower than what cars may use, that opens at both ends.
		halves.append(1.45 + 0.3 * sin(i * 0.9) + 0.25 * sin(i * 2.3) + 2.6 * maxf(smoothstep(22.0, 17.0, i), smoothstep(65.0, 69.0, i)))
	_add_mesh(_way(middle, halves, 0.06), _matte(Color("62523e")))
	_build_structures()
	preload("res://sandbox/places/quarry.gd").build(self)
	preload("res://sandbox/places/village.gd").build(self)
	preload("res://sandbox/places/sawmill.gd").build(self)
	preload("res://sandbox/places/road_details.gd").build(self)
	_build_water(Rect2(270, Track.DAM_Z, 200, 390), 0.0)
	_build_water(Rect2(track.river_x(60) - 54, -30, 108, 30 + Track.DAM_Z), Track.LAKE_LEVEL)
	for i in track.key_gates:
		for s: float in [-1.0, 1.0]:
			var at := _side(i, s * (track.halves[i] + 2.0), 0.0)
			_build_flag(at + Vector3.UP * track.ground(at.x, at.z))

	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	taken.append_array(track.grove)
	for k in 6: # Pines of every size and several greens.
		_place("pine", range(k, track.grove.size(), 6).map(func(n: int) -> Transform3D:
			var at := track.grove[n]
			return _spot(Vector3(at.x, track.terrain(at.x, at.y) - 0.2, at.y), rng, 0.7, 1.5)), { "leaf": Color("37482f").lerp(Color("4a5a34"), k / 6.0) })
	_build_brush(rng)
	var wood := Rect2(14, 110, 240, 240)
	var village := Rect2(20, 20, 300, 120)
	var east := Rect2(400, 20, 245, 220)
	var world_area := Rect2(18, 18, 627, 426)
	_scatter("pine", 330, rng, 1.0, 1.8, "wood", wood, 3.0, 3.4, Color("37482f"))
	_scatter("bush", 90, rng, 0.6, 1.1, "wood", wood, 1.5, 1.6, Color("4c5530"))
	_scatter("tuft", 260, rng, 0.8, 1.5, "wood", wood, 0.6, 0.0, Color("5f6336"))
	# Broad trees in groves around the village and the mill, and in the meadows.
	for color in LEAVES:
		_scatter("tree", 16, rng, 0.9, 1.4, "village", village, 5.0, 5.0, color)
		_scatter("tree", 34, rng, 0.9, 1.5, "meadow", world_area, 5.0, 4.5, color)
		_scatter("tree", 10, rng, 0.9, 1.5, "meadow", east, 5.0, 4.5, color)
	_scatter("bush", 60, rng, 0.6, 1.0, "village", village, 1.5, 1.8, Color("56682f"))
	_scatter("bush", 200, rng, 0.6, 1.2, "meadow", world_area, 1.5, 1.8, Color("5c6432"))
	_scatter("tuft", 560, rng, 0.8, 1.6, "meadow", world_area, 0.6, 0.0, Color("69703a"))
	# Dry scrub and stones towards the quarry, broken stone in it, reeds and stones on the banks.
	var quarry := Rect2(410, 150, 235, 290)
	_scatter("bush", 90, rng, 0.5, 0.9, "scrub", quarry, 1.5, 1.6, Color("7a6c3f"))
	_scatter("tuft", 260, rng, 0.8, 1.5, "scrub", quarry, 0.6, 0.0, Color("8a7a46"))
	_scatter("rock", 60, rng, 0.4, 1.3, "scrub", quarry, 3.0, 2.0, Color("80766a"))
	_scatter("rock", 110, rng, 0.4, 2.2, "pit", quarry, 4.0, 2.4, Color("857965"))
	var banks := Rect2(270, 20, 210, 425)
	_scatter("tuft", 260, rng, 1.2, 2.2, "shore", banks, 1.0, 0.0, Color("7f7a45"))
	_scatter("rock", 70, rng, 0.4, 1.5, "shore", banks, 4.0, 2.0, Color("7d786c"))
	for i in 14:
		_build_bird(rng)
	_build_falling_leaves()


## The same triangles the cars drive on, in chunks so that only the visible ones are drawn.
func _build_ground() -> void:
	const CHUNK := 28
	const OUTSIDE := 14
	_measure_road_gaps()
	var material := ShaderMaterial.new()
	material.shader = preload("res://sandbox/ground.gdshader")
	for left in range(-OUTSIDE, track.columns + OUTSIDE, CHUNK):
		for top in range(-OUTSIDE, track.rows + OUTSIDE, CHUNK):
			var points: Array[Vector3] = []
			var colors: Array[Color] = []
			for n in (CHUNK + 1) * (CHUNK + 1):
				points.append(_ground_point(left + n % (CHUNK + 1), top + n / (CHUNK + 1)))
				var biome := _biomes(points[-1])
				colors.append(_ground_color(points[-1], biome))
				biomes[Vector2i(left + n % (CHUNK + 1), top + n / (CHUNK + 1))] = biome
			var st := SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			for n in CHUNK * CHUNK:
				var a := n / CHUNK * (CHUNK + 1) + n % CHUNK
				for face: Array in [[a, a + 1, a + CHUNK + 2], [a, a + CHUNK + 2, a + CHUNK + 1]]:
					var normal := (points[face[2]] - points[face[0]]).cross(points[face[1]] - points[face[0]]).normalized()
					var color: Color = (colors[face[0]] + colors[face[1]] + colors[face[2]]) / 3.0
					color = _vivid(color)
					color.a = smoothstep(0.9, 0.76, normal.y)
					var middle := (points[face[0]] + points[face[1]] + points[face[2]]) / 3.0
					if normal.z > 0.35 and middle.z > Track.DAM_Z and middle.z < 140.0: # The dam is of field stones.
						var dam := smoothstep(Track.LAKE_HALF + 4.0, Track.RIVER_HALF + 4.0, absf(middle.x - track.river_x(middle.z)))
						color = color.lerp(Color("8a7f6b") * (1.0 if normal.z > 0.6 else 0.8), dam * color.a)
						color.a *= 1.0 - dam
					st.set_normal(normal)
					st.set_color(color)
					for k: int in face:
						st.add_vertex(points[k])
			_add_mesh(st.commit(), material, true)


## The wild valley goes on beyond the edge of the world.
func _ground_point(i: int, j: int) -> Vector3:
	var x := Track.BOUNDS.position.x + i * Track.CELL
	var z := Track.BOUNDS.position.y + j * Track.CELL
	var inside := i >= 0 and j >= 0 and i < track.columns and j < track.rows
	return Vector3(x, track.ground_points[j * track.columns + i] if inside else track._wild_ground(x, z), z)


func _measure_road_gaps() -> void:
	const REACH := 13 # Cells.
	road_gaps.resize(track.columns * track.rows)
	road_gaps.fill(FAR)
	for n in range(0, track.count, 2):
		if track.is_bridge(n):
			continue
		var middle := Vector2(track.xs[n], track.zs[n]) - Track.BOUNDS.position
		var cell := Vector2i(middle / Track.CELL)
		for j in range(maxi(0, cell.y - REACH), mini(track.rows, cell.y + REACH + 1)):
			for i in range(maxi(0, cell.x - REACH), mini(track.columns, cell.x + REACH + 1)):
				var k := j * track.columns + i
				road_gaps[k] = minf(road_gaps[k], middle.distance_to(Vector2(i, j) * Track.CELL) - track.halves[n])


func _road_gap(x: float, z: float) -> float:
	var cell := Vector2i(((Vector2(x, z) - Track.BOUNDS.position) / Track.CELL).round())
	if cell.x < 0 or cell.y < 0 or cell.x >= track.columns or cell.y >= track.rows:
		return FAR
	return road_gaps[cell.y * track.columns + cell.x]


## How much a place belongs to each biome, 0 to 1. Noise bends the wide borders.
func _biomes(at: Vector3) -> Dictionary:
	var bend := patches.get_noise_2d(at.x * 2.0, at.z * 2.0) * 34.0 + patches.get_noise_2d(at.x * 7.0, at.z * 7.0) * 9.0
	var in_wood := minf(minf(at.x - 14.0, 236.0 - at.x), minf(at.z - 128.0, 345.0 - at.z))
	var in_village := minf(330.0 - at.x, 128.0 - at.z)
	var from_river := absf(at.x - track.river_x(at.z))
	var above := at.y - (Track.LAKE_LEVEL if at.z < Track.DAM_Z else 0.0)
	var pit := track.from_pit(at.x, at.z) + bend * 0.25
	var wood := smoothstep(-12.0, 22.0, in_wood + bend)
	var village := smoothstep(-14.0, 20.0, in_village + bend)
	var scrub := smoothstep(52.0, 8.0, pit + bend * 0.8)
	return {
		"wood": wood, "village": village * (1.0 - wood), "scrub": scrub * smoothstep(-6.0, 8.0, pit),
		"pit": smoothstep(9.0, -7.0, pit),
		"shore": smoothstep(4.5, 0.6, above + bend * 0.06) * smoothstep(54.0, 40.0, from_river),
		"meadow": (1.0 - wood) * (1.0 - village) * (1.0 - scrub),
	}


## Metres up per metre.
func _slope(x: float, z: float) -> float:
	const D := 3.0
	if not Track.BOUNDS.grow(-D).has_point(Vector2(x, z)):
		return 0.3
	return Vector2(track.terrain(x + D, z) - track.terrain(x - D, z), track.terrain(x, z + D) - track.terrain(x, z - D)).length() / D / 2.0


func _ground_color(at: Vector3, biome: Dictionary) -> Color:
	var dry := clampf(0.35 + 1.1 * patches.get_noise_2d(at.x + 500.0, at.z), 0.0, 1.0)
	var fine := clampf(0.5 + 1.2 * patches.get_noise_2d(at.x * 5.0, at.z * 5.0 + 900.0), 0.0, 1.0)
	var color := Color("4f5c34").lerp(Color("6f6a43"), dry)
	color = color.lerp(Color("4e6135").lerp(Color("5e683b"), dry), biome.village)
	color = color.lerp(Color("414729").lerp(Color("51412d"), fine), biome.wood) # Moss and needles.
	color = color.lerp(Color("6b6742").lerp(Color("776a48"), fine), biome.scrub)
	color = color.lerp(Color("776b55").lerp(Color("675d4b"), fine), biome.pit)
	color = color.lerp(Color("7f7454").lerp(Color("736a53"), fine), biome.shore)
	# Bare earth where the ground gets steep, and dust that the cars throw beside the road.
	color = color.lerp(Color("716449"), 0.8 * smoothstep(0.2, 0.75, _slope(at.x, at.z)))
	return color.lerp(Color("6f6349").lerp(Color("55472f"), biome.wood), 0.7 * smoothstep(5.0, -1.0, _road_gap(at.x, at.z) + (fine - 0.5) * 9.0))


## Water wherever the ground in this area lies below the level. It has the triangles of the
## ground, so the depth at its corners gives the exact line of the bank.
func _build_water(area: Rect2, level: float) -> void:
	var from := Vector2i(((area.position - Track.BOUNDS.position) / Track.CELL).round())
	var to := Vector2i(((area.end - Track.BOUNDS.position) / Track.CELL).round())
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in range(from.x, to.x):
		for j in range(from.y, to.y):
			var bed: Array[Vector3] = []
			for at: Vector2i in [Vector2i(i, j), Vector2i(i + 1, j), Vector2i(i + 1, j + 1), Vector2i(i, j + 1)]:
				var p := _ground_point(at.x, at.y)
				if p.y < level - 1.5: # Uneven faces away from the bank.
					p += Vector3(sin(at.x * 5.1 + at.y * 3.7), 0, sin(at.x * 2.3 - at.y * 7.9)) * 1.1
				bed.append(p)
			for face: Array in [[bed[0], bed[1], bed[2]], [bed[0], bed[2], bed[3]]]:
				if minf(face[0].y, minf(face[1].y, face[2].y)) > level:
					continue
				var middle: Vector3 = (face[0] + face[1] + face[2]) / 3.0
				for p: Vector3 in face:
					var slope := _slope(p.x, p.z)
					st.set_uv(Vector2(level - p.y, slope))
					st.set_uv2(Vector2(middle.x, middle.z))
					st.add_vertex(Vector3(p.x, level, p.z))
	var material := ShaderMaterial.new()
	material.shader = preload("res://sandbox/water.gdshader")
	if level == 0.0:
		material.set_shader_parameter("dam_foot", Track.DAM_Z + 22.0)
	_add_mesh(st.commit(), material)


## Bridges, ramps and buildings, in the same places where the cars meet them.
func _build_structures() -> void:
	var houses := {} # Kind -> spots of the houses in the first and the second paint.
	var other := { "church": [], "mill": [], "logs": [] }
	for deck in track.decks:
		var a: Vector3 = deck.a
		var b: Vector3 = deck.b
		var along := Vector3(b.x - a.x, 0, b.z - a.z).normalized()
		var at := (a + b) / 2.0
		at.y = track.terrain(at.x, at.z) - 0.2
		var facing := Transform3D(Basis(along.cross(Vector3.UP), Vector3.UP, -along), at)
		if deck.look in Track.HOUSE_SIZES:
			var kind: Array = houses.get_or_add(deck.look, [[], []])
			var front := Transform3D(Basis(along, Vector3.UP, along.cross(Vector3.UP)), Vector3(at.x, a.y - Track.HOUSE_SIZES[deck.look].y, at.z))
			kind[0 if kind[0].size() == kind[1].size() else 1].append(front)
			continue
		match deck.look:
			"slab": _build_slab(a, b, deck.width, deck.thickness, Color("7d7a73"))
			"planks": _build_planks(deck)
			"rail": _build_slab(a, b, deck.width, deck.thickness, Color("b9b3a4") if int(a.x + a.z) % 2 else Color("9a4032"))
			"crane": pass # Drawn by quarry.gd.
			"mill": other.mill.append(Transform3D(Basis(along, Vector3.UP, along.cross(Vector3.UP)), at)) # Its front to the south.
			_: other[deck.look].append(facing)
	for kind: String in houses:
		for n in 2:
			_place(kind, houses[kind][n], HOUSE_PAINT[kind][n])
	for prop: String in other:
		_place(prop, other[prop])
	var from := track.decks.filter(func(d: Dictionary) -> bool: return d.look == "slab" and d.width > 5.0)
	for n in range(0, from.size(), 4):
		_build_piers(from[n].a, from[n].b, from[n].width, 20.0, "bent")
	for deck: Dictionary in from: # Steel girders under the viaduct.
		_build_slab(deck.a + Vector3.DOWN * 1.2, deck.b + Vector3.DOWN * 1.2, deck.width * 0.8, 1.4, Color("55585a"))


## A block between two heights, down to its thickness.
func _build_slab(a: Vector3, b: Vector3, width: float, thickness: float, color: Color) -> void:
	var side := Vector3(a.z - b.z, 0, b.x - a.x).normalized() * width / 2.0
	var down := Vector3.DOWN * thickness
	var top := [a - side, b - side, b + side, a + side]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1) # Flat faces.
	for k: int in [0, 1, 2, 0, 2, 3]:
		st.add_vertex(top[k] + Vector3.UP * 0.05)
	for n in 4:
		var c: Vector3 = top[n]
		var d: Vector3 = top[(n + 1) % 4]
		for v: Vector3 in [c, c + down, d + down, c, d + down, d]:
			st.add_vertex(v + Vector3.UP * 0.05)
	st.generate_normals()
	_add_mesh(st.commit(), _matte(color), true)


## Half of the broken bridge: boards on beams, torn at the end over the river.
func _build_planks(deck: Dictionary) -> void:
	const BOARD := 0.95
	var broken_end: bool = deck.b.y > deck.a.y
	var a: Vector3 = deck.a if broken_end else deck.b
	var b: Vector3 = deck.b if broken_end else deck.a
	var along := (b - a).normalized()
	var side := along.cross(Vector3.UP).normalized()
	var rng := RandomNumberGenerator.new()
	rng.seed = int(a.x)
	var boards := { Color("6d5a45"): [], Color("62503d"): [], Color("776450"): [] }
	var amount := int(a.distance_to(b) / BOARD)
	for n in amount + 2:
		var torn := maxf(0.0, n - amount + 4) # The last boards hang loose or are snapped off.
		var width: float = deck.width + rng.randf_range(-0.3, 0.3) - torn * rng.randf_range(0.2, 2.0)
		var turn := Basis(Vector3.UP, rng.randf_range(-0.04, 0.04) * torn) * Basis(side, Vector3.UP, -along)
		var at := a + along * (n + 0.5) * BOARD + side * rng.randf_range(-0.4, 0.4) * torn + Vector3.DOWN * (0.05 + maxf(0.0, torn - 3.0) * 0.35)
		boards[boards.keys()[rng.randi() % 3]].append(Transform3D(turn * Basis.from_scale(Vector3(width, 0.22, BOARD - 0.08)), at))
	for color: Color in boards:
		_boxes(boards[color], color)
	var beams: Array = []
	var posts: Array = []
	for s: float in [-6.6, -2.2, 2.2, 6.6]:
		var length := a.distance_to(b) + rng.randf_range(0.5, 2.8)
		beams.append(Transform3D(Basis(side, Vector3.UP, -along) * Basis.from_scale(Vector3(0.6, 0.8, length)), a + along * length / 2.0 + side * s + Vector3.DOWN * 0.65))
	for s: float in [-1.0, 1.0]:
		for n in int(a.distance_to(b) / 4.0):
			posts.append(Transform3D(Basis.from_scale(Vector3(0.3, 1.5, 0.3)), a + along * (n * 4.0 + 1.0) + side * s * 7.6 + Vector3.UP * 0.6))
		posts.append(Transform3D(Basis(side, Vector3.UP, -along) * Basis.from_scale(Vector3(0.18, 0.28, a.distance_to(b) - 5.0)), a + along * (a.distance_to(b) - 5.0) / 2.0 + side * s * 7.6 + Vector3.UP * 1.1))
	_place("splinters", [Transform3D(Basis(-side, Vector3.UP, along), b)])
	_boxes(beams, Color("4a3a2c"))
	_boxes(posts, Color("54442f"))
	_build_piers(a, b, deck.width, 11.0)


## Trestles under a deck, where there is room below it and no road.
func _build_piers(a: Vector3, b: Vector3, width: float, spacing: float, prop := "pier") -> void:
	var spots: Array = []
	var along := (b - a).normalized()
	var length := a.distance_to(b)
	var n := minf(length, 2.0)
	while n < length:
		var top := a + along * n
		var free := true
		for i in track.count:
			if track.heights[i] < top.y - 4.0 and Vector2(track.xs[i] - top.x, track.zs[i] - top.z).length() < track.halves[i] + 3.0:
				free = free and track.is_over_river(i)
		if free and track.terrain(top.x, top.z) < top.y - 2.0:
			spots.append(Transform3D(Basis(along.cross(Vector3.UP).normalized() * width / 15.0, Vector3.UP, -along), top + Vector3.DOWN * 0.8))
		n += spacing
	_place(prop, spots)


func _boxes(spots: Array, color: Color) -> void:
	var boxes := MultiMesh.new()
	boxes.transform_format = MultiMesh.TRANSFORM_3D
	boxes.mesh = BoxMesh.new()
	boxes.instance_count = spots.size()
	for i in spots.size():
		boxes.set_instance_transform(i, spots[i])
	var node := MultiMeshInstance3D.new()
	node.multimesh = boxes
	node.material_override = _matte(color)
	add_child(node)


## Scatters copies of a prop in groups where a biome is, mostly near the road, off it by
## `clearance` and apart by `room`. 0 room marks a soft prop.
func _scatter(prop: String, amount: int, rng: RandomNumberGenerator, small: float, large: float, biome: String, area: Rect2, clearance: float, room: float, leaf: Color) -> void:
	const TILE := 160.0 # One MultiMesh each, so that only the visible ones are drawn.
	var tiles := {}
	var placed := 0
	for attempt in amount * 40: # A crowded area ends up with fewer.
		if placed == amount:
			break
		var x := rng.randf_range(area.position.x, area.end.x)
		var z := rng.randf_range(area.position.y, area.end.y)
		var cell := Vector2i(((Vector2(x, z) - Track.BOUNDS.position) / Track.CELL).round())
		if rng.randf() > biomes[cell][biome]:
			continue
		var chance := smoothstep(-0.12, 0.3, patches.get_noise_2d(x * 4.0, z * 4.0 + 300.0)) * lerpf(1.0, 0.08, smoothstep(9.0, 30.0, _road_gap(x, z)))
		if rng.randf() > chance:
			continue
		var y := track.terrain(x, z)
		if track.is_lost(x, z, y - 0.8) or absf(track.terrain(x + 2.0, z) - y) + absf(track.terrain(x, z + 2.0) - y) > 1.6:
			continue
		if track.is_way(x, z, clearance) or room > 0.0 and taken.any(func(o: Vector2) -> bool: return o.distance_squared_to(Vector2(x, z)) < room * room):
			continue
		if prop in ["tree", "pine"] and minf(_road_gap(x, z - 5.0), _road_gap(x, z - 9.0)) < 1.0: # It would hide the road.
			continue
		if room > 0.0 and track.is_landing(x, z):
			continue
		if room > 0.0:
			taken.append(Vector2(x, z))
		placed += 1
		tiles.get_or_add(Vector2i(Vector2(x, z) / TILE), []).append(_spot(Vector3(x, y, z), rng, small, large))
	for spots: Array in tiles.values():
		_place(prop, spots, { "leaf": leaf, "stone": leaf })


## Ferns and bushes that cover the ground where Track.is_brush() slows cars down.
func _build_brush(rng: RandomNumberGenerator) -> void:
	var spots := { "bush": [], "tuft": [] }
	for x in range(453, 578, 3):
		for z in range(50, 176, 3):
			var at := Vector2(x, z) + Vector2(rng.randf(), rng.randf()) * 3.0
			if track.is_brush(at.x, at.y) and not track.is_way(at.x, at.y, 1.5):
				spots["bush" if rng.randf() < 0.3 else "tuft"].append(_spot(Vector3(at.x, track.terrain(at.x, at.y) - 0.05, at.y), rng, 0.6, 1.2))
	for prop: String in spots:
		_place(prop, spots[prop], { "leaf": Color("46552d") })


func _spot(at: Vector3, rng: RandomNumberGenerator, small: float, large: float) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(small, large)), at)


## Draws a prop at every spot and makes it solid. `paint` gives parts a colour, by the
## start of their name.
func _place(prop: String, spots: Array, paint := {}) -> void:
	for spot: Transform3D in spots:
		for circle: Vector3 in SOLID.get(prop, []):
			var at := spot * Vector3(circle.x, 0, circle.y)
			track.add_obstacle(at.x, at.z, circle.z * spot.basis.get_scale().x)
	# All parts become one mesh with vertex colours, and copies are drawn in groups of
	# neighbours: few draw calls, and nothing for what is out of view.
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var model: Node3D = load("res://assets/props/%s.glb" % prop).instantiate()
	for part: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		var source: BaseMaterial3D = part.mesh.surface_get_material(0)
		var color := source.albedo_color
		for part_name: String in paint:
			if source.resource_name.begins_with(part_name) and paint[part_name].a > 0.0:
				color = paint[part_name]
		st.set_color(_vivid(color))
		var data := MeshDataTool.new()
		data.create_from_surface(part.mesh, 0)
		var within := _within(model, part)
		for face in data.get_face_count():
			for corner in 3:
				var v := data.get_face_vertex(face, corner)
				st.set_normal((within.basis * data.get_vertex_normal(v)).normalized())
				st.add_vertex(within * data.get_vertex(v))
	model.free()
	st.index()
	var mesh := st.commit()
	var groups := {}
	for spot: Transform3D in spots:
		groups.get_or_add(Vector2i((Vector2(spot.origin.x, spot.origin.z) / 80.0).floor()), []).append(spot)
	for group: Array in groups.values():
		var copies := MultiMesh.new()
		copies.transform_format = MultiMesh.TRANSFORM_3D
		copies.mesh = mesh
		copies.instance_count = group.size()
		for i in group.size():
			copies.set_instance_transform(i, group[i])
		var node := MultiMeshInstance3D.new()
		node.multimesh = copies
		node.material_override = _matte(Color.WHITE)
		if mesh.get_aabb().size.y < 1.0: # Its shadow would hardly show.
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(node)


## Marks a key gate. Cars drive through it.
func _build_flag(at: Vector3) -> void:
	_place("pennant", [Transform3D(Basis(), at)])


func _within(root: Node3D, node: Node3D) -> Transform3D:
	var t := node.transform
	while node.get_parent() != root and node != root:
		node = node.get_parent()
		t = node.transform * t
	return t


func _build_bird(rng: RandomNumberGenerator) -> void:
	var bird := Node3D.new()
	bird.set_meta("circle", Vector4(rng.randf_range(60, 780), rng.randf_range(60, 520), rng.randf_range(25, 60), rng.randf() * TAU))
	for s: float in [-1.0, 1.0]:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for v: Vector3 in [Vector3(0, 0, 0.9), Vector3(s * 1.7, 0.1, -0.5), Vector3(0, 0, -0.6)]:
			st.add_vertex(v)
		for v: Vector3 in [Vector3(0, 0, 1.3), Vector3(0, 0.35, -0.2), Vector3(0, 0, -1.2)]:
			st.add_vertex(v)
		st.generate_normals()
		var wing := MeshInstance3D.new()
		wing.mesh = st.commit()
		wing.material_override = _matte(Color("d8d6cf"))
		bird.add_child(wing)
	add_child(bird)
	birds.append(bird)


# ---------- Cars ----------

func _start_race() -> void:
	cars.assign(tunings.map(func(tuning: Tuning) -> CarState: return CarState.new(track, tuning)))
	race = Race.new(cars, track)
	previous.assign(cars.map(func(car: CarState) -> Vector4: return Vector4(car.x, car.height, car.z, car.heading)))
	for node in nodes:
		node.marks = [Vector3.INF, Vector3.INF]
	shown_place = race.order(cars, track).find(0)
	place_age = 0.0
	_warm_up(true)
	focus = Vector3(cars[0].x, cars[0].height, cars[0].z)
	touches.clear()
	touched = false
	want_boost = false
	_pause(false)


## Runs every effect once with nothing to see, or the phone stops at the first drift to build its shaders.
func _warm_up(on: bool) -> void:
	for effect: Variant in nodes[0].values():
		if effect is GPUParticles3D:
			effect.amount_ratio = 0.0 if on else 1.0
			effect.emitting = on


func _pause(on: bool) -> void:
	paused = on
	Engine.time_scale = 0.0 if on else 1.0 # Holds the simulation, the particles and the water.


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED and race and not race.has_finished(0): # A call, or another app.
		_pause(true)


func _build_model(model: Dictionary, paint: Color) -> Dictionary:
	var root := Node3D.new()
	add_child(root)
	var middle: float = (model.axles.x + model.axles.y) / 2.0
	var body: Node3D = load("res://assets/cars/%s.glb" % model.model).instantiate()
	body.position.z = -middle
	root.add_child(body)
	_repaint(body, paint)
	var wheels: Array[Node3D] = []
	for axle: float in [model.axles.x, model.axles.y]:
		for x: float in [-0.83, 0.83]:
			var hub := Node3D.new()
			hub.position = Vector3(x, model.wheel, axle - middle)
			root.add_child(hub)
			var wheel: Node3D = load("res://assets/cars/wheel.glb").instantiate()
			wheel.rotation.y = PI if x < 0 else 0.0
			wheel.scale = Vector3.ONE * model.wheel / 0.34
			_repaint(wheel, paint)
			hub.add_child(wheel)
			wheels.append(hub)
	return {
		"root": root, "wheels": wheels, "marks": [Vector3.INF, Vector3.INF], "radius": model.wheel,
		"smoke": _fading(_particles(root, [Color("9c9a97"), Color("868482")], 15, 0.7, 2.1, Vector3(0, 0.3, -2.5))),
		"jet": _fading(_particles(root, [Color("9a9794"), Color("6f6c6b")], 8, 0.45, 1.2, Vector3(0, 0.5, -3.4))),
		"flame": _flames(root, Vector3(0, 0.5, -2.1)),
		"dirt": _flakes(root, [Color("4c5a2b"), Color("6b5a45"), Color("4d4033")], 50, 0.7, 0.55, Vector3(0, 0.2, -1.5), 5.0),
		"sparks": _burst(_flakes(root, [Color("fff3b0"), Color("ffb02e")], 22, 0.45, 0.28, Vector3(0, 0.6, 1.4), 11.0)),
		"landing": _burst(_fading(_particles(root, [Color("a89a82"), Color("8f836e")], 18, 0.6, 1.2, Vector3(0, 0.2, 0), 7.0, 85.0))),
		"confetti": _burst(_flakes(root, PAINTS.slice(0, 7), 90, 1.8, 0.45, Vector3(0, 1.0, 2.0), 13.0)),
	}


## The player's next car. It keeps its place on the track; the best time starts again.
func _change_car() -> void:
	my_model = (my_model + 1) % Cars.LIST.size()
	nodes[0].root.queue_free()
	nodes[0] = _build_model(Cars.LIST[my_model], PAINTS[0])
	tunings[0] = Cars.tuning(Cars.LIST[my_model])
	best = INF
	show_stats = 6.0


func _build_skids() -> void:
	skid_material.shader = preload("res://sandbox/skid.gdshader")
	skid_material.set_shader_parameter("clock", SKID_CLOCK)
	var piece := PlaneMesh.new()
	piece.size = Vector2.ONE
	piece.material = skid_material
	skids.transform_format = MultiMesh.TRANSFORM_3D
	skids.use_custom_data = true
	skids.mesh = piece
	skids.instance_count = SKIDS
	for i in SKIDS: # Hidden until used.
		skids.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ZERO), Vector3.ZERO))
	var node := MultiMeshInstance3D.new()
	node.multimesh = skids
	node.custom_aabb = AABB(Vector3(-50, -10, -50), Vector3(950, 60, 700))
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)


## Lays tyre marks behind the rear wheels, one straight piece at a time.
func _mark(node: Dictionary, drifting: bool) -> void:
	for w in 2:
		if not drifting:
			node.marks[w] = Vector3.INF
			continue
		var at: Vector3 = node.wheels[w].global_position + Vector3.UP * (0.05 - node.radius)
		var from: Vector3 = node.marks[w]
		if from == Vector3.INF:
			node.marks[w] = at
		elif from.distance_to(at) >= SKID_STEP:
			var along := at - from
			var across := along.cross(Vector3.UP).normalized() * 0.26
			skids.set_instance_transform(next_skid, Transform3D(Basis(across, Vector3.UP, along), (from + at) / 2.0))
			skids.set_instance_custom_data(next_skid, Color(_skid_time(), 0, 0))
			next_skid = (next_skid + 1) % SKIDS
			node.marks[w] = at


func _skid_time() -> float:
	return fmod(clock, SKID_CLOCK)


## Parts named "paint" take the car's colour.
func _repaint(model: Node3D, paint: Color) -> void:
	for part: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		var source: BaseMaterial3D = part.mesh.surface_get_material(0)
		if not source.emission_enabled:
			part.material_override = _glossy(paint if source.resource_name.begins_with("paint") else source.albedo_color)


## Solid puffs with flat faces. Each takes one of the colours, swells and shrinks away.
func _particles(parent: Node3D, colors: Array, amount: int, life: float, size: float, at: Vector3, speed := 2.0, spread := 60.0) -> GPUParticles3D:
	var process := ParticleProcessMaterial.new()
	process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	process.emission_box_extents = Vector3(0.8, 0.1, 0.1)
	process.direction = Vector3.UP
	process.spread = spread
	process.initial_velocity_min = speed * 0.25
	process.initial_velocity_max = speed
	process.gravity = Vector3(0, 0.25, 0)
	process.particle_flag_rotate_y = true
	process.angle_max = 360.0
	var grow := CurveTexture.new()
	grow.curve = Curve.new()
	for point: Vector2 in [Vector2(0, 0.4), Vector2(0.35, 1), Vector2(1, 0)]:
		grow.curve.add_point(point)
	process.scale_curve = grow
	var palette := GradientTexture1D.new()
	palette.gradient = Gradient.new()
	palette.gradient.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
	palette.gradient.offsets = PackedFloat32Array(range(colors.size()).map(func(k: int) -> float: return float(k) / colors.size()))
	palette.gradient.colors = PackedColorArray(colors)
	process.color_initial_ramp = palette
	var material := _matte(Color.WHITE)
	material.vertex_color_is_srgb = false
	var puff := _gem(Vector3.ONE * size, 6, 3)
	puff.surface_set_material(0, material)
	var particles := GPUParticles3D.new()
	particles.amount = amount
	particles.lifetime = life
	particles.process_material = process
	particles.draw_pass_1 = puff
	particles.position = at
	particles.emitting = false
	particles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(particles)
	return particles


## Ball with few flat faces.
func _gem(size: Vector3, sides: int, rings: int) -> ArrayMesh:
	var ball := SphereMesh.new()
	ball.radial_segments = sides
	ball.rings = rings
	ball.radius = 0.5
	ball.height = 1.0
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	for v in ball.get_faces():
		st.add_vertex(v * size)
	st.generate_normals()
	return st.commit()


## Makes puffs start solid and fade to nothing.
func _fading(particles: GPUParticles3D) -> GPUParticles3D:
	var fade := GradientTexture1D.new()
	fade.gradient = Gradient.new()
	fade.gradient.offsets = PackedFloat32Array([0.0, 0.15, 0.6, 1.0])
	fade.gradient.colors = PackedColorArray([Color.WHITE, Color.WHITE, Color(1, 1, 1, 0.3), Color(1, 1, 1, 0)])
	particles.process_material.color_ramp = fade
	var material: StandardMaterial3D = particles.draw_pass_1.surface_get_material(0)
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_ALWAYS # Puffs hide those behind them, so that a group does not add up to white.
	material.render_priority = 1 # After the tyre marks, or it would cut holes in them.
	return particles


## Long shards out of the exhausts, yellow then red, that move with the car.
func _flames(parent: Node3D, at: Vector3) -> GPUParticles3D:
	var particles := _particles(parent, [Color.WHITE], 16, 0.2, 1.0, at, 12.0, 7.0)
	particles.local_coords = true
	var process: ParticleProcessMaterial = particles.process_material
	process.direction = Vector3.FORWARD # The car looks along +z.
	process.initial_velocity_min = 7.0
	process.emission_box_extents = Vector3(0.45, 0.05, 0.05)
	process.particle_flag_rotate_y = false
	process.color_ramp = GradientTexture1D.new()
	process.color_ramp.gradient = Gradient.new()
	process.color_ramp.gradient.offsets = PackedFloat32Array([0.0, 0.35, 1.0])
	process.color_ramp.gradient.colors = PackedColorArray([Color("fff0a0"), Color("ff9d2a"), Color("d8401f")])
	var material: StandardMaterial3D = particles.draw_pass_1.surface_get_material(0)
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	particles.draw_pass_1 = _gem(Vector3(0.55, 0.55, 1.7), 4, 1)
	particles.draw_pass_1.surface_set_material(0, material)
	return particles


## Flat scraps that spin and fall.
func _flakes(parent: Node3D, colors: Array, amount: int, life: float, size: float, at: Vector3, speed: float) -> GPUParticles3D:
	var particles := _particles(parent, colors, amount, life, size, at, speed)
	var process: ParticleProcessMaterial = particles.process_material
	process.gravity = Vector3(0, -9, 0)
	process.scale_curve = null
	process.particle_flag_rotate_y = false
	process.angle_max = 360.0
	process.angular_velocity_min = -500.0
	process.angular_velocity_max = 500.0
	var scrap := PrismMesh.new()
	scrap.size = Vector3(size, size, 0.01)
	scrap.material = particles.draw_pass_1.surface_get_material(0)
	scrap.material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	scrap.material.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	particles.draw_pass_1 = scrap
	return particles


func _burst(particles: GPUParticles3D) -> GPUParticles3D:
	particles.one_shot = true
	particles.explosiveness = 1.0
	particles.emitting = false
	return particles


## Leaves drifting down around the camera.
func _build_falling_leaves() -> void:
	leaves = _flakes(self, LEAVES, 45, 7.0, 0.6, Vector3.ZERO, 1.0)
	var process: ParticleProcessMaterial = leaves.process_material
	process.emission_box_extents = Vector3(45, 1, 30)
	process.gravity = Vector3(0.35, -0.5, 0.2)
	process.angular_velocity_min = -90.0
	process.angular_velocity_max = 90.0
	leaves.visibility_aabb = AABB(Vector3(-60, -20, -45), Vector3(120, 30, 90))
	leaves.preprocess = 6.0
	leaves.emitting = true


# ---------- Simulation ----------

func _bot(i: int) -> Vector2: # steer, boost
	var car := cars[i]
	var goal := (car.index + 7) % track.count
	var lane := (i % 4 - 1.5) * 2.2
	var h := track.direction(goal)
	var aim := atan2(track.zs[goal] + cos(h) * lane - car.z, track.xs[goal] - sin(h) * lane - car.x)
	var travel := atan2(car.vz, car.vx) if car.speed() > 0.1 else car.heading
	var error := wrapf(aim - travel - car.slip * 0.5, -PI, PI)
	return Vector2(signf(error) if absf(error) > 0.08 else 0.0, 1.0 if absf(error) < 0.2 else 0.0)


func _physics_process(delta: float) -> void:
	var waiting := not race.has_started()
	race.tick(delta)
	if not race.has_started():
		return
	if waiting:
		_warm_up(false)
	for i in CARS:
		var car := cars[i]
		previous[i] = Vector4(car.x, car.height, car.z, car.heading)
		var steer: float
		var boost: bool
		if i == 0 and touched and not race.has_finished(0):
			steer = float(_pressed("R")) - float(_pressed("L"))
			boost = want_boost
			want_boost = false
		else:
			var bot := _bot(i)
			steer = bot.x
			boost = bot.y > 0.0
			if Driving.needs_respawn(car):
				Driving.respawn(car, track)
		Driving.step(car, steer, boost, track, tunings[i])
		for event in car.events:
			var effect: String = { CarState.Event.HIT: "sparks", CarState.Event.LAND: "landing", CarState.Event.LAP: "confetti" }.get(event, "")
			if effect == "confetti" and i > 0:
				continue
			if effect and not nodes[i][effect].emitting: # A long scrape reports a hit at every step.
				nodes[i][effect].restart()
	Driving.touch(cars, track)
	race.close_laps(cars, track)
	best = minf(best, race.best_laps[0])
	var place := race.order(cars, track).find(0)
	place_age = 0.0 if place == shown_place else place_age + delta
	if place_age > PLACE_DELAY:
		shown_place = place


# ---------- Touch: steering at the bottom, nitro above it, on both sides ----------

func _zone(at: Vector2) -> String:
	var size := hud.size
	if paused or race.has_finished(0) or at.y < size.y * 0.2:
		return ""
	var side := "L" if at.x < size.x * 0.4 else "R" if at.x > size.x * 0.6 else ""
	if side == "":
		return ""
	return side if at.y > size.y * 0.68 else "N" + side


## What can be tapped now, and where.
func _buttons() -> Dictionary[String, Rect2]:
	var middle := hud.size / 2.0
	if paused:
		return { "RESUME": Rect2(middle.x - 130, middle.y - 30, 260, 64), "RESTART": Rect2(middle.x - 130, middle.y + 50, 260, 64) }
	if race.has_finished(0):
		return { "RACE AGAIN": Rect2(middle.x - 130, hud.size.y - 92, 260, 64) }
	var buttons: Dictionary[String, Rect2] = { "PAUSE": Rect2(hud.size.x - 128, 20, 64, 64), "CAR": Rect2(middle.x - 90, 20, 180, 36) }
	if Driving.needs_respawn(cars[0]):
		buttons["BACK"] = Rect2(middle.x - 150, 64, 300, 56)
	return buttons


func _press(button: String) -> void:
	match button:
		"PAUSE": _pause(true)
		"RESUME": _pause(false)
		"RESTART", "RACE AGAIN": _start_race()
		"CAR": _change_car()
		"BACK": Driving.respawn(cars[0], track)


func _pressed(zone: String) -> bool:
	return zone in touches.values()


func _input(event: InputEvent) -> void:
	if event is InputEventKey and not event.echo:
		_key(event.keycode, event.pressed)
	elif event is InputEventScreenTouch and not event.pressed:
		touches.erase(event.index)
	elif event is InputEventScreenTouch or event is InputEventScreenDrag:
		if event is InputEventScreenTouch:
			var buttons := _buttons()
			for button in buttons:
				if buttons[button].grow(10).has_point(event.position):
					_press(button)
					return
		var zone := _zone(event.position)
		if zone == "":
			touches.erase(event.index)
			return
		touched = true
		if zone.begins_with("N") and not str(touches.get(event.index, "")).begins_with("N"):
			want_boost = true
		touches[event.index] = zone


## The same controls on a computer: arrows or A and D, space for nitro, C car, R way back,
## P or Escape pause, Enter for the big button on the screen.
func _key(key: Key, down: bool) -> void:
	var side: String = { KEY_LEFT: "L", KEY_A: "L", KEY_RIGHT: "R", KEY_D: "R" }.get(key, "")
	if side != "":
		touched = true
		if down:
			touches[key] = side
		else:
			touches.erase(key)
	elif down and key == KEY_SPACE:
		touched = true
		want_boost = true
	elif down:
		var buttons := _buttons()
		for button: String in { KEY_C: ["CAR"], KEY_R: ["BACK"], KEY_P: ["PAUSE", "RESUME"], KEY_ESCAPE: ["PAUSE", "RESUME"], KEY_ENTER: ["RESUME", "RACE AGAIN"] }.get(key, []):
			if buttons.has(button):
				_press(button)
				return


# ---------- Drawing ----------

func _process(delta: float) -> void:
	clock += delta
	var f := Engine.get_physics_interpolation_fraction()
	for i in CARS:
		var car := cars[i]
		var p := previous[i].lerp(Vector4(car.x, car.height, car.z, car.heading), f)
		var node := nodes[i]
		var root: Node3D = node.root
		root.position = Vector3(p.x, p.y + 0.1, p.z)
		var pitch := lerpf(root.rotation.x, -atan2(car.climb, maxf(car.speed(), 10.0)), 1.0 - exp(-14.0 * delta))
		root.rotation = Vector3(pitch, PI / 2.0 - p.w, clampf(-car.slip * 0.14, -0.1, 0.1))
		for w in 4:
			var hub: Node3D = node.wheels[w]
			hub.rotation = Vector3(hub.rotation.x + car.speed() * delta / node.radius, clampf(car.slip * 0.6, -0.5, 0.5) if w > 1 else 0.0, 0)
		var drifting := not car.in_air and absf(car.slip) > 0.15 and car.speed() > 12.0
		if not race.has_started():
			continue
		node.smoke.emitting = drifting
		var crowd := 0.0 # Cars close by: their smoke adds up, so each puff lives shorter.
		for other in cars:
			crowd += clampf(1.5 - Vector2(other.x - car.x, other.z - car.z).length() / 20.0, 0.0, 1.0)
		node.smoke.speed_scale = minf(1.0 + 0.4 * (crowd - 1.0), 2.2) # The car itself counts as 1.
		node.smoke.amount_ratio = 1.0 / node.smoke.speed_scale
		node.jet.emitting = car.boost_left > 0.0
		node.flame.emitting = car.boost_left > 0.0
		node.dirt.emitting = car.off_road and not car.in_air and car.speed() > 10.0
		_mark(node, drifting)
	skid_material.set_shader_parameter("now", _skid_time())
	show_stats -= delta
	for bird in birds:
		var c: Vector4 = bird.get_meta("circle")
		var a := c.w + clock * 0.25
		bird.position = Vector3(c.x + cos(a) * c.z, 31, c.y + sin(a) * c.z)
		bird.rotation.y = -a
		var flap := sin(clock * 9.0 + c.w) * 0.5
		bird.get_child(0).rotation.z = -flap
		bird.get_child(1).rotation.z = flap
	var me := cars[0]
	var target: Vector3 = nodes[0].root.position + Vector3(me.vx, 0, me.vz) * LOOK_AHEAD
	focus = focus.lerp(target, 1.0 - exp(-5.0 * delta))
	camera.position = focus + CAMERA_OFFSET
	camera.look_at(focus)
	leaves.position = focus + Vector3(0, 16, 0)
	hud.queue_redraw()


func _draw_hud() -> void:
	if race.has_finished(0):
		_draw_results()
	else:
		_draw_race()
	if race.time < 0.8 and not paused: # 3, 2, 1, GO: each one shrinks into place.
		var word := "GO!" if race.has_started() else str(ceili(-race.time))
		var part := fposmod(race.time, 1.0)
		_centred(word, Vector2(hud.size.x / 2, hud.size.y * 0.42), roundi(lerpf(230.0, 150.0, minf(1.0, part * 4.0))), Color(AMBER if race.has_started() else Color.WHITE, 1.0 - smoothstep(0.7, 1.0, part)))
	if paused:
		hud.draw_rect(Rect2(Vector2.ZERO, hud.size), Color(0.1, 0.11, 0.14, 0.55))
		_centred("PAUSED", hud.size / 2 - Vector2(0, 80), 60)
	for button: String in ["RESUME", "RESTART", "RACE AGAIN"]:
		if _buttons().has(button):
			var box := _buttons()[button]
			hud.draw_rect(box, Color(0.1, 0.11, 0.14, 0.8) if button == "RESTART" else RED)
			_centred(button, box.get_center() + Vector2(0, 11), 30)


## Over the race, which goes on: places and times, filled in as the others finish.
func _draw_results() -> void:
	const ROW_HEIGHT := 46.0
	var order := race.order(cars, track)
	var panel := Rect2(hud.size.x / 2 - 340, 40, 680, 116 + CARS * ROW_HEIGHT)
	hud.draw_rect(panel, Color(0.1, 0.11, 0.14, 0.62))
	var left := panel.position.x + 28
	_place_text(order.find(0), Vector2(left, 96), 60, AMBER)
	_text("BEST LAP", Vector2(left + 350, 90), 18, Color(1, 1, 1, 0.7))
	_text("TIME", Vector2(left + 510, 90), 18, Color(1, 1, 1, 0.7))
	for place in CARS:
		var i := order[place]
		var y := 146.0 + place * ROW_HEIGHT
		if i == 0:
			hud.draw_rect(Rect2(panel.position.x, y - 33, panel.size.x, ROW_HEIGHT), Color(1, 1, 1, 0.16))
		_text(str(place + 1), Vector2(left, y), 28)
		hud.draw_rect(Rect2(left + 44, y - 22, 24, 24), PAINTS[i])
		var model := my_model if i == 0 else i % Cars.LIST.size()
		_text(Cars.LIST[model].name + ("  (YOU)" if i == 0 else ""), Vector2(left + 84, y), 26)
		_text(_clock(race.best_laps[i]), Vector2(left + 350, y), 26)
		_text(_clock(race.finishes[i]), Vector2(left + 510, y), 26)


## Faint arrows and nitro buttons that light up when touched, plus lap, times, map and boost.
func _draw_race() -> void:
	var size := hud.size
	var car := cars[0]
	var ready := car.nitro >= 1.0 and car.boost_left == 0.0
	for side: String in ["L", "R"]:
		var d := -1.0 if side == "L" else 1.0
		var at := Vector2(size.x / 2 + d * (size.x / 2 - 110), size.y - 95)
		var arrow: PackedVector2Array = [Vector2(40, 0), Vector2(2, -34), Vector2(2, -14), Vector2(-34, -14), Vector2(-34, 14), Vector2(2, 14), Vector2(2, 34)]
		hud.draw_colored_polygon(Transform2D(0, Vector2(d, 1), 0, at) * arrow, Color(1, 1, 1, 0.65 if _pressed(side) else 0.25))
		var nitro := at - Vector2(0, 165)
		var tone := Color(AMBER, 0.75) if ready else Color(1, 1, 1, 0.25)
		if _pressed("N" + side):
			tone.a = 1.0
		hud.draw_circle(nitro, 36, Color(tone, tone.a * 0.3))
		hud.draw_arc(nitro, 36, 0, TAU, 40, tone, 4.0, true)
		_text("N", nitro + Vector2(-13, 13), 36, tone)

	# Boost: full segments are amber, the one that is charging is red.
	for n in 3:
		var corner := Vector2(size.x / 2 - 159 + n * 108, size.y - 36)
		var fill := clampf(car.nitro - n, 0.0, 1.0)
		_pill(corner, 102, Color(1, 1, 1, 0.3))
		if fill > 0.12: # Shorter than its own round ends otherwise.
			_pill(corner, 102 * fill, AMBER if fill == 1.0 else RED)

	hud.draw_rect(Rect2(64, 20, 84, 84), RED)
	_centred("LAP", Vector2(106, 44), 20)
	_centred("%d/%d" % [race.lap(0, cars, track), Race.LAPS], Vector2(106, 90), 38)
	hud.draw_rect(Rect2(148, 20, 178, 52), Color(0.1, 0.11, 0.14, 0.6))
	_text(_clock(race.lap_time(0)), Vector2(162, 58), 34)
	hud.draw_rect(Rect2(148, 72, 178, 32), Color(0.1, 0.11, 0.14, 0.42))
	_text("BEST " + _clock(best), Vector2(162, 95), 20)
	hud.draw_rect(Rect2(64, 104, 262, 52), Color(0.1, 0.11, 0.14, 0.6))
	_place_text(shown_place, Vector2(80, 148), 50, AMBER if shown_place == 0 else Color.WHITE)
	_text("of %d" % CARS, Vector2(162, 146), 22, Color(1, 1, 1, 0.7))

	# Tap the name to change car; its values show for a while.
	var middle := size.x / 2
	var tuning := tunings[0]
	hud.draw_rect(Rect2(middle - 90, 20, 180, 36), Color(0.1, 0.11, 0.14, 0.6))
	_text(Cars.LIST[my_model].name, Vector2(middle - 78, 46), 22)
	hud.draw_colored_polygon([Vector2(middle + 66, 28), Vector2(middle + 78, 38), Vector2(middle + 66, 48)], AMBER)
	if Driving.needs_respawn(car):
		var reason := "CHECKPOINT MISSED" if car.missed else "OFF THE ROUTE" if car.strayed > Driving.TOO_FAR else "STUCK"
		hud.draw_rect(Rect2(middle - 150, 64, 300, 56), RED)
		_centred(reason, Vector2(middle, 88), 22)
		_centred("tap here to go back", Vector2(middle, 110), 16)
	elif show_stats > 0.0:
		hud.draw_rect(Rect2(middle - 90, 56, 180, 8 + 20 * STATS.size()), Color(0.1, 0.11, 0.14, 0.42))
		for n in STATS.size():
			var values := Cars.LIST.map(func(c: Dictionary) -> float: return Cars.tuning(c).get(STATS[n][1]))
			var part: float = 0.25 + 0.75 * inverse_lerp(values.min(), values.max(), tuning.get(STATS[n][1]))
			_text(STATS[n][0], Vector2(middle - 78, 76 + n * 20), 13)
			hud.draw_rect(Rect2(middle, 66 + n * 20, 78, 8), Color(1, 1, 1, 0.25))
			hud.draw_rect(Rect2(middle, 66 + n * 20, 78 * part, 8), AMBER)

	var pause := _buttons()["PAUSE"] if not paused else Rect2(size.x - 128, 20, 64, 64)
	hud.draw_rect(pause, Color(0.1, 0.11, 0.14, 0.6))
	for x: float in [19.0, 36.0]:
		hud.draw_rect(Rect2(pause.position + Vector2(x, 17), Vector2(9, 30)), Color.WHITE)

	# The whole track with every car on it, top right.
	var to_map := Transform2D(0, Vector2.ONE * 0.27, 0, Vector2(size.x - 324, 0))
	hud.draw_polyline(to_map * outline, Color(0.1, 0.11, 0.14, 0.5), 9.0, true)
	hud.draw_polyline(to_map * outline, Color(1, 1, 1, 0.8), 4.0, true)
	var passed := track.gates[posmod(car.progress, track.gates.size())]
	var next := track.key_gates.find_custom(func(i: int) -> bool: return i > passed)
	var gate := track.key_gates[maxi(next, 0)] # The next key gate, or the finish.
	var across := Vector2.from_angle(track.direction(gate) + PI / 2.0) * 9.0
	var on_map := to_map * outline[gate]
	hud.draw_line(on_map - across, on_map + across, AMBER, 9.0 if car.missed else 5.0)
	for i in range(CARS - 1, -1, -1):
		var spot := to_map * Vector2(cars[i].x, cars[i].z)
		hud.draw_circle(spot, 8.0 if i == 0 else 5.0, Color.WHITE)
		hud.draw_circle(spot, 6.0 if i == 0 else 3.5, PAINTS[i])


func _pill(corner: Vector2, width: float, color: Color) -> void:
	var box := StyleBoxFlat.new()
	box.bg_color = color
	box.set_corner_radius_all(8)
	hud.draw_style_box(box, Rect2(corner, Vector2(width, 16)))


func _text(text: String, at: Vector2, font_size: int, color := Color.WHITE) -> void:
	hud.draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)


## A big number with small letters: 1st, 2nd...
func _place_text(place: int, at: Vector2, font_size: int, color: Color) -> void:
	var number := str(place + 1)
	_text(number, at, font_size, color)
	_text(["st", "nd", "rd"][place] if place < 3 else "th", at + Vector2(font.get_string_size(number, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x + 2, 0), roundi(font_size * 0.45), color)


func _centred(text: String, at: Vector2, font_size: int, color := Color.WHITE) -> void:
	_text(text, at - Vector2(font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x / 2, 0), font_size, color)


func _clock(seconds: float) -> String:
	if seconds == INF:
		return "-:--.--"
	return "%d:%05.2f" % [int(seconds) / 60, fmod(seconds, 60.0)]
