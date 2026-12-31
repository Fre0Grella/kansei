class_name Tuning
extends Resource
## Every driving value, in metres, seconds and radians.

@export var top_speed := 52.0
@export var acceleration := 1.8        ## How fast speed eases up, per second.
@export var turn_rate := 2.6
@export var grip := 4.0                ## How fast travel follows the nose; lower drifts more.
@export var drift_drag := 0.35         ## Speed lost while drifting, per second.
@export var seconds_per_segment := 3.0 ## Drift time that fills one nitro segment.
@export var boost_factor := 1.35
@export var boost_time := 1.2
@export var verge_factor := 0.6        ## Top speed multiplier off the asphalt.
@export var jump_time := 0.9
