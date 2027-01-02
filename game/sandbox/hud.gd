extends Control
## Everything drawn over the scene: menu, garage, loading, controls, lap, times, map, results. It only reads
## the game. Texts are keys of texts.csv. Everything leans like the letters. Design: docs/design/menu.md

const CarModel := preload("res://sandbox/car_model.gd")
const GhostModel := preload("res://sandbox/ghost_model.gd")
const FONT := preload("res://assets/fonts/saira.ttf")
const INK := Color("17191f")
const PAPER := Color("f7f3ea")
const AMBER := Color("f4b62c")
const RED := Color("dd4226")
const GREEN := Color("7fd069")
const SLANT := 0.2 # Pixels to the right for each one up.
const COVER := 0.28 # Seconds until the stripes cover the screen, and again until they are gone.
const SPLIT_TIME := 3.0 # Seconds the gap to the ghost stays on the screen.
const MAIN: Array[String] = ["USE", "NEXT RACE", "CREATE GAME", "START RACE"] # Red, as the first one on a panel.
const STATS: Array[Array] = [ # Label and how to read it from Tuning.
	["SPEED", "top_speed"], ["ACCELERATION", "acceleration"], ["TURN", "turn_rate"],
	["GRIP", "drift_grip"], ["BOOST", "boost_factor"], ["OFF-ROAD", "verge_factor"],
]
var game: Node3D
var race: Race
var cars: Array[CarState]
var track: Track
var ranges: Array[Vector2] = [] # Lowest and highest value of each stat over all cars.
var clock := 0.0 # Seconds, also in a pause. A slow frame does not skip an animation.
var ticks := Time.get_ticks_msec()
var wipe := COVER # Seconds since the stripes came in. The game opens from behind them.
var since := {} # What is watched -> its value and the clock when it changed.
var page_age := 0.0
var tapped := ""
var tapped_at := -INF
var map := Control.new() # The track on the map. It is drawn once: every frame would cost more than all the rest.
var loaded := 0.0 # As shown: it runs after the real part.


func _ready() -> void:
	map.show_behind_parent = true
	map.draw.connect(_draw_outline)
	add_child(map)
	for stat in STATS:
		var values := Cars.LIST.map(func(car: Dictionary) -> float: return Cars.tuning(car).get(stat[1]))
		ranges.append(Vector2(values.min(), values.max()))


func _process(_delta: float) -> void:
	var step := minf((Time.get_ticks_msec() - ticks) / 1000.0, 0.05)
	ticks = Time.get_ticks_msec()
	clock += step
	wipe += step
	loaded = lerpf(loaded, 1.0 if game.circuit else game.coming.built, 1.0 - exp(-step * 6.0)) if game.coming else 0.0
	queue_redraw()


## The stripes cross the screen. Returns when nothing else can be seen: the time to change the page.
func cover() -> void:
	wipe = 0.0
	while is_closing():
		await get_tree().process_frame


func is_closing() -> bool:
	return wipe < COVER


func show_tap(button: String) -> void:
	tapped = button
	tapped_at = clock


func _draw() -> void:
	race = game.race
	cars = game.cars
	track = game.world.track
	var finished := race != null and race.has_finished(0)
	page_age = _age("page", [game.mode, game.paused, game.loading, finished])
	map.visible = race != null and not finished and not game.loading
	if _age("map", [game.world.get_instance_id(), size]) == 0.0:
		map.queue_redraw()
	if game.loading:
		_draw_loading()
	else:
		_draw_page(finished)
	_draw_wipe()


