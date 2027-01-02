extends Node3D
## The sawmill valley as it looks: ground, water, buildings, props and plants.
## Props that a car can hit are added to the track.

const LEAVES: Array[Color] = [Color("5d6a35"), Color("6f7440"), Color("80693c"), Color("754e33")]
const VIVID := 1.15 # Saturation of every colour.
const FAR := 40.0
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
	"plane": [Vector3(0, -2.4, 1.6), Vector3(0, 0.4, 1.0), Vector3(0, 3, 0.9), Vector3(-3.4, -1.4, 1.2), Vector3(3.4, -1.4, 1.2)], "windsock": [Vector3(0, 0, 0.4)],
	# Sawmill, meadow and wood.
	"grapple": [Vector3(0, 0, 2.4)], "gantry": [Vector3(-14.4, 0, 1.4), Vector3(14.4, 0, 1.4)],
	"grandstand": [Vector3(-3.6, 0, 2.8), Vector3(0, 0, 2.8), Vector3(3.6, 0, 2.8)],
	"boards": [Vector3(-1.5, 0, 1.6), Vector3(1.5, 0, 1.6)], "forklift": [Vector3(0, 0, 1.4)],
	"logtruck": [Vector3(-4.5, 0, 1.5), Vector3(-1.5, 0, 1.5), Vector3(1.5, 0, 1.5), Vector3(5, 0, 1.5)],
	"wagon": [Vector3(-1.3, 0, 1.4), Vector3(1.3, 0, 1.4)], "tractor": [Vector3(-0.6, 0, 1.2), Vector3(1, 0, 0.9)],
	"shrine": [Vector3(0, 0, 0.9)], "logs": [Vector3(0, -4.5, 2.4), Vector3(0, 0, 2.4), Vector3(0, 4.5, 2.4)], "camp": [Vector3(-1.8, -1.5, 2.2)], "hide": [Vector3(0, 0, 2.0)],
	"leaner": [Vector3(0, 0, 1.2), Vector3(4.2, -0.9, 0.7)], "arch": [Vector3(-7.6, 0, 0.9), Vector3(7.6, 0, 0.9)],
	# Oil field, railway and mesa.
	"pumpjack": [Vector3(-4.6, 0, 1.3), Vector3(-2.6, 0, 1.3), Vector3(0, 0, 1.5), Vector3(3.7, 0, 0.9)],
	"oiltank": [Vector3(0, 0, 4.7)], "separator": [Vector3(-3.3, 0, 1.9), Vector3(0, 0, 1.9), Vector3(3.3, 0, 1.9)],
	"flare": [Vector3(0, 0, 1.9)], "piperack": [Vector3(-13, 0, 1.3), Vector3(13, 0, 1.3)],
	"oillorry": [Vector3(-4.2, 0, 1.3), Vector3(-1.7, 0, 1.3), Vector3(1, 0, 1.3), Vector3(4.2, 0, 1.2)],
	"tankwagon": [Vector3(0, -4, 1.6), Vector3(0, -1.4, 1.6), Vector3(0, 1.4, 1.6), Vector3(0, 4, 1.6)],
	"diesel": [Vector3(0, -4, 1.6), Vector3(0, -1.4, 1.6), Vector3(0, 1.4, 1.6), Vector3(0, 4, 1.6)],
	"crossing": [Vector3(0, 0, 0.7)], "loadingrack": [Vector3(0, -6.4, 1), Vector3(0, 0, 1), Vector3(0, 6.4, 1)],
	"derrick": [Vector3(0, 0, 5.2), Vector3(0, 6.5, 2.4)], "pipefoot": [Vector3(0, 0, 0.7)],
	# Town and highway of the desert.
	"diner": [Vector3(-4.9, 0, 3.6), Vector3(-2.5, 0, 3.6), Vector3(0, 0, 3.6), Vector3(2.5, 0, 3.6), Vector3(4.9, 0, 3.6)],
	"dinersign": [Vector3(-1.5, 0, 0.5), Vector3(1.5, 0, 0.5)],
	"motel": [Vector3(-5, -1.6, 3.6), Vector3(-1, -1.6, 3.6), Vector3(3, -1.6, 3.6), Vector3(7, -1.6, 3.6), Vector3(11, -1.6, 3.6), Vector3(-10.6, 0, 4.2)],
	"motelsign": [Vector3(0.2, 0, 1.2), Vector3(2, 0, 0.6)],
	"station": [Vector3(-4.2, -4.1, 3.1), Vector3(-1.2, -4.1, 3.1), Vector3(1.8, -4.1, 3.1), Vector3(-0.6, 5.1, 0.6), Vector3(1.9, 5.1, 0.6), Vector3(-3, 2.7, 0.8), Vector3(4.4, 2.7, 0.8), Vector3(5.2, -1.3, 0.9)],
	"garage": [Vector3(-2.8, -2.6, 2.9), Vector3(2.8, -2.6, 2.9), Vector3(-2.8, 2.6, 2.9), Vector3(2.8, 2.6, 2.9), Vector3(6.9, 4.2, 1.5), Vector3(-7.8, -2.6, 1), Vector3(-7.8, 1.2, 1)],
	"startarch": [Vector3(0, 12.6, 1.3), Vector3(0, -12.9, 1.3), Vector3(-3.4, -11.9, 0.3), Vector3(3.4, -11.9, 0.3)], "watertower": [Vector3(0, 0, 3)],
	"bleachers": [Vector3(-4, 0, 2.4), Vector3(0, 0, 2.4), Vector3(4, 0, 2.4)], "pole": [Vector3(0, 0, 0.4)], "oldcar": [Vector3(0, -1.4, 1.1), Vector3(0, 1.4, 1.1)],
	"oldpickup": [Vector3(0, -1.4, 1.1), Vector3(0, 1.4, 1.1)], "billboard": [Vector3(-3.6, -1, 0.8), Vector3(0, -1, 0.8), Vector3(3.6, -1, 0.8)],
	"arrowsign": [Vector3(0.6, -0.2, 0.5), Vector3(2.2, -0.2, 0.5)], "snake": [Vector3(0, 0, 5.2)],
	"lookout": [Vector3(0, -0.3, 3.6), Vector3(-4.2, 1.2, 1.6), Vector3(4.2, 1.2, 1.6)], "pool": [Vector3(-2.2, 0, 3.4), Vector3(2.2, 0, 3.4)],
	"caravan": [Vector3(-1.6, 0, 1.3), Vector3(0, 0, 1.3), Vector3(1.6, 0, 1.3)], "adobe": [Vector3(-1.6, 0, 3.2), Vector3(3.1, -0.5, 2.3)], "parasol": [Vector3(0, 0, 0.6)],
	"kiosk": [Vector3(-1.9, 0, 0.8), Vector3(0, 0, 0.8), Vector3(1.7, 0, 0.8)],
	"ghoststation": [Vector3(-1.5, -2.8, 2.6), Vector3(2.5, -2.8, 2.6), Vector3(-0.9, 4.3, 0.6), Vector3(1.5, 4.3, 0.6), Vector3(-3.6, 1.3, 0.3), Vector3(-3.6, 4.5, 0.3), Vector3(3.8, 1.3, 0.3), Vector3(3.8, 4.5, 0.3), Vector3(-5.7, 3.6, 0.5)],
	# Desert.
	"saguaro": [Vector3(0, 0, 0.6)], "joshua": [Vector3(0, 0, 0.5)], "snag": [Vector3(0, 0, 0.4)],
	"boulder": [Vector3(-0.7, 0, 1.4), Vector3(0.7, 0, 1.4)], "hoodoo": [Vector3(0, 0, 1.9)], "rubble": [Vector3(-0.9, 0, 1.3), Vector3(1.4, 0, 1.2)],
	"ledge": [Vector3(-3, 0, 1.7), Vector3(0, 0, 1.7), Vector3(2.8, 0, 1.7)], "stonearch": [Vector3(-16, 0, 3.3), Vector3(15.8, 0, 3.1)],
}
const HOUSE_PAINT := {
	"house": [{ "wall": Color("b5ab95"), "roof": Color("6b382b") }, { "wall": Color("a08a62"), "roof": Color("4b4a4c"), "plank": Color("6e5238") }],
	"farmhouse": [{ "wall": Color("b3a88f"), "roof": Color("57342b") }, { "wall": Color("9f8f7c"), "roof": Color("744331"), "plank": Color("a3957d") }],
	"shop": [{ "wall": Color("a87e55"), "roof": Color("4b4a4c") }, { "wall": Color("8f9a8a"), "roof": Color("6b382b"), "cloth": Color("35584f") }],
	"barn": [{ "roof": Color("5d3b2c") }, { "roof": Color("55504a"), "plank": Color("6a3a2b") }],
	"cottage": [{ "wall": Color("b9ad94"), "roof": Color("744331") }, { "wall": Color("a8876f"), "roof": Color("4f4c4b") }],
}

