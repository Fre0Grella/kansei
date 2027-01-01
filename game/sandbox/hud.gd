extends Control
## Everything drawn over the scene: menu, garage, controls, lap, times, map, results. It only reads
## the game. Texts are keys of texts.csv.

const CarModel := preload("res://sandbox/car_model.gd")
const GhostModel := preload("res://sandbox/ghost_model.gd")
const AMBER := Color("eab22f")
const RED := Color("d2452b")
const GREEN := Color("7fd069")
const DARK := Color(0.1, 0.11, 0.14, 0.6)
const SPLIT_TIME := 3.0 # Seconds the gap to the ghost stays on the screen.
const STATS: Array[Array] = [ # Label and how to read it from Tuning.
	["SPEED", "top_speed"], ["ACCELERATION", "acceleration"], ["TURN", "turn_rate"],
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
	var buttons: Dictionary[String, Rect2] = game.controls.buttons()
	if game.mode == game.Mode.GARAGE:
		_draw_garage(buttons)
	elif game.mode in [game.Mode.TRACKS, game.Mode.CAREER]:
		_draw_choice()
	elif game.mode in [game.Mode.GAMES, game.Mode.LOBBY]:
		_draw_multiplayer()
	elif game.mode == game.Mode.DRIVE:
		_draw_controls()
	elif race and race.has_finished(0):
		if game.event == "TIME TRIAL":
			_draw_trial_results()
		else:
			_draw_results()
	elif race:
		_draw_race(buttons)
	if race and race.time < 0.8 and not game.paused: # 3, 2, 1, GO: each one shrinks into place.
		var word := tr("GO") if race.has_started() else str(ceili(-race.time))
		var part := fposmod(race.time, 1.0)
		_centred(word, Vector2(size.x / 2, size.y * 0.42), roundi(lerpf(230.0, 150.0, minf(1.0, part * 4.0))), Color(AMBER if race.has_started() else Color.WHITE, 1.0 - smoothstep(0.7, 1.0, part)))
	if game.paused:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.1, 0.11, 0.14, 0.55))
		_centred(tr("RACE GOES ON" if game.rivals else "PAUSED"), size / 2 - Vector2(0, 80), 60)
	if game.loading:
		_centred(tr("LOADING"), size / 2, 48)
	for button in buttons:
		var box := buttons[button]
		if button == "LANGUAGE":
			_draw_languages(box)
		elif button == "WAY BACK":
			_draw_way_back(box)
		elif button in game.TRACKS:
			_draw_track(button, box)
		elif button.begins_with("GAME "):
			var found: Dictionary = game.network.games[button.to_int()]
			_draw_player(box, found.slot, "%d/%d" % [found.players, game.network.MOST_PLAYERS])
		elif button.begins_with("PAINT "):
			_draw_paint(box, button.to_int())
		elif has_text(button):
			var in_use: bool = button == "USE" and game.shown_model == game.my_model
			draw_rect(box, RED if button in ["SINGLE RACE", "USE", "RESUME", "NEXT RACE", "CREATE GAME", "START RACE"] and not in_use or button == "RACE AGAIN" and not buttons.has("NEXT RACE") else Color(DARK, 0.8))
			var font_size := button_font_size(button)
			_centred(tr("IN USE" if in_use else button), box.get_center() + Vector2(0, font_size * 0.36), font_size)


## The others are drawn in their own way.
static func has_text(button: String) -> bool:
	return button not in ["LANGUAGE", "PAUSE", "PREVIOUS", "NEXT", "WAY BACK", "VALLEY"] and not button.is_valid_int() \
		and not button.begins_with("PAINT ") and not button.begins_with("GAME ")


static func button_font_size(button: String) -> int:
	return 34 if button in ["CAREER", "SINGLE RACE", "TIME TRIAL", "MULTIPLAYER", "FREE PLAY", "GARAGE", "USE", "CREATE GAME", "START RACE"] else 24 if button == "YARD" else 30


## All languages, with the one in use lit.
func _draw_languages(box: Rect2) -> void:
	var known := TranslationServer.get_loaded_locales()
	var width := box.size.x / known.size()
	draw_rect(box, DARK)
	for n in known.size():
		var part := Rect2(box.position + Vector2(n * width, 0), Vector2(width, box.size.y))
		var lit := known[n] == TranslationServer.get_locale()
		if lit:
			draw_rect(part, AMBER)
		_centred(known[n].to_upper(), part.get_center() + Vector2(0, 9), 26, Color("22252b") if lit else Color.WHITE)