func _draw_page(finished: bool) -> void:
	var buttons: Dictionary[String, Rect2] = game.controls.buttons()
	if game.mode == game.Mode.MENU:
		_draw_panel("KANSEI")
	elif game.mode == game.Mode.GARAGE:
		_draw_garage()
	elif game.mode == game.Mode.TRACKS:
		_draw_header(tr(game.event), tr("CHOOSE TRACK"))
	elif game.mode == game.Mode.CAREER:
		_draw_career()
	elif game.mode in [game.Mode.GAMES, game.Mode.LOBBY]:
		_draw_multiplayer()
	elif game.mode == game.Mode.DRIVE:
		_draw_controls()
	elif finished and game.event == "TIME TRIAL":
		_draw_trial_results()
	elif finished:
		_draw_results()
	elif race:
		_draw_race()
	if race and race.time < 0.8 and not game.paused: # 3, 2, 1, GO: each one shrinks into place.
		var word := tr("GO") if race.has_started() else str(ceili(-race.time))
		var part := fposmod(race.time, 1.0)
		_centred(word, Vector2(size.x / 2, size.y * 0.42), roundi(lerpf(330.0, 220.0, minf(1.0, part * 4.0))), Color(AMBER if race.has_started() else PAPER, 1.0 - smoothstep(0.7, 1.0, part)))
	if game.paused:
		draw_rect(Rect2(Vector2.ZERO, size), Color(INK, 0.55))
		_draw_panel(tr("RACE GOES ON" if game.rivals else "PAUSED"))
	for n in buttons.size():
		_draw_button(buttons.keys()[n], buttons.values()[n], n)
	if game.mode == game.Mode.CAREER: # Over their boxes.
		for n in range(1, game.CAREER_RACES + 1):
			_draw_career_race(n)


# ---------- Movement ----------

## Seconds since this changed.
func _age(what: String, value: Variant) -> float:
	if what not in since or since[what][0] != value:
		since[what] = [value, clock]
	return clock - since[what][1]


## How far the n-th thing of a page still is from its place: 1 at first, 0 when it is there.
func _away(n: int) -> float:
	return pow(1.0 - clampf((page_age - n * 0.045) / 0.45, 0.0, 1.0), 4.0)


## 1 while this button shows that it was tapped.
func _pushed(button: String) -> float:
	var age := clock - tapped_at
	return 0.0 if button != tapped or age > COVER + 0.05 else minf(1.0, age / 0.1)


## A dark panel between stripes crosses the screen from left to right.
func _draw_wipe() -> void:
	if wipe >= COVER * 2.0:
		return
	var width := size.x * 1.5 + size.y * SLANT # It covers for more than a frame.
	var left := (size.x - width) / 2.0 + (smoothstep(0.0, COVER * 2.0, wipe) * 2.0 - 1.0) * (size.x + width) / 2.0 * 1.15
	for stripe: Array in [[-84.0, 24.0, AMBER], [-50.0, 51.0, RED], [0.0, width, INK], [width - 1.0, 51.0, RED], [width + 60.0, 24.0, AMBER]]:
		_slab(Rect2(left + stripe[0], 0, stripe[1], size.y), stripe[2])


# ---------- Buttons ----------

func _draw_button(button: String, box: Rect2, n: int) -> void:
	var pushed := _pushed(button)
	if button == "LANGUAGE":
		_draw_languages(box)
	elif button == "WAY BACK":
		_draw_way_back(box)
	elif button == "PAUSE":
		_draw_pause(box)
	elif button in ["PREVIOUS", "NEXT"]:
		var d := -1.0 if button == "PREVIOUS" else 1.0
		var arrow: PackedVector2Array = [Vector2(-50, -50), Vector2(-12, -50), Vector2(50, 0), Vector2(-12, 50), Vector2(-50, 50), Vector2(5, 0)]
		draw_colored_polygon(Transform2D(0, Vector2(d * 0.8, 0.8), 0, box.get_center() + Vector2(d * 16.0 * pushed, 0)) * arrow, PAPER.lerp(AMBER, pushed))
	elif button in game.TRACKS:
		_draw_track(button, box, n - 1)
	elif button.begins_with("GAME "):
		var found: Dictionary = game.network.games[button.to_int()]
		_draw_player(box, found.slot, "%d/%d" % [found.players, game.network.MOST_PLAYERS], pushed)
	elif button.begins_with("PAINT "):
		if game.my_paints[game.shown_model] == button.to_int():
			_slab(box.grow(5), PAPER)
		_slab(box.grow(-6.0 * pushed), CarModel.PAINTS[button.to_int()])
	elif has_text(button) and (game.mode == game.Mode.MENU or game.paused):
		_draw_row(button, box, n, pushed)
	elif has_text(button):
		var in_use: bool = button == "USE" and game.shown_model == game.my_model
		var main: bool = button in MAIN and not in_use or button == "RACE AGAIN" and not game.controls.buttons().has("NEXT RACE")
		box.position.y += 200.0 * _away(n) * signf(box.position.y - size.y / 2.0)
		_slab(box, (RED if main else INK.lightened(0.1)).lerp(AMBER, pushed))
		_centred(tr("IN USE" if in_use else button), box.get_center(), text_size(box), PAPER.lerp(INK, pushed))


