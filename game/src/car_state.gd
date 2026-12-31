class_name CarState
extends RefCounted
## State of one car. Plain floats: Vector3 is 32-bit and would drift from the reference.

enum Event { BOOST, JUMP, LAND, HIT, LAP }

## All of the state but the events: what another phone needs to go on from here.
const KEPT: Array[String] = [
	"x", "z", "height", "in_air", "vx", "vz", "climb", "heading", "turn", "grip", "slip", "nitro", "boost_left", "charge_lock",
	"off_road", "in_brush", "on_dirt", "strayed", "rest_x", "rest_z", "rest_time", "index", "progress", "furthest", "missed", "time",
]

var x: float
var z: float
var height := 0.0      ## Above sea level, not above the ground.
var in_air := false
var vx := 0.0
var vz := 0.0
var climb := 0.0       ## Vertical speed.
var heading: float     ## Never wrapped, so it can be interpolated.
var turn := 0.0
var grip: float
var slip := 0.0        ## Angle between the nose and the direction of travel.
var nitro := 0.0       ## Segments, 0 to 3.
var boost_left := 0.0
var charge_lock := 0.0 ## No nitro charging until this reaches zero.
var off_road := false
var in_brush := false  ## In undergrowth, slower than grass.
var on_dirt := false   ## On the logging track.
var strayed := 0.0     ## Metres from the edge of the road, 0 on any marked way.
var rest_x := 0.0      ## Where the car was when it last got anywhere, and for how long since.
var rest_z := 0.0
var rest_time := 0.0
var index := 2         ## Nearest track segment.
var progress := 0       ## Gates passed since the start: laps are progress / number of gates.
var furthest := 0      ## Highest progress so far; only new ground counts as a lap.
var missed := false    ## A key gate was skipped: nothing counts until it is passed.
var time := 0.0
var events: Array[Event] = []


func _init(track: Track, tuning: Tuning) -> void:
	grip = tuning.planted_grip
	x = track.xs[index]
	z = track.zs[index]
	height = track.ground(x, z)
	heading = track.direction(index)


func save() -> PackedFloat64Array:
	return PackedFloat64Array(KEPT.map(func(name: String) -> float: return float(get(name))))


func restore(saved: PackedFloat64Array) -> void:
	for n in KEPT.size():
		set(KEPT[n], type_convert(saved[n], typeof(get(KEPT[n]))))


## x, height, z and heading, to draw it.
func pose() -> Vector4:
	return Vector4(x, height, z, heading)


func speed() -> float:
	return sqrt(vx * vx + vz * vz)