var track := _map()
var outline: PackedVector2Array # The track, for the road and the map.
var birds: Array[Node3D] = []
var clock := 0.0
var built := 0.0 # Part that is ready, for the loading screen.
var rock_layers := PackedVector3Array([ # Of bare rock, from below, in linear colours.
	Vector3(0.47, 0.40, 0.31), Vector3(0.42, 0.355, 0.28), Vector3(0.50, 0.43, 0.33), Vector3(0.445, 0.385, 0.315),
	Vector3(0.47, 0.40, 0.31), Vector3(0.42, 0.355, 0.28), Vector3(0.50, 0.43, 0.33), Vector3(0.445, 0.385, 0.315),
])
var road_look: Dictionary[String, Color] = {} # Uniforms of the road shader that differ from the valley.
var taken: Array[Vector2] = [] # Placed props.
var road_gaps := PackedFloat32Array() # Metres from each ground point to the road edge, at most FAR.
var biomes := {} # Ground point (column, row) -> what _biomes() says there.
var patches := _noise(0.012) # Bends the borders of the biomes and gathers plants in groups.


static func _vivid(color: Color) -> Color:
	color.s = minf(1.0, color.s * VIVID)
	return color


static func _matte(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = _vivid(color)
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.roughness = 1.0
	m.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m


## Car paint, glass and rims: they mirror the sky.
static func _glossy(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = _vivid(color)
	m.metallic = 0.15
	m.roughness = 0.5
	return m


static func _noise(frequency: float) -> FastNoiseLite:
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


## Where the road has no surface.
func _is_bare(i: int) -> bool:
	return track.is_over_river(i)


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
		if closed and (_is_bare(i) or _is_bare((i + 1) % last)):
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


func _map() -> Track:
	return Track.new()


## Half the trail as it is drawn: a footpath, narrower than what cars may use, that opens at both ends.
func _trail_half(i: int) -> float:
	return 1.45 + 0.3 * sin(i * 0.9) + 0.25 * sin(i * 2.3) + 2.6 * maxf(smoothstep(22.0, 17.0, i), smoothstep(65.0, 69.0, i))


## The ground, the road and the trail.
func _build_land(trail: Color) -> void:
	for i in track.count + 1:
		outline.append(Vector2(track.xs[i % track.count], track.zs[i % track.count]))
	_build_ground()
	var road := ShaderMaterial.new()
	road.shader = preload("res://sandbox/road.gdshader")
	for part in road_look:
		road.set_shader_parameter(part, road_look[part])
	var middle := PackedVector2Array(outline)
	_add_mesh(_way(middle, track.halves + PackedFloat64Array([track.halves[0]]), 0.1), road)
	middle = PackedVector2Array(track.path.map(func(p: Vector3) -> Vector2: return Vector2(p.x, p.y)))
	var halves := PackedFloat64Array()
	for i in middle.size():
		halves.append(_trail_half(i))
	_add_mesh(_way(middle, halves, 0.06), _matte(trail))


## Everything but the track. It takes seconds, so it may run in a thread, before the world enters the scene.
func build() -> void:
	_build_land(Color("62523e"))
	_build_structures()
	preload("res://sandbox/places/quarry.gd").build(self)
	preload("res://sandbox/places/village.gd").build(self)
	preload("res://sandbox/places/sawmill.gd").build(self)
	preload("res://sandbox/places/road_details.gd").build(self)
	built = 0.55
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
			return _spot(Vector3(at.x, track.terrain(at.x, at.y) - 0.2, at.y), rng, 0.7, 1.5)), { "leaf": Color("37482f").lerp(Color("4a5a34"), k / 6.0) }, false) # Track has made them solid.
	_build_brush(rng)
	var wood := Rect2(14, 110, 240, 240)
	var village := Rect2(20, 20, 300, 120)
	var east := Rect2(400, 20, 245, 220)
	var world_area := Rect2(18, 18, 627, 426)
	_scatter("pine", 330, rng, 1.0, 1.8, "wood", wood, 3.0, 3.4, Color("37482f"))
	_scatter("bush", 90, rng, 0.6, 1.1, "wood", wood, 1.5, 1.6, Color("4c5530"))
	_scatter("tuft", 260, rng, 0.8, 1.5, "wood", wood, 0.6, 0.0, Color("5f6336"))
	built = 0.75
	# Broad trees in groves around the village and the mill, and in the meadows.
	for color in LEAVES:
		_scatter("tree", 16, rng, 0.9, 1.4, "village", village, 5.0, 5.0, color)
		_scatter("tree", 34, rng, 0.9, 1.5, "meadow", world_area, 5.0, 4.5, color)
		_scatter("tree", 10, rng, 0.9, 1.5, "meadow", east, 5.0, 4.5, color)
	_scatter("bush", 60, rng, 0.6, 1.0, "village", village, 1.5, 1.8, Color("56682f"))
	_scatter("bush", 200, rng, 0.6, 1.2, "meadow", world_area, 1.5, 1.8, Color("5c6432"))
	_scatter("tuft", 560, rng, 0.8, 1.6, "meadow", world_area, 0.6, 0.0, Color("69703a"))
	built = 0.9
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
	biomes.clear() # 42 MB, needed only to scatter plants.