func _draw_way_back(box: Rect2) -> void:
	var car := cars[0]
	var reason := "MISSED" if car.missed else "OFF ROUTE" if race and car.strayed > Driving.TOO_FAR else "STUCK"
	draw_rect(box, RED)
	_centred(tr(reason), box.position + Vector2(box.size.x / 2, 24), 22)
	_centred(tr("GO BACK"), box.position + Vector2(box.size.x / 2, 46), 16)


## One colour for the car, with a frame round the one it has.
func _draw_paint(box: Rect2, paint: int) -> void:
	if game.my_paints[game.shown_model] == paint:
		draw_rect(box.grow(5), Color.WHITE)
	draw_rect(box, CarModel.PAINTS[paint])


## Behind a choice, with its name on top. False while there is nothing to choose yet.
func _draw_page() -> bool:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.1, 0.11, 0.14, 0.45))
	if not game.loading:
		_centred(tr(game.event), Vector2(size.x / 2, 72), 48)
	return not game.loading


## The games nearby, or the players of this one.
func _draw_multiplayer() -> void:
	if not _draw_page():
		return
	var players: Dictionary[int, Vector2i] = game.network.players
	var line := "SAME WIFI"
	var middle := "SEARCHING" if game.network.games.is_empty() else ""
	if game.mode == game.Mode.LOBBY:
		line = "PLAYERS" if players else "CONNECTING"
		middle = "" if not players or game.network.is_host() and players.size() > 1 else "WAIT PLAYERS" if game.network.is_host() else "WAIT HOST"
	_centred(tr(line), Vector2(size.x / 2, 118), 24, Color(1, 1, 1, 0.8))
	_centred(tr(game.notice), Vector2(size.x / 2, 152), 24, AMBER)
	_centred(tr(middle), Vector2(size.x / 2, size.y - 170), 24)
	var n := 0
	for id in players:
		var row := Rect2(size.x / 2 - 420 + n % 2 * 430, 170 + n / 2 * 84, 410, 72)
		_draw_player(row, players[id], tr("YOU") if id == game.network.me() else "")
		n += 1


## A paint, a car and a few words about it.
func _draw_player(box: Rect2, slot: Vector2i, words: String) -> void:
	draw_rect(box, Color(DARK, 0.85))
	draw_rect(Rect2(box.position + Vector2(20, 20), Vector2(32, 32)), CarModel.PAINTS[slot.y])
	_text(Cars.LIST[slot.x].name, box.position + Vector2(72, 47), 30)
	_text(words, box.position + Vector2(box.size.x - 100, 47), 26, Color(1, 1, 1, 0.8))


## Behind the tracks and the races of the career.
func _draw_choice() -> void:
	if not _draw_page():
		return
	if game.mode == game.Mode.TRACKS:
		_centred(tr("CHOOSE TRACK"), Vector2(size.x / 2, 118), 24, Color(1, 1, 1, 0.8))
		return
	_centred(tr(game.chosen), Vector2(size.x / 2, 118), 24, Color(1, 1, 1, 0.8))
	_centred(tr("OPENS NEXT"), Vector2(size.x / 2, size.y / 2 + 170), 24)
	for n in range(1, game.CAREER_RACES + 1):
		_draw_career_race(n)


## Red is the one to win now, a tick is won, a lock is not open yet.
func _draw_career_race(n: int) -> void:
	var box: Rect2 = game.controls.career_box(n)
	var middle := box.get_center()
	var won: int = game.career_won[game.chosen]
	var locked := n > won + 1
	draw_rect(box, RED if n == won + 1 else Color(DARK, 0.45 if locked else 0.85))
	_centred(str(n), middle + Vector2(0, 14), 84, Color(1, 1, 1, 0.35 if locked else 1.0))
	if locked:
		draw_rect(Rect2(middle.x - 13, middle.y + 46, 26, 20), Color(1, 1, 1, 0.5))
		draw_arc(middle + Vector2(0, 46), 8, PI, TAU, 16, Color(1, 1, 1, 0.5), 4.0, true)
	elif n <= won:
		draw_polyline([middle + Vector2(-16, 52), middle + Vector2(-4, 64), middle + Vector2(18, 40)], AMBER, 7.0, true)