## The others are drawn in their own way.
func has_text(button: String) -> bool:
	return button not in ["LANGUAGE", "PAUSE", "PREVIOUS", "NEXT", "WAY BACK"] and not button.is_valid_int() \
		and not button.begins_with("PAINT ") and not button.begins_with("GAME ")


## Of the name of a button.
static func text_size(box: Rect2) -> int:
	return mini(84, roundi(box.size.y * 0.75))


## A name on the panel, under a stripe that shoots across when it is tapped. The first one always has its stripe.
func _draw_row(button: String, box: Rect2, n: int, pushed: float) -> void:
	var left := -560.0 * _away(n)
	if n == 0:
		_slab(Rect2(left - 60, box.position.y, 650, box.size.y), RED)
	if pushed:
		_slab(Rect2(-60, box.position.y, 650.0 * pushed, box.size.y), AMBER if n == 0 else RED)
	_text(tr(button), Vector2(left + 74 + 34.0 * pushed, _baseline(box.get_center().y, text_size(box))), text_size(box), PAPER.lerp(INK, pushed) if n == 0 else PAPER)


## All languages, with the one in use lit.
func _draw_languages(box: Rect2) -> void:
	var known := TranslationServer.get_loaded_locales()
	var width := box.size.x / known.size()
	for n in known.size():
		var part := Rect2(box.position + Vector2(n * width + 3, 0), Vector2(width - 6, box.size.y))
		var lit := known[n] == TranslationServer.get_locale()
		_slab(part, AMBER if lit else INK)
		_centred(known[n].to_upper(), part.get_center(), 36, INK if lit else PAPER)


func _draw_way_back(box: Rect2) -> void:
	var car := cars[0]
	_slab(box, RED)
	_centred(tr("MISSED" if car.missed else "OFF ROUTE" if race and car.strayed > Driving.TOO_FAR else "STUCK"), box.position + Vector2(box.size.x / 2 + 2, 19), 30)
	_centred(tr("GO BACK"), box.position + Vector2(box.size.x / 2 - 4, 42), 21)


func _draw_pause(box: Rect2) -> void:
	_slab(box, INK)
	for x: float in [18.0, 37.0]:
		_slab(Rect2(box.position + Vector2(x, 17), Vector2(9, 30)), PAPER)


# ---------- Pages ----------

## Dark, at the left, with stripes along its edge: behind the menu and the pause.
func _draw_panel(title: String) -> void:
	var left := -820.0 * _away(0)
	_slab(Rect2(left - 200, 0, 730, size.y), INK)
	_slab(Rect2(left + 542, 0, 30, size.y), RED)
	_slab(Rect2(left + 584, 0, 12, size.y), AMBER)
	var big := roundi(minf(1.0, 440.0 / _width(title, 150)) * 150.0)
	_text(title, Vector2(left + 68, 148), big)


## The name of a page at the top, next to the button that leaves it. Right of it a line that explains.
func _draw_header(title: String, line := "") -> void:
	var left := -400.0 * _away(0)
	if game.mode != game.Mode.GARAGE:
		draw_rect(Rect2(Vector2.ZERO, size), Color(INK, 0.5))
	var end := left + 290 + _width(title, 84)
	_slab(Rect2(-100, 0, end + 100, 96), INK)
	_slab(Rect2(end + 12, 0, 30, 96), RED)
	_slab(Rect2(end + 54, 0, 12, 96), AMBER)
	_text(title, Vector2(left + 244, 77), 84)
	_text(line, Vector2(size.x - 64 - _width(line, 36), 61), 36)


