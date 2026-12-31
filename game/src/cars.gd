class_name Cars
## The cars. `axles` are the distances of the rear and front axle from the tail, in metres.
## `tuning` lists only what differs from the defaults in Tuning.

const LIST: Array[Dictionary] = [
	{ "name": "COUPE", "model": "coupe", "axles": Vector2(0.82, 3.48), "wheel": 0.34, "tuning": {} },
	{ "name": "HATCH", "model": "hatch", "axles": Vector2(0.60, 3.02), "wheel": 0.32, "tuning": {
		"top_speed": 52.0, "acceleration": 2.4, "turn_rate": 2.8, "drift_grip": 3.8, "exit_grip": 2.7 } },
	{ "name": "CITY", "model": "city", "axles": Vector2(0.55, 2.78), "wheel": 0.31, "tuning": {
		"top_speed": 52.0, "acceleration": 2.8, "turn_rate": 2.9, "drift_grip": 4.1, "exit_grip": 3.0, "verge_factor": 0.72 } },
	{ "name": "MUSCLE", "model": "muscle", "axles": Vector2(0.95, 3.85), "wheel": 0.36, "tuning": {
		"top_speed": 55.5, "acceleration": 1.5, "turn_rate": 2.5, "drift_grip": 2.9, "exit_grip": 1.8, "seconds_per_segment": 2.7 } },
	{ "name": "PICKUP", "model": "pickup", "axles": Vector2(1.05, 4.10), "wheel": 0.42, "tuning": {
		"top_speed": 52.5, "acceleration": 1.7, "turn_rate": 2.5, "verge_factor": 0.85 } },
	{ "name": "VAN", "model": "van", "axles": Vector2(0.85, 3.75), "wheel": 0.36, "tuning": {
		"top_speed": 53.0, "acceleration": 1.6, "turn_rate": 2.5, "drift_grip": 3.1, "boost_factor": 1.5, "boost_time": 1.5 } },
]


static func tuning(car: Dictionary) -> Tuning:
	var result := Tuning.new()
	for key: String in car.tuning:
		result.set(key, car.tuning[key])
	return result
