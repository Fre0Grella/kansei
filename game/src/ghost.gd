class_name Ghost
extends RefCounted
## A whole time trial, kept to drive again beside the player. It cannot be hit. Design: docs/design/race.md#ghost

const RATE := 30.0          ## Poses a second.

var car := 0                ## Of Cars.LIST.
var time := INF             ## Of the finish.
var laps := PackedFloat64Array() ## Seconds since the start at the end of each lap.
var poses := PackedVector4Array() ## x, height, z, heading since the start.
var boosts := PackedByteArray() ## 1 for each pose with the nitro on.


func record(seconds: float, pose: Vector4, boosting: bool) -> void:
	if seconds * RATE >= poses.size():
		poses.append(pose)
		boosts.append(int(boosting))


func at(seconds: float) -> Vector4:
	var place := clampf(seconds * RATE, 0.0, poses.size() - 1.0)
	var i := int(place)
	return poses[i].lerp(poses[mini(i + 1, poses.size() - 1)], place - i)


func is_boosting(seconds: float) -> bool:
	var i := int(seconds * RATE)
	return i >= 0 and i < boosts.size() and boosts[i] == 1