## The games nearby, or the players of this one.
func _draw_multiplayer() -> void:
	var players: Dictionary[int, Vector2i] = game.network.players
	var line := "SAME WIFI"
	var middle := "SEARCHING" if game.network.games.is_empty() else ""
	if game.mode == game.Mode.LOBBY:
		line = "PLAYERS" if players else "CONNECTING"
		middle = "" if not players or game.network.is_host() and players.size() > 1 else "WAIT PLAYERS" if game.network.is_host() else "WAIT HOST"
	_draw_header(tr(game.event), tr(line))
	_centred(tr(game.notice), Vector2(size.x / 2, 134), 34, AMBER)
	_centred(tr(middle), Vector2(size.x / 2, size.y - 176), 34)
	var n := 0
	for id in players:
		var row := Rect2(size.x / 2 - 420 + n % 2 * 430, 170 + n / 2 * 84, 410, 72)
		_draw_player(row, players[id], tr("YOU") if id == game.network.me() else "", 0.0)
		n += 1


## A paint, a car and a few words about it.
func _draw_player(box: Rect2, slot: Vector2i, words: String, pushed: float) -> void:
	_slab(box, INK.lerp(RED, pushed))
	_slab(Rect2(box.position + Vector2(26, 18), Vector2(36, 36)), CarModel.PAINTS[slot.y])
	_text(Cars.LIST[slot.x].name, box.position + Vector2(84, 51), 44)
	_text(words, box.position + Vector2(box.size.x - 28 - _width(words, 36), 48), 36, Color(PAPER, 0.8))


func _draw_career() -> void:
	_draw_header(tr(game.event), tr(game.chosen))
	_centred(tr("OPENS NEXT"), Vector2(size.x / 2, size.y / 2 + 170), 34)


## Red is the one to win now, a tick is won, a lock is not open yet.
func _draw_career_race(n: int) -> void:
	var box: Rect2 = game.controls.career_box(n)
	box.position.y += size.y * _away(n)
	var middle := box.get_center()
	var won: int = game.career_won[game.chosen]
	var locked := n > won + 1
	_slab(box, (RED if n == won + 1 else INK.lightened(0.15) if locked else INK).lerp(AMBER, _pushed(str(n))))
	_centred(str(n), middle - Vector2(0, 22), 120, Color(PAPER, 0.35 if locked else 1.0))
	if locked:
		draw_rect(Rect2(middle.x - 13, middle.y + 46, 26, 20), Color(PAPER, 0.5))
		draw_arc(middle + Vector2(0, 46), 8, PI, TAU, 16, Color(PAPER, 0.5), 4.0, true)
	elif n <= won:
		draw_polyline([middle + Vector2(-16, 52), middle + Vector2(-4, 64), middle + Vector2(18, 40)], AMBER, 7.0, true)


## The picture of the track from edge to edge, with its name and the best lap below. In amber if Enter would take it.
func _draw_track(place: String, box: Rect2, n: int) -> void:
	const NAME_HEIGHT := 130.0
	var pushed := _pushed(place)
	var text := box.position.x + (84.0 if n == 0 else 50.0)
	box.position.y += size.y * _away(n)
	var axis := box.get_center().y
	if n == 0: # The outer ones fill the corners.
		box = box.grow_side(SIDE_LEFT, 100)
	box = box.grow_side(SIDE_RIGHT, 100 if n == game.TRACKS.size() - 1 else -14)
	var view := _leaning(box.grow_side(SIDE_BOTTOM, -NAME_HEIGHT), axis)
	var wide := maxf(view[1].x - view[3].x, (box.size.y - NAME_HEIGHT) * 16.0 / 9.0) * (1.0 - 0.07 * pushed)
	var middle := (view[0] + view[2]) / 2.0
	var on_picture: PackedVector2Array = []
	for corner in view:
		on_picture.append((corner - middle) / Vector2(wide, wide * 9.0 / 16.0) + Vector2(0.5, 0.5))
	draw_colored_polygon(view, Color.WHITE, on_picture, game.TRACKS[place].picture)
	var top := box.end.y - NAME_HEIGHT
	_slab(Rect2(box.position.x, top, box.size.x, NAME_HEIGHT), INK.lerp(RED, pushed), axis)
	_text(tr(place), Vector2(text + (axis - top) * SLANT, top + 74), 72, AMBER if place == game.chosen and not pushed else PAPER)
	if game.best.has(place):
		_text(tr("BEST") % _clock(game.best[place]), Vector2(text + (axis - top) * SLANT - 10, top + 112), 34)


