extends Node3D
## A car as it looks: body, wheels, smoke, flame and the marks it leaves. It only reads the CarState.

const World := preload("res://sandbox/world.gd")
const Effects := preload("res://sandbox/effects.gd")
const TyreMarks := preload("res://sandbox/tyre_marks.gd")

## The first eight are also those of the bots.
const PAINTS: Array[Color] = [
	Color("8e1c17"), Color("b58a35"), Color("1f3f6b"), Color("c9c7c0"),
	Color("2b5344"), Color("4b4358"), Color("9c5330"), Color("2b2d31"),
	Color("6f8fa8"), Color("2f6a70"), Color("76803a"), Color("a0606c"),
]
const MARK_STEP := 1.5 # Metres.

var radius: float
var wheels: Array[Node3D] = []
var painted: Array[MeshInstance3D] = []
var marks: Array[Vector3] = [Vector3.INF, Vector3.INF] # Where the open piece of each rear wheel starts.
var smoke: GPUParticles3D
var jet: GPUParticles3D
var flame: GPUParticles3D
var dirt: GPUParticles3D
var sparks: GPUParticles3D
var landing: GPUParticles3D
var confetti: GPUParticles3D


func _init(model: Dictionary, color: Color) -> void:
	radius = model.wheel
	var middle: float = (model.axles.x + model.axles.y) / 2.0
	var body: Node3D = load("res://assets/cars/%s.glb" % model.model).instantiate()
	body.position.z = -middle
	add_child(body)
	_cover(body)
	for axle: float in [model.axles.x, model.axles.y]:
		for x: float in [-0.83, 0.83]:
			var hub := Node3D.new()
			hub.position = Vector3(x, radius, axle - middle)
			add_child(hub)
			var wheel: Node3D = load("res://assets/cars/wheel.glb").instantiate()
			wheel.rotation.y = PI if x < 0 else 0.0
			wheel.scale = Vector3.ONE * radius / 0.34
			_cover(wheel)
			hub.add_child(wheel)
			wheels.append(hub)
	paint(color)
	smoke = Effects.fading(Effects.particles(self, [Color("9c9a97"), Color("868482")], 15, 0.7, 2.1, Vector3(0, 0.3, -2.5)))
	jet = Effects.fading(Effects.particles(self, [Color("9a9794"), Color("6f6c6b")], 8, 0.45, 1.2, Vector3(0, 0.5, -3.4)))
	flame = Effects.flames(self, Vector3(0, 0.5, -2.1))
	dirt = Effects.flakes(self, [Color("4c5a2b"), Color("6b5a45"), Color("4d4033")], 50, 0.7, 0.55, Vector3(0, 0.2, -1.5), 5.0)
	sparks = Effects.burst(Effects.flakes(self, [Color("fff3b0"), Color("ffb02e")], 22, 0.45, 0.28, Vector3(0, 0.6, 1.4), 11.0))
	landing = Effects.burst(Effects.fading(Effects.particles(self, [Color("a89a82"), Color("8f836e")], 18, 0.6, 1.2, Vector3(0, 0.2, 0), 7.0, 85.0)))
	confetti = Effects.burst(Effects.flakes(self, PAINTS.slice(0, 7), 90, 1.8, 0.45, Vector3(0, 1.0, 2.0), 13.0))


## Parts named "paint" wait for the car's colour, the others keep their own.
func _cover(model: Node3D) -> void:
	for part: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		var source: BaseMaterial3D = part.mesh.surface_get_material(0)
		if not source.emission_enabled:
			part.material_override = World._glossy(source.albedo_color)
		if source.resource_name.begins_with("paint"):
			painted.append(part)


func paint(color: Color) -> void:
	for part in painted:
		part.material_override = World._glossy(color)


## `at` is the smoothed x, height, z and heading.
func pose(car: CarState, at: Vector4, delta: float) -> void:
	position = Vector3(at.x, at.y + 0.1, at.z)
	var pitch := lerpf(rotation.x, -atan2(car.climb, maxf(car.speed(), 10.0)), 1.0 - exp(-14.0 * delta))
	rotation = Vector3(pitch, PI / 2.0 - at.w, clampf(-car.slip * 0.14, -0.1, 0.1))
	roll(car.speed() * delta)
	for w: int in [2, 3]:
		wheels[w].rotation.y = clampf(car.slip * 0.6, -0.5, 0.5)


## Turns the wheels by that many metres.
func roll(metres: float) -> void:
	for hub in wheels:
		hub.rotation.x += metres / radius


## Smoke, flame, dirt and tyre marks of a car on the move.
func drive(car: CarState, cars: Array[CarState], tyre_marks: TyreMarks) -> void:
	var drifting := not car.in_air and absf(car.slip) > 0.15 and car.speed() > 12.0
	smoke.emitting = drifting
	var crowd := 0.0 # Cars close by: their smoke adds up, so each puff lives shorter.
	for other in cars:
		crowd += clampf(1.5 - Vector2(other.x - car.x, other.z - car.z).length() / 20.0, 0.0, 1.0)
	smoke.speed_scale = minf(1.0 + 0.4 * (crowd - 1.0), 2.2) # The car itself counts as 1.
	smoke.amount_ratio = 1.0 / smoke.speed_scale
	jet.emitting = car.boost_left > 0.0
	flame.emitting = car.boost_left > 0.0
	dirt.emitting = (car.off_road or car.on_dirt) and not car.in_air and car.speed() > 10.0
	for w in 2:
		var at := wheels[w].global_position + Vector3.UP * (0.05 - radius)
		if not drifting:
			marks[w] = Vector3.INF
		elif marks[w] == Vector3.INF:
			marks[w] = at
		elif marks[w].distance_to(at) >= MARK_STEP:
			tyre_marks.lay(marks[w], at)
			marks[w] = at


## A long scrape reports a hit at every step.
func burst(effect: GPUParticles3D) -> void:
	if not effect.emitting:
		effect.restart()


## The next marks do not start where the last ones ended.
func stop_marks() -> void:
	marks = [Vector3.INF, Vector3.INF]


## Ends what the drive before left on.
func stop() -> void:
	stop_marks()
	for effect in _effects():
		effect.emitting = false


## Runs every effect once with nothing to see, or the phone stops at the first drift to build its shaders.
func warm_up(on: bool) -> void:
	for effect in _effects():
		effect.amount_ratio = 0.0 if on else 1.0
		effect.emitting = on


func _effects() -> Array[GPUParticles3D]:
	return [smoke, jet, flame, dirt, sparks, landing, confetti]