## A picture of the track with its name below, in a frame if Enter would take it.
func _draw_track(place: String, box: Rect2) -> void:
	if place == game.chosen:
		draw_rect(box.grow(5), AMBER)
	draw_rect(box, Color(DARK, 1.0))
	draw_texture_rect(game.TRACKS[place].picture, Rect2(box.position, Vector2(box.size.x, box.size.x * 9.0 / 16.0)), false)
	_centred(tr(place), Vector2(box.get_center().x, box.end.y - 22), 30)


## The name of the car, its values and an arrow on each side.
func _draw_garage(buttons: Dictionary[String, Rect2]) -> void:
	var car: Dictionary = Cars.LIST[game.shown_model]
	var tuning := Cars.tuning(car)
	draw_rect(Rect2(size.x / 2 - 170, 20, 340, 72), DARK)
	_centred(car.name, Vector2(size.x / 2, 73), 48)
	for button: String in ["PREVIOUS", "NEXT"]:
		var box := buttons[button]
		var d := -1.0 if button == "PREVIOUS" else 1.0
		draw_rect(box, DARK)
		draw_colored_polygon(Transform2D(0, Vector2(d, 1), 0, box.get_center()) * PackedVector2Array([Vector2(-10, -22), Vector2(14, 0), Vector2(-10, 22)]), Color.WHITE)
	var panel := Rect2(64, size.y - 40 - 28 * STATS.size() - 20, 340, 28 * STATS.size() + 20)
	draw_rect(panel, DARK)
	for n in STATS.size():
		var y := panel.position.y + 10 + n * 28
		var part := 0.25 + 0.75 * inverse_lerp(ranges[n].x, ranges[n].y, tuning.get(STATS[n][1]))
		_text(tr(STATS[n][0]), Vector2(80, y + 21), 20)
		draw_rect(Rect2(210, y + 8, 178, 12), Color(1, 1, 1, 0.25))
		draw_rect(Rect2(210, y + 8, 178 * part, 12), AMBER)


## Over the race, which goes on: places and times, filled in as the others finish.
func _draw_results() -> void:
	const ROW_HEIGHT := 46.0
	var order := race.order(cars, track)
	var panel := Rect2(size.x / 2 - 340, 40, 680, 116 + cars.size() * ROW_HEIGHT)
	draw_rect(panel, Color(0.1, 0.11, 0.14, 0.62))
	var left := panel.position.x + 28
	_place_text(order.find(0), Vector2(left, 96), 60, AMBER)
	_text(tr("BEST LAP"), Vector2(left + 350, 90), 18, Color(1, 1, 1, 0.7))
	_text(tr("TIME"), Vector2(left + 510, 90), 18, Color(1, 1, 1, 0.7))
	for place in cars.size():
		var i := order[place]
		var y := 146.0 + place * ROW_HEIGHT
		if i == 0:
			draw_rect(Rect2(panel.position.x, y - 33, panel.size.x, ROW_HEIGHT), Color(1, 1, 1, 0.16))
		_text(str(place + 1), Vector2(left, y), 28)
		draw_rect(Rect2(left + 44, y - 22, 24, 24), CarModel.PAINTS[game.slots[i].y])
		_text(Cars.LIST[game.slots[i].x].name + ("  " + tr("YOU") if i == 0 else ""), Vector2(left + 84, y), 26)
		_text(_clock(race.best_laps[i]), Vector2(left + 350, y), 26)
		_text(_clock(race.finishes[i]), Vector2(left + 510, y), 26)
	if game.rivals and not game.network.is_host():
		_centred(tr("WAIT HOST"), Vector2(size.x / 2, panel.end.y + 36), 24)