## The name of the car and its values. They fill up again for each car.
func _draw_garage() -> void:
	const PARTS := 10
	var car: Dictionary = Cars.LIST[game.shown_model]
	var tuning := Cars.tuning(car)
	_draw_header(car.name)
	var shown := floori(minf(_age("car", game.shown_model), page_age) * 30.0)
	var panel := Rect2(64 - 460.0 * _away(1), size.y - 40 - 198, 370, 198)
	var axis := panel.get_center().y
	_slab(panel, INK)
	for n in STATS.size():
		var y := panel.position.y + 27 + n * 29
		var left := panel.position.x + 30 + (axis - y) * SLANT
		var part := 0.25 + 0.75 * inverse_lerp(ranges[n].x, ranges[n].y, tuning.get(STATS[n][1]))
		_text(tr(STATS[n][0]), Vector2(left, _baseline(y, 30)), 30)
		for k in PARTS:
			_slab(Rect2(left + 128 + k * 19, y - 8, 15, 16), AMBER if k < mini(roundi(part * PARTS), shown - n) else Color(PAPER, 0.2))


## The real outline of the track, drawn by a small car as the track gets ready.
func _draw_loading() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), RED)
	var edge := size.x * 0.38
	_slab(Rect2(-200, 0, 200 + edge, size.y), INK)
	_slab(Rect2(edge + 12, 0, 16, size.y), AMBER)
	draw_multiline_string(FONT, Vector2(68, 232), tr(game.chosen), HORIZONTAL_ALIGNMENT_LEFT, edge - 60.0, 112, -1, PAPER)
	_text("%d%%" % roundi(loaded * 100.0), Vector2(60, size.y - 52), 150, AMBER)
	if game.coming == null:
		return
	var line: PackedVector2Array = []
	var place: Track = game.coming.track
	var around := Rect2(place.xs[0], place.zs[0], 0, 0)
	for i in place.count + 1:
		line.append(Vector2(place.xs[i % place.count], place.zs[i % place.count]))
		around = around.expand(line[-1])
	var room := Vector2(size.x - edge - 200.0, size.y - 200.0)
	var to_screen := minf(room.x / around.size.x, room.y / around.size.y)
	line = Transform2D(0, Vector2.ONE * to_screen, 0, Vector2((size.x + edge + 50.0) / 2.0, size.y / 2.0) - around.get_center() * to_screen) * line
	draw_polyline(line, RED.darkened(0.35), 22.0, true)
	var at := loaded * (line.size() - 2) # Between two points.
	var car := line[int(at)].lerp(line[int(at) + 1], fmod(at, 1.0))
	var driven := line.slice(0, int(at) + 1)
	driven.append(car)
	draw_polyline(driven, PAPER, 14.0, true)
	draw_set_transform(car, line[int(at)].angle_to_point(line[int(at) + 1]))
	draw_rect(Rect2(-29, -17, 58, 34), INK)
	draw_rect(Rect2(-24, -12, 48, 24), AMBER)
	draw_rect(Rect2(-4, -10, 15, 20), INK)
	draw_set_transform(Vector2.ZERO)


# ---------- Results ----------

