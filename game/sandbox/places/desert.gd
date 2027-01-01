extends "res://sandbox/world.gd"
## The red desert as it looks. Each place has its own script. Design: docs/design/desert.md

var pumps: Array[Node3D] = [] # Oil pumps at work: each holds its beam, its rods and its cranks.


func _map() -> Track:
	return DesertTrack.new()


func _init() -> void:
	rock_tint = Color(1.28, 0.86, 0.66)


func _ready() -> void:
	_build_land(Color("7d756c"))
	preload("res://sandbox/places/oil_field.gd").build(self)
	preload("res://sandbox/places/desert_town.gd").build(self)
	preload("res://sandbox/places/desert_land.gd").build(self) # Last: plants keep off what the others placed.
	biomes.clear()


func _trail_half(i: int) -> float:
	return 4.8 + 0.3 * sin(i * 0.9) + 0.25 * sin(i * 2.3)


## Of the road at segment i: 0 asphalt, 1 the dirt of the oil field.
func _surface(i: int) -> float:
	return smoothstep(108.0, 118.0, i) * smoothstep(222.0, 212.0, i)


func _face_color(color: Color, _middle: Vector3, _normal: Vector3) -> Color:
	return color


func _biomes(_at: Vector3) -> Dictionary:
	return { "sand": 1.0 }


func _ground_color(_at: Vector3, _biome: Dictionary) -> Color:
	return Color("a5794f")


## The cranks turn, and the rods between them and the end of the beam make it nod.
func _process(delta: float) -> void:
	const END := Vector2(-3.2, 0.1) # Of the beam, from its bearing.
	const CRANK := 0.9
	super(delta)
	for pump in pumps:
		var turn := clock * 1.7 + pump.position.x
		var tilt := -asin(sin(turn) * CRANK / -END.x)
		var end := Vector2(0, 5.2) + END.rotated(tilt)
		var pin := Vector2(END.x, 1.9) + Vector2.from_angle(turn) * CRANK
		pump.get_child(0).rotation.z = tilt
		pump.get_child(1).position = Vector3(end.x, end.y, 0)
		pump.get_child(1).rotation.z = (pin - end).angle() + PI / 2.0
		pump.get_child(2).rotation.z = turn