## Each lap and the total on one line, with the gap to the same one of the ghost below.
func _draw_trial_results() -> void:
	var pale := Color(1, 1, 1, 0.7)
	var panel := Rect2(size.x / 2 - 520, 60, 1040, 250 if game.ghost_model else 180)
	var left := panel.position.x + 28
	draw_rect(panel, Color(0.1, 0.11, 0.14, 0.62))
	draw_rect(Rect2(panel.position + Vector2(0, 76), Vector2(panel.size.x, 90)), Color(1, 1, 1, 0.16))
	_text(tr("TIME TRIAL"), Vector2(left, 112), 34, AMBER)
	draw_rect(Rect2(left, 160, 24, 24), CarModel.PAINTS[game.slots[0].y])
	_text(Cars.LIST[game.slots[0].x].name + "  " + tr("YOU"), Vector2(left + 40, 182), 28)
	if game.ghost_model: # The time to beat.
		draw_rect(Rect2(left, 250, 24, 24), GhostModel.COLOR)
		_text(Cars.LIST[game.ghost.car].name + "  " + tr("GHOST"), Vector2(left + 40, 272), 28, pale)
	for n in Race.LAPS + 1:
		var total := n == Race.LAPS
		var x := left + 370 + n * 155
		var mine: float = race.finishes[0] if total else _lap_time(game.recording.laps, n)
		var other: float = game.ghost.time if total else _lap_time(game.ghost.laps, n)
		_text(tr("TIME") if total else "%s %d" % [tr("LAP"), n + 1], Vector2(x, 112), 20, pale)
		_text(_clock(mine), Vector2(x, 174), 32 if total else 28, AMBER if mine == race.best_laps[0] else Color.WHITE)
		_text(_gap(mine, other), Vector2(x, 208), 26, _gap_color(mine, other))
		if game.ghost_model:
			_text(_clock(other), Vector2(x, 272), 28, pale)


## INF if nobody knows. `laps` are the times since the start.
static func _lap_time(laps: PackedFloat64Array, n: int) -> float:
	return INF if n >= laps.size() else laps[n] - (laps[n - 1] if n else 0.0)


## Shortly after each lap of a time trial: the gap to the ghost since the start. It bounces in, fades to faint and back twice, and fades out.
func _draw_split() -> void:
	const BREATH := 0.92 # Seconds. Two and a half fit after the bounce.
	var laps: PackedFloat64Array = game.recording.laps
	var n := laps.size() - 1
	if n < 0 or n >= game.ghost.laps.size() or race.time - laps[n] > SPLIT_TIME:
		return
	var age := race.time - laps[n]
	var other: float = game.ghost.laps[n]
	var grown: float = Tween.interpolate_value(0.3, 0.7, minf(age, 0.7), 0.7, Tween.TRANS_ELASTIC, Tween.EASE_OUT)
	var faintest := 0.2 if age < SPLIT_TIME - BREATH / 2.0 else 0.0 # The last breath goes out.
	var alpha := minf(age * 10.0, 1.0) * lerpf(faintest, 1.0, 0.5 + 0.5 * cos(maxf(0.0, age - 0.7) * TAU / BREATH))
	var gap := _gap(laps[n], other)
	var text := "%s 0%s" % [gap[0], _clock(absf(gap.to_float()))]
	var width := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 60).x + 48.0
	draw_set_transform(Vector2(size.x / 2, 130), 0.0, Vector2(0.8, 1.0) * grown) # Narrow letters.
	draw_rect(Rect2(-width / 2.0, -38, width, 76), Color(DARK, DARK.a * alpha))
	draw_set_transform_matrix(Transform2D(0.0, Vector2(0.8, 1.0) * grown, 0.2, Vector2(size.x / 2, 130))) # Italic, in a straight box.
	_centred(text, Vector2(0, 22), 60, Color(_gap_color(laps[n], other), alpha))
	draw_set_transform(Vector2.ZERO)


## Between the times as they are shown, to agree with them.
static func _gap(seconds: float, other: float) -> String:
	return "" if INF in [seconds, other] else "%+.2f" % ((roundi(seconds * 100.0) - roundi(other * 100.0)) / 100.0)


static func _gap_color(seconds: float, other: float) -> Color:
	return GREEN if seconds < other else RED.lightened(0.3)


