extends MultiMeshInstance3D
## Tyre marks on the ground, one straight piece at a time. They fade by themselves.

const PIECES := 6000 # Enough for 8 cars; the oldest is replaced after it has faded.
const CLOCK := 240.0 # Birth times wrap here: the phone stores them with 16 bits.

var now := 0.0
var next := 0
var paint := ShaderMaterial.new()


func _init() -> void:
	paint.shader = preload("res://sandbox/skid.gdshader")
	paint.set_shader_parameter("clock", CLOCK)
	var piece := PlaneMesh.new()
	piece.size = Vector2.ONE
	piece.material = paint
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_custom_data = true
	multimesh.mesh = piece
	multimesh.instance_count = PIECES
	for i in PIECES: # Hidden until used.
		multimesh.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ZERO), Vector3.ZERO))
	custom_aabb = AABB(Vector3(-50, -10, -50), Vector3(2550, 60, 700)) # Both maps.
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _process(delta: float) -> void:
	now = fmod(now + delta, CLOCK)
	paint.set_shader_parameter("now", now)


func lay(from: Vector3, to: Vector3) -> void:
	var along := to - from
	var across := along.cross(Vector3.UP).normalized() * 0.26
	multimesh.set_instance_transform(next, Transform3D(Basis(across, Vector3.UP, along), (from + to) / 2.0))
	multimesh.set_instance_custom_data(next, Color(now, 0, 0))
	next = (next + 1) % PIECES
