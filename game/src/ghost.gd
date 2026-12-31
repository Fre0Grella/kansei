class_name Ghost
extends RefCounted
## A whole time trial, kept to drive again beside the player. It cannot be hit. Design: docs/design/race.md#ghost

const RATE := 30.0          ## Poses a second.

var time := INF             ## Of the finish.
var poses := PackedVector4Array() ## x, height, z, heading since the start.


func record(seconds: float, pose: Vector4) -> void:
	if seconds * RATE >= poses.size():
		poses.append(pose)


func at(seconds: float) -> Vector4:
	var place := clampf(seconds * RATE, 0.0, poses.size() - 1.0)
	var i := int(place)
	return poses[i].lerp(poses[mini(i + 1, poses.size() - 1)], place - i)