## The same triangles the cars drive on, in chunks so that only the visible ones are drawn.
func _build_ground() -> void:
	const CHUNK := 28
	const OUTSIDE := 14
	_measure_road_gaps()
	var material := ShaderMaterial.new()
	material.shader = preload("res://sandbox/ground.gdshader")
	material.set_shader_parameter("layers", rock_layers)
	for left in range(-OUTSIDE, track.columns + OUTSIDE, CHUNK):
		built = 0.35 * inverse_lerp(-OUTSIDE, track.columns + OUTSIDE, left)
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
					st.set_normal(normal)
					st.set_color(_face_color(color, middle, normal))
					for k: int in face:
						st.add_vertex(points[k])
			_add_mesh(st.commit(), material, true)


## The dam is of field stones.
func _face_color(color: Color, middle: Vector3, normal: Vector3) -> Color:
	if normal.z > 0.35 and middle.z > Track.DAM_Z and middle.z < 140.0:
		var dam := smoothstep(Track.LAKE_HALF + 4.0, Track.RIVER_HALF + 4.0, absf(middle.x - track.river_x(middle.z)))
		color = color.lerp(Color("8a7f6b") * (1.0 if normal.z > 0.6 else 0.8), dam * color.a)
		color.a *= 1.0 - dam
	return color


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
		if prop in ["tree", "pine", "saguaro", "joshua"] and minf(_road_gap(x, z - 5.0), _road_gap(x, z - 9.0)) < 1.0: # It would hide the road.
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


