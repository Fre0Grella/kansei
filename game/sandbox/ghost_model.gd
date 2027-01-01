extends "res://sandbox/car_model.gd"
## The car of a ghost: one pale colour that can be seen through, its nitro flame too, but without smoke, marks or shadow.

const COLOR := Color("73859c")
const OPACITY := 0.34

var mist := StandardMaterial3D.new()


func _init(model: Dictionary) -> void:
	super(model, COLOR)
	mist.albedo_color = COLOR
	mist.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	flame.material_override = mist
	for part: MeshInstance3D in find_children("*", "MeshInstance3D", true, false):
		part.material_override = mist
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Fades out where it would cover the player, as on the grid.
func haunt(ghost: Ghost, seconds: float, player: Vector3) -> void:
	visible = seconds < ghost.time
	var at := ghost.at(seconds)
	var ahead := ghost.at(seconds + 1.0 / Ghost.RATE) - at
	position = Vector3(at.x, at.y + 0.1, at.z)
	rotation = Vector3(-atan2(ahead.y, maxf(Vector2(ahead.x, ahead.z).length(), 0.3)), PI / 2.0 - at.w, 0.0)
	mist.albedo_color.a = OPACITY * smoothstep(1.5, 6.0, position.distance_to(player))
	flame.emitting = mist.albedo_color.a > 0.0 and ghost.is_boosting(seconds)