## Over the race, which goes on: places and times, filled in as the others finish.
func _draw_results() -> void:
	const ROW_HEIGHT := 48.0
	var order := race.order(cars, track)
	var panel := Rect2(size.x / 2 - 350, 24, 700, 100 + cars.size() * ROW_HEIGHT)
	var axis := panel.get_center().y
	_slab(Rect2(panel.position, Vector2(panel.size.x, 100)), INK, axis)
	var left := panel.position.x + 32
	var lean := (axis - 82.0) * SLANT
	_place_text(order.find(0), Vector2(left + lean, 104), 100, AMBER)
	_text(tr("BEST LAP"), Vector2(left + 380 + lean, 104), 28, Color(PAPER, 0.7))
	_text(tr("TIME"), Vector2(left + 540 + lean, 104), 28, Color(PAPER, 0.7))
	for place in cars.size():
		var i := order[place]
		var row := Rect2(panel.position.x - (size.x + panel.size.x) / 2.0 * _away(place), 124 + place * ROW_HEIGHT, panel.size.x, ROW_HEIGHT)
		_slab(row, RED if i == 0 else INK.lightened(0.06 * (place % 2)), axis)
		var at := Vector2(row.position.x + 32 + (axis - row.get_center().y) * SLANT, _baseline(row.get_center().y, 38))
		_text(str(place + 1), at, 38)
		_slab(Rect2(at + Vector2(44, -26), Vector2(26, 26)), CarModel.PAINTS[game.slots[i].y])
		_text(Cars.LIST[game.slots[i].x].name + ("  " + tr("YOU") if i == 0 else ""), at + Vector2(90, 0), 38)
		_text(_clock(race.best_laps[i]), at + Vector2(380, 0), 38)
		_text(_clock(race.finishes[i]), at + Vector2(540, 0), 38)
	if game.rivals and not game.network.is_host():
		_centred(tr("WAIT HOST"), Vector2(size.x / 2, panel.end.y + 30), 34)


## Each lap and the total on one line, with the gap to the same one of the ghost below.
func _draw_trial_results() -> void:
	var pale := Color(PAPER, 0.7)
	var panel := Rect2(size.x / 2 - 540 - size.x * _away(0), 70, 1080, 290 if game.ghost_model else 210)
	var axis := panel.get_center().y
	_slab(panel, INK)
	_slab(Rect2(panel.position + Vector2(0, 82), Vector2(panel.size.x, 116)), INK.lightened(0.15), axis)
	var left := panel.position.x + 50
	_text(tr("TIME TRIAL"), Vector2(left + 12, 132), 54, AMBER)
	_slab(Rect2(left, 176, 30, 30), CarModel.PAINTS[game.slots[0].y])
	_text(Cars.LIST[game.slots[0].x].name + "  " + tr("YOU"), Vector2(left + 48, 204), 42)
	if game.ghost_model: # The time to beat.
		_slab(Rect2(left - 14, 300, 30, 30), GhostModel.COLOR)
		_text(Cars.LIST[game.ghost.car].name + "  " + tr("GHOST"), Vector2(left + 34, 328), 42, pale)
	for n in Race.LAPS + 1:
		var total := n == Race.LAPS
		var x := left + 400 + n * 155
		var mine: float = race.finishes[0] if total else _lap_time(game.recording.laps, n)
		var other: float = game.ghost.time if total else _lap_time(game.ghost.laps, n)
		_text(tr("TIME") if total else "%s %d" % [tr("LAP"), n + 1], Vector2(x + 12, 132), 32, pale)
		_text(_clock(mine), Vector2(x, 202), 48 if total else 42, AMBER if mine == race.best_laps[0] else PAPER)
		_text(_gap(mine, other), Vector2(x - 6, 246), 38, _gap_color(mine, other))
		if game.ghost_model:
			_text(_clock(other), Vector2(x - 16, 328), 42, pale)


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
	var width := _width(text, 72) + 60.0
	draw_set_transform(Vector2(size.x / 2, 130), 0.0, Vector2.ONE * grown)
	_slab(Rect2(-width / 2.0, -38, width, 76), Color(INK, 0.6 * alpha))
	_centred(text, Vector2.ZERO, 72, Color(_gap_color(laps[n], other), alpha))
	draw_set_transform(Vector2.ZERO)


## Between the times as they are shown, to agree with them.
static func _gap(seconds: float, other: float) -> String:
	return "" if INF in [seconds, other] else "%+.2f" % ((roundi(seconds * 100.0) - roundi(other * 100.0)) / 100.0)


static func _gap_color(seconds: float, other: float) -> Color:
	return GREEN if seconds < other else RED.lightened(0.3)


# ---------- Race ----------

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
		_centred("N", nitro, 48, tone)

	# Boost: full segments are amber, the one that is charging is red.
	for n in 3:
		var part := Rect2(size.x / 2 - 159 + n * 108, size.y - 38, 102, 18)
		_slab(part, Color(1, 1, 1, 0.3))
		var fill := clampf(car.nitro - n, 0.0, 1.0)
		part.size.x *= fill
		_slab(part, AMBER if fill == 1.0 else RED)