static func _spot(at: Vector3, rng: RandomNumberGenerator, small: float, large: float) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * rng.randf_range(small, large)), at)


## Places a prop and keeps the scattered plants and stones off it.
func _put(prop: String, spots: Array, paint := {}) -> void:
	for spot: Transform3D in spots:
		for circle: Vector3 in SOLID.get(prop, [Vector3.ZERO]):
			var at := spot * Vector3(circle.x, 0, circle.y)
			taken.append(Vector2(at.x, at.z))
	_place(prop, spots, paint)


## Draws a prop at every spot and, if `solid`, adds it to the obstacles of the track. `paint` gives parts a colour, by the
## start of their name.
func _place(prop: String, spots: Array, paint := {}, solid := true) -> void:
	for spot: Transform3D in spots if solid else []:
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


## Spectators in the four rows of a grandstand.
static func _seated(stand: Transform3D, rng: RandomNumberGenerator) -> Array:
	var people: Array = []
	for row in 4:
		for seat in 9:
			if rng.randf() < 0.8:
				people.append(stand * Transform3D(Basis(Vector3.UP, rng.randf_range(-0.4, 0.4)), Vector3(-4.6 + seat * 1.15, 1.08 + row * 0.75, 1.9 - row * 1.4)))
	return people


## Spectators, in shirts of several colours.
func _place_people(people: Array) -> void:
	const SHIRTS: Array[Color] = [Color("b23a2a"), Color("2f5d86"), Color("d3a233"), Color("4b7a4a")]
	for n in SHIRTS.size():
		var some := range(n, people.size(), SHIRTS.size()).map(func(k: int) -> Transform3D: return people[k] * Transform3D(Basis.from_scale(Vector3.ONE * 1.2), Vector3.ZERO))
		_place("person", some, { "shirt": SHIRTS[n] })


## Marks a key gate. Cars drive through it.
func _build_flag(at: Vector3) -> void:
	_place("pennant", [Transform3D(Basis(), at)])


static func _within(root: Node3D, node: Node3D) -> Transform3D:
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


func _process(delta: float) -> void:
	clock += delta
	for bird in birds:
		var c: Vector4 = bird.get_meta("circle")
		var a := c.w + clock * 0.25
		bird.position = Vector3(c.x + cos(a) * c.z, 31, c.y + sin(a) * c.z)
		bird.rotation.y = -a
		var flap := sin(clock * 9.0 + c.w) * 0.5
		bird.get_child(0).rotation.z = -flap
		bird.get_child(1).rotation.z = flap
