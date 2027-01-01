extends "res://sandbox/world.gd"
## The red desert as it looks. Each place has its own script. Design: docs/design/desert.md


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