func _draw_race() -> void:
	const AXIS := 62.0
	_draw_controls()
	_draw_map()
	if game.event == "TIME TRIAL":
		_draw_split()
	_slab(Rect2(64, 20, 84, 84), RED, AXIS)
	_centred(tr("LAP"), Vector2(112, 38), 30)
	_centred("%d/%d" % [race.lap(0, cars, track), Race.LAPS], Vector2(103, 75), 50)
	_slab(Rect2(148, 20, 178, 52), Color(INK, 0.85), AXIS)
	_text(_clock(race.lap_time(0)), Vector2(168, 62), 50)
	_slab(Rect2(148, 72, 178, 32), Color(INK, 0.6), AXIS)
	_text(tr("BEST") % _clock(game.best.get(game.chosen, INF)), Vector2(160, 97), 28)
	if cars.size() > 1:
		_slab(Rect2(64, 104, 262, 52), Color(INK, 0.85), AXIS)
		_place_text(game.shown_place, Vector2(76, 150), 60, AMBER if game.shown_place == 0 else PAPER)
		_text(tr("OF") % cars.size(), Vector2(152, 147), 32, Color(PAPER, 0.7))
	if game.paused: # Still there, but no button.
		_draw_pause(Rect2(size.x - 128, 20, 64, 64))


## The whole track, top right.
func _draw_outline() -> void:
	var line: PackedVector2Array = _to_map() * game.world.outline
	map.draw_polyline(line, Color(INK, 0.5), 9.0, true)
	map.draw_polyline(line, Color(1, 1, 1, 0.8), 4.0, true)


func _to_map() -> Transform2D:
	return Transform2D(0, Vector2.ONE * 0.27, 0, Vector2(size.x - 324, 0))


## Every car on it, and the gate to pass.
func _draw_map() -> void:
	var to_map := _to_map()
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


# ---------- Shapes and texts ----------

## The corners of a box that leans. At the height `axis` its sides are where the box has them.
static func _leaning(box: Rect2, axis: float) -> PackedVector2Array:
	var top := Vector2((axis - box.position.y) * SLANT, 0)
	var bottom := Vector2((axis - box.end.y) * SLANT, 0)
	return [box.position + top, Vector2(box.end.x, box.position.y) + top, box.end + bottom, Vector2(box.position.x, box.end.y) + bottom]


## The axis is the middle unless the box is part of a bigger one.
func _slab(box: Rect2, color: Color, axis := NAN) -> void:
	if box.size.x < 1.0: # Too thin to be a shape.
		return
	var corners := _leaning(box, box.get_center().y if is_nan(axis) else axis)
	draw_colored_polygon(corners, color)
	if color.a == 1.0: # Smooth edges. Over a clear one they would show.
		draw_line(corners[0], corners[3], color, 1.0, true)
		draw_line(corners[1], corners[2], color, 1.0, true)


func _text(text: String, at: Vector2, font_size: int, color := PAPER) -> void:
	draw_string(FONT, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)


static func _width(text: String, font_size: int) -> float:
	return FONT.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x


## Of capital letters with their middle at this height.
static func _baseline(middle: float, font_size: int) -> float:
	return middle + font_size * 0.344


## A big number with small letters: 1st, 2nd...
func _place_text(place: int, at: Vector2, font_size: int, color: Color) -> void:
	var number := str(place + 1)
	_text(number, at, font_size, color)
	var ending := tr(["1ST", "2ND", "3RD"][place] if place < 3 else "NTH")
	var ending_size := font_size if ending == "º" else roundi(font_size * 0.45) # This one is small and high already.
	_text(ending, at + Vector2(_width(number, font_size) + 2, 0), ending_size, color)


## Its middle is here.
func _centred(text: String, at: Vector2, font_size: int, color := PAPER) -> void:
	_text(text, Vector2(at.x - _width(text, font_size) / 2.0, _baseline(at.y, font_size)), font_size, color)


static func _clock(seconds: float) -> String:
	if seconds == INF:
		return "-:--.--"
	var hundredths := roundi(seconds * 100.0) # Rounded first, or 59.996 shows as 0:60.00.
	return "%d:%02d.%02d" % [hundredths / 6000, hundredths / 100 % 60, hundredths % 100]
