extends Control
## Everything drawn over the race: controls, lap, times, map, results. It only reads the game.

const AMBER := Color("eab22f")
const RED := Color("d2452b")
const STATS: Array[Array] = [ # Label and how to read it from Tuning.
	["SPEED", "top_speed"], ["ACCEL", "acceleration"], ["TURN", "turn_rate"],
	["GRIP", "drift_grip"], ["BOOST", "boost_factor"], ["OFF-ROAD", "verge_factor"],
]
var game: Node3D
var race: Race
var cars: Array[CarState]
var track: Track
var font := FontVariation.new()
var ranges: Array[Vector2] = [] # Lowest and highest value of each stat over all cars.


func _ready() -> void:
	font.base_font = ThemeDB.fallback_font
	font.variation_embolden = 0.9
	for stat in STATS:
		var values := Cars.LIST.map(func(car: Dictionary) -> float: return Cars.tuning(car).get(stat[1]))
		ranges.append(Vector2(values.min(), values.max()))


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	race = game.race
	cars = game.cars
	track = game.world.track
	var buttons: Dictionary[String, Rect2] = game._buttons()
	if race.has_finished(0):
		_draw_results()
	else:
		_draw_race(buttons)
	if race.time < 0.8 and not game.paused: # 3, 2, 1, GO: each one shrinks into place.
		var word := "GO!" if race.has_started() else str(ceili(-race.time))
		var part := fposmod(race.time, 1.0)
		_centred(word, Vector2(size.x / 2, size.y * 0.42), roundi(lerpf(230.0, 150.0, minf(1.0, part * 4.0))), Color(AMBER if race.has_started() else Color.WHITE, 1.0 - smoothstep(0.7, 1.0, part)))
	if game.paused:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.1, 0.11, 0.14, 0.55))
		_centred("PAUSED", size / 2 - Vector2(0, 80), 60)
	for button: String in ["RESUME", "RESTART", "RACE AGAIN"]:
		if buttons.has(button):
			var box := buttons[button]
			draw_rect(box, Color(0.1, 0.11, 0.14, 0.8) if button == "RESTART" else RED)
			_centred(button, box.get_center() + Vector2(0, 11), 30)


## Over the race, which goes on: places and times, filled in as the others finish.
func _draw_results() -> void:
	const ROW_HEIGHT := 46.0
	var order := race.order(cars, track)
	var panel := Rect2(size.x / 2 - 340, 40, 680, 116 + cars.size() * ROW_HEIGHT)
	draw_rect(panel, Color(0.1, 0.11, 0.14, 0.62))
	var left := panel.position.x + 28
	_place_text(order.find(0), Vector2(left, 96), 60, AMBER)
	_text("BEST LAP", Vector2(left + 350, 90), 18, Color(1, 1, 1, 0.7))
	_text("TIME", Vector2(left + 510, 90), 18, Color(1, 1, 1, 0.7))
	for place in cars.size():
		var i := order[place]
		var y := 146.0 + place * ROW_HEIGHT
		if i == 0:
			draw_rect(Rect2(panel.position.x, y - 33, panel.size.x, ROW_HEIGHT), Color(1, 1, 1, 0.16))
		_text(str(place + 1), Vector2(left, y), 28)
		draw_rect(Rect2(left + 44, y - 22, 24, 24), game.PAINTS[i])
		var model: int = game.my_model if i == 0 else i % Cars.LIST.size()
		_text(Cars.LIST[model].name + ("  (YOU)" if i == 0 else ""), Vector2(left + 84, y), 26)
		_text(_clock(race.best_laps[i]), Vector2(left + 350, y), 26)
		_text(_clock(race.finishes[i]), Vector2(left + 510, y), 26)