## Faint arrows and nitro buttons that light up when touched, and the boost bar.
func _draw_controls() -> void:
	var car := cars[0]
	var charged := car.nitro >= 1.0 and car.boost_left == 0.0
	for side: String in ["L", "R"]:
		var d := -1.0 if side == "L" else 1.0
		var at := Vector2(size.x / 2 + d * (size.x / 2 - 110), size.y - 95)
		var arrow: PackedVector2Array = [Vector2(40, 0), Vector2(2, -34), Vector2(2, -14), Vector2(-34, -14), Vector2(-34, 14), Vector2(2, 14), Vector2(2, 34)]
		draw_colored_polygon(Transform2D(0, Vector2(d, 1), 0, at) * arrow, Color(1, 1, 1, 0.65 if game.controls.pressed(side) else 0.25))
		var nitro := at - Vector2(0, 165)
		var tone := Color(AMBER, 0.75) if charged else Color(1, 1, 1, 0.25)
		if game.controls.pressed("N" + side):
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


func _draw_race(buttons: Dictionary[String, Rect2]) -> void:
	_draw_controls()
	_draw_map()
	if game.event == "TIME TRIAL":
		_draw_split()
	draw_rect(Rect2(64, 20, 84, 84), RED)
	_centred(tr("LAP"), Vector2(106, 44), 20)
	_centred("%d/%d" % [race.lap(0, cars, track), Race.LAPS], Vector2(106, 90), 38)
	draw_rect(Rect2(148, 20, 178, 52), DARK)
	_text(_clock(race.lap_time(0)), Vector2(162, 58), 34)
	draw_rect(Rect2(148, 72, 178, 32), Color(0.1, 0.11, 0.14, 0.42))
	_text(tr("BEST") % _clock(game.best.get(game.chosen, INF)), Vector2(162, 95), 20)
	if cars.size() > 1:
		draw_rect(Rect2(64, 104, 262, 52), DARK)
		_place_text(game.shown_place, Vector2(80, 148), 50, AMBER if game.shown_place == 0 else Color.WHITE)
		_text(tr("OF") % cars.size(), Vector2(162, 146), 22, Color(1, 1, 1, 0.7))

	var pause := buttons["PAUSE"] if buttons.has("PAUSE") else Rect2(size.x - 128, 20, 64, 64)
	draw_rect(pause, DARK)
	for x: float in [19.0, 36.0]:
		draw_rect(Rect2(pause.position + Vector2(x, 17), Vector2(9, 30)), Color.WHITE)


## The whole track with every car on it, top right.
func _draw_map() -> void:
	var to_map := Transform2D(0, Vector2.ONE * 0.27, 0, Vector2(size.x - 324, 0))
	draw_polyline(to_map * game.world.outline, Color(0.1, 0.11, 0.14, 0.5), 9.0, true)
	draw_polyline(to_map * game.world.outline, Color(1, 1, 1, 0.8), 4.0, true)
	if race:
		_draw_next_gate(to_map)
	for i in range(cars.size() - 1, -1, -1):
		var spot := to_map * Vector2(cars[i].x, cars[i].z)
		draw_circle(spot, 8.0 if i == 0 else 5.0, Color.WHITE)
		draw_circle(spot, 6.0 if i == 0 else 3.5, CarModel.PAINTS[game.slots[i].y])


func _draw_next_gate(to_map: Transform2D) -> void:
	var car := cars[0]
	var passed := track.gates[posmod(car.progress, track.gates.size())]
	var next := track.key_gates.find_custom(func(i: int) -> bool: return i > passed)
	var gate := track.key_gates[maxi(next, 0)] # The next key gate, or the finish.
	var across := Vector2.from_angle(track.direction(gate) + PI / 2.0) * 9.0
	var on_map := to_map * (game.world.outline[gate] as Vector2)
	draw_line(on_map - across, on_map + across, AMBER, 9.0 if car.missed else 5.0)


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
	var ending := tr(["1ST", "2ND", "3RD"][place] if place < 3 else "NTH")
	var ending_size := font_size if ending == "º" else roundi(font_size * 0.45) # This one is small and high already.
	_text(ending, at + Vector2(font.get_string_size(number, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x + 2, 0), ending_size, color)


func _centred(text: String, at: Vector2, font_size: int, color := Color.WHITE) -> void:
	_text(text, at - Vector2(font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x / 2, 0), font_size, color)


static func _clock(seconds: float) -> String:
	if seconds == INF:
		return "-:--.--"
	var hundredths := roundi(seconds * 100.0) # Rounded first, or 59.996 shows as 0:60.00.
	return "%d:%02d.%02d" % [hundredths / 6000, hundredths / 100 % 60, hundredths % 100]
