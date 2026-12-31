class_name CarState
extends RefCounted
## State of one car. Plain floats: Vector3 is 32-bit and would drift from the reference.

enum Event { BOOST, JUMP, LAND, HIT, LAP }

var x: float
var z: float
var height := 0.0
var vx := 0.0
var vz := 0.0
var climb := 0.0       ## Vertical speed.
var heading: float     ## Never wrapped, so it can be interpolated.
var turn := 0.0
var slip := 0.0        ## Angle between the nose and the direction of travel.
var nitro := 0.0       ## Segments, 0 to 3.
var boost_left := 0.0
var charge_lock := 0.0 ## No nitro charging until this reaches zero.
var off_road := false
var index := 2         ## Nearest track segment.
var sector := 0
var time := 0.0
var events: Array[Event] = []


func _init(track: Track) -> void:
	x = track.xs[index]
	z = track.zs[index]
	heading = track.direction(index)


func speed() -> float:
	return sqrt(vx * vx + vz * vz)
