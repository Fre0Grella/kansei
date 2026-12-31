class_name Tuning
extends Resource
## Every driving value, in metres, seconds and radians.

@export var top_speed := 53.5
@export var acceleration := 1.8        ## How fast speed eases up, per second.
@export var turn_rate := 2.6
## Grip is how fast travel follows the nose, per second: lower slides more.
@export var planted_grip := 20.0       ## Driving straight; also delays the start of a drift.
@export var drift_grip := 3.3          ## While steering.
@export var exit_grip := 2.1           ## After letting go, until the slide ends.
@export var grip_change := 9.0         ## How fast grip moves between those values, per second.
@export var drift_drag := 0.35         ## Speed lost while drifting, per second.
@export var seconds_per_segment := 3.0 ## Drift time that fills one nitro segment.
@export var boost_factor := 1.35
@export var boost_time := 1.2
@export var verge_factor := 0.6        ## Top speed multiplier on grass.
@export var dirt_factor := 0.93        ## Top speed multiplier on dirt tracks.