## Faint arrows and nitro buttons that light up when touched, plus lap, times, map and boost.
func _draw_race(buttons: Dictionary[String, Rect2]) -> void:
	var car := cars[0]
	var ready := car.nitro >= 1.0 and car.boost_left == 0.0
	for side: String in ["L", "R"]:
		var d := -1.0 if side == "L" else 1.0
		var at := Vector2(size.x / 2 + d * (size.x / 2 - 110), size.y - 95)
		var arrow: PackedVector2Array = [Vector2(40, 0), Vector2(2, -34), Vector2(2, -14), Vector2(-34, -14), Vector2(-34, 14), Vector2(2, 14), Vector2(2, 34)]
		draw_colored_polygon(Transform2D(0, Vector2(d, 1), 0, at) * arrow, Color(1, 1, 1, 0.65 if game._pressed(side) else 0.25))
		var nitro := at - Vector2(0, 165)
		var tone := Color(AMBER, 0.75) if ready else Color(1, 1, 1, 0.25)
		if game._pressed("N" + side):
			tone.a = 1.0
		draw_circle(nitro, 36, Color(tone, tone.a * 0.3))
		draw_arc(nitro, 36, 0, TAU, 40, tone, 4.0, true)
		_text("N", nitro + Vector2(-13, 13), 36, tone)

	# Boost: full segments are amber, the one that is charging is red.
	for n in 3:
		var corner := Vector2(size.x / 2 - 159 + n * 108, size.y - 36)
		var fill := clampf(car.nitro - n, 0.0, 1.0)
		_pill(corner, 102, Color(1, 1, 1, 0.3))
		if fill > 0.12: # Shorter than its own round ends otherwise.
			_pill(corner, 102 * fill, AMBER if fill == 1.0 else RED)

	draw_rect(Rect2(64, 20, 84, 84), RED)
	_centred("LAP", Vector2(106, 44), 20)
	_centred("%d/%d" % [race.lap(0, cars, track), Race.LAPS], Vector2(106, 90), 38)
	draw_rect(Rect2(148, 20, 178, 52), Color(0.1, 0.11, 0.14, 0.6))
	_text(_clock(race.lap_time(0)), Vector2(162, 58), 34)
	draw_rect(Rect2(148, 72, 178, 32), Color(0.1, 0.11, 0.14, 0.42))
	_text("BEST " + _clock(game.best), Vector2(162, 95), 20)
	draw_rect(Rect2(64, 104, 262, 52), Color(0.1, 0.11, 0.14, 0.6))
	_place_text(game.shown_place, Vector2(80, 148), 50, AMBER if game.shown_place == 0 else Color.WHITE)
	_text("of %d" % cars.size(), Vector2(162, 146), 22, Color(1, 1, 1, 0.7))

	# Tap the name to change car; its values show for a while.
	var middle := size.x / 2
	var tuning: Tuning = game.tunings[0]
	draw_rect(Rect2(middle - 90, 20, 180, 36), Color(0.1, 0.11, 0.14, 0.6))
	_text(Cars.LIST[game.my_model].name, Vector2(middle - 78, 46), 22)
	draw_colored_polygon([Vector2(middle + 66, 28), Vector2(middle + 78, 38), Vector2(middle + 66, 48)], AMBER)
	if Driving.needs_respawn(car):
		var reason := "CHECKPOINT MISSED" if car.missed else "OFF THE ROUTE" if car.strayed > Driving.TOO_FAR else "STUCK"
		draw_rect(Rect2(middle - 150, 64, 300, 56), RED)
		_centred(reason, Vector2(middle, 88), 22)
		_centred("tap here to go back", Vector2(middle, 110), 16)
	elif game.show_stats > 0.0:
		draw_rect(Rect2(middle - 90, 56, 180, 8 + 20 * STATS.size()), Color(0.1, 0.11, 0.14, 0.42))
		for n in STATS.size():
			var part: float = 0.25 + 0.75 * inverse_lerp(ranges[n].x, ranges[n].y, tuning.get(STATS[n][1]))
			_text(STATS[n][0], Vector2(middle - 78, 76 + n * 20), 13)
			draw_rect(Rect2(middle, 66 + n * 20, 78, 8), Color(1, 1, 1, 0.25))
			draw_rect(Rect2(middle, 66 + n * 20, 78 * part, 8), AMBER)

	var pause := buttons["PAUSE"] if buttons.has("PAUSE") else Rect2(size.x - 128, 20, 64, 64)
	draw_rect(pause, Color(0.1, 0.11, 0.14, 0.6))
	for x: float in [19.0, 36.0]:
		draw_rect(Rect2(pause.position + Vector2(x, 17), Vector2(9, 30)), Color.WHITE)

	# The whole track with every car on it, top right.
	var to_map := Transform2D(0, Vector2.ONE * 0.27, 0, Vector2(size.x - 324, 0))
	draw_polyline(to_map * game.world.outline, Color(0.1, 0.11, 0.14, 0.5), 9.0, true)
	draw_polyline(to_map * game.world.outline, Color(1, 1, 1, 0.8), 4.0, true)
	var passed := track.gates[posmod(car.progress, track.gates.size())]
	var next := track.key_gates.find_custom(func(i: int) -> bool: return i > passed)
	var gate := track.key_gates[maxi(next, 0)] # The next key gate, or the finish.
	var across := Vector2.from_angle(track.direction(gate) + PI / 2.0) * 9.0
	var on_map := to_map * (game.world.outline[gate] as Vector2)
	draw_line(on_map - across, on_map + across, AMBER, 9.0 if car.missed else 5.0)
	for i in range(cars.size() - 1, -1, -1):
		var spot := to_map * Vector2(cars[i].x, cars[i].z)
		draw_circle(spot, 8.0 if i == 0 else 5.0, Color.WHITE)
		draw_circle(spot, 6.0 if i == 0 else 3.5, game.PAINTS[i])


func _pill(corner: Vector2, width: float, color: Color) -> void:
	var box := StyleBoxFlat.new()
	box.bg_color = color
	box.set_corner_radius_all(8)
	draw_style_box(box, Rect2(corner, Vector2(width, 16)))


func _text(text: String, at: Vector2, font_size: int, color := Color.WHITE) -> void:
	draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)


## A big number with small letters: 1st, 2nd...
func _place_text(place: int, at: Vector2, font_size: int, color: Color) -> void:
	var number := str(place + 1)
	_text(number, at, font_size, color)
	_text(["st", "nd", "rd"][place] if place < 3 else "th", at + Vector2(font.get_string_size(number, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x + 2, 0), roundi(font_size * 0.45), color)


func _centred(text: String, at: Vector2, font_size: int, color := Color.WHITE) -> void:
	_text(text, at - Vector2(font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x / 2, 0), font_size, color)


static func _clock(seconds: float) -> String:
	if seconds == INF:
		return "-:--.--"
	var hundredths := roundi(seconds * 100.0) # Rounded first, or 59.996 shows as 0:60.00.
	return "%d:%02d.%02d" % [hundredths / 6000, hundredths / 100 % 60, hundredths % 100]
