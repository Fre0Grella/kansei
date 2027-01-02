extends Node
## Fingers and keys: steering at the bottom, nitro above it, on both sides, and the buttons.

const CarModel := preload("res://sandbox/car_model.gd")
const SWIPE := 60.0 # Pixels.
const BACK := Rect2(44, 20, 160, 56)
## They act at once, the others when the stripes cover the screen.
const QUICK: Array[String] = ["PAUSE", "RESUME", "PREVIOUS", "NEXT", "USE", "LANGUAGE", "WAY BACK", "YARD"]
const ENTRIES: Array[String] = ["SINGLE RACE", "CAREER", "TIME TRIAL", "MULTIPLAYER", "FREE PLAY", "GARAGE"] # Of the menu.

var game: Node3D
var touches := {}
var swipe_from := {} # Finger -> where it touched the screen outside a button.
var want_boost := false


## What can be tapped now, and where.
func buttons() -> Dictionary[String, Rect2]:
	var end: Vector2 = game.hud.size
	var middle := end / 2.0
	if game.loading:
		return {}
	if game.mode == game.Mode.MENU:
		var languages := 72 * TranslationServer.get_loaded_locales().size()
		var menu := _column(ENTRIES)
		menu["LANGUAGE"] = Rect2(end.x - 64 - languages, 20, languages, 56)
		return menu
	if game.mode == game.Mode.GARAGE:
		var garage: Dictionary[String, Rect2] = {
			"MENU": BACK, "PREVIOUS": Rect2(64, middle.y - 48, 72, 96), "NEXT": Rect2(end.x - 136, middle.y - 48, 72, 96),
			"USE": Rect2(end.x - 344, end.y - 132, 280, 92),
		}
		for n in CarModel.PAINTS.size(): # Two rows between the values and the button.
			garage["PAINT %d" % n] = Rect2(middle.x - 168 + n % 6 * 66, end.y - 172 + n / 6 * 66, 56, 56)
		return garage
	if game.mode == game.Mode.GAMES:
		var found: Dictionary[String, Rect2] = { "MENU": BACK, "CREATE GAME": Rect2(middle.x - 170, end.y - 132, 340, 76) }
		for number: int in game.network.games.keys().slice(0, 4):
			found["GAME %d" % number] = row_box(found.size() - 2)
		return found
	if game.mode == game.Mode.LOBBY:
		var lobby: Dictionary[String, Rect2] = { "MENU": BACK }
		if game.network.is_host() and game.network.players.size() > 1:
			lobby["START RACE"] = Rect2(middle.x - 170, end.y - 132, 340, 76)
		return lobby
	if game.mode == game.Mode.TRACKS:
		var cards: Dictionary[String, Rect2] = { "MENU": BACK }
		var width: float = end.x / game.TRACKS.size()
		for track: String in game.TRACKS:
			cards[track] = Rect2((cards.size() - 1) * width, 104, width, end.y - 104)
		return cards
	if game.mode == game.Mode.CAREER:
		var open: Dictionary[String, Rect2] = { "MENU": BACK }
		for n in range(1, mini(game.career_won[game.chosen] + 1, game.CAREER_RACES) + 1):
			open[str(n)] = career_box(n)
		return open
	if game.paused:
		var choices: Array[String] = ["RESUME", "RESTART", "MENU"]
		if game.rivals: # Nobody starts again alone.
			choices.erase("RESTART")
		return _column(choices)
	if game.mode == game.Mode.RACE and game.race.has_finished(0):
		var names: Array[String] = ["MENU"]
		if game.rivals.is_empty() or game.network.is_host():
			names.append("RACE AGAIN")
		if game.event == "CAREER" and game.career_race <= game.career_won[game.chosen] and game.career_race < game.CAREER_RACES:
			names.append("NEXT RACE")
		var row: Dictionary[String, Rect2] = {}
		for n in names.size():
			row[names[n]] = Rect2(middle.x + 10 + (n - names.size() / 2.0) * 280, end.y - 92, 260, 64)
		return row
	var shown: Dictionary[String, Rect2] = { "PAUSE": Rect2(end.x - 128, 20, 64, 64) }
	if game.mode == game.Mode.DRIVE:
		shown = { "MENU": BACK, "YARD": Rect2(224, 20, 330, 56) }
	if _needs_way_back():
		shown["WAY BACK"] = Rect2(middle.x - 150, 88, 300, 56)
	return shown


## One below the other on the panel at the left, the first one bigger.
func _column(names: Array[String]) -> Dictionary[String, Rect2]:
	var column: Dictionary[String, Rect2] = {}
	for n in names.size():
		column[names[n]] = Rect2(40, 237 + n * 76, 440, 66) if n else Rect2(40, 186, 440, 112)
	return column


func career_box(n: int) -> Rect2:
	var middle: Vector2 = game.hud.size / 2.0
	return Rect2(middle.x + (n - 1 - game.CAREER_RACES / 2.0) * 200 + 12, middle.y - 70, 176, 176)


## Of a game found nearby: one below the other.
func row_box(n: int) -> Rect2:
	return Rect2(game.hud.size.x / 2 - 260, 170 + n * 84, 520, 72)


## True when the player steers.
func _is_driving() -> bool:
	return game.mode == game.Mode.DRIVE or game.mode == game.Mode.RACE and not game.paused and not game.race.has_finished(0)


## Stuck in free play, or also off the route in a race.
func _needs_way_back() -> bool:
	return game.cars[0].rest_time > Driving.STUCK_TIME if game.mode == game.Mode.DRIVE else Driving.needs_respawn(game.cars[0])


func _zone(at: Vector2) -> String:
	var size: Vector2 = game.hud.size
	if not _is_driving() or at.y < size.y * 0.2:
		return ""
	var side := "L" if at.x < size.x * 0.4 else "R" if at.x > size.x * 0.6 else ""
	if side == "":
		return ""
	return side if at.y > size.y * 0.68 else "N" + side


## Of the player: -1 left, 1 right.
func steering() -> float:
	return float(pressed("R")) - float(pressed("L"))


func take_boost() -> bool:
	var boost := want_boost
	want_boost = false
	return boost


func pressed(zone: String) -> bool:
	return zone in touches.values()


## Forgets the fingers on the screen.
func release() -> void:
	touches.clear()
	want_boost = false


func _input(event: InputEvent) -> void:
	if event is InputEventKey and not event.echo:
		_key(event.keycode, event.pressed)
	elif event is InputEventScreenTouch and not event.pressed:
		touches.erase(event.index)
		var way: float = event.position.x - swipe_from.get(event.index, event.position).x
		swipe_from.erase(event.index)
		if game.mode == game.Mode.GARAGE and absf(way) > SWIPE:
			game._press("PREVIOUS" if way > 0.0 else "NEXT")
	elif event is InputEventScreenTouch or event is InputEventScreenDrag:
		if event is InputEventScreenTouch:
			var shown := buttons()
			for button in shown:
				if shown[button].grow(10).has_point(event.position):
					_tap(button)
					return
			swipe_from[event.index] = event.position
		elif game.mode == game.Mode.MENU:
			game.camera.menu_turn -= event.relative.x * 0.006
		var zone := _zone(event.position)
		if zone == "":
			touches.erase(event.index)
			return
		if zone.begins_with("N") and not str(touches.get(event.index, "")).begins_with("N"):
			want_boost = true
		touches[event.index] = zone


func _tap(button: String) -> void:
	if game.hud.is_closing():
		return
	game.hud.show_tap(button)
	if button not in QUICK and not button.begins_with("PAINT "):
		await game.hud.cover()
	if buttons().has(button): # The others may have started the race meanwhile.
		game._press(button)


## The same controls on a computer: arrows or A and D, also to choose a track, space for nitro, R way back, P pause,
## Escape as the Android back button, Enter for the big button on the screen.
func _key(key: Key, down: bool) -> void:
	var side: String = { KEY_LEFT: "L", KEY_A: "L", KEY_RIGHT: "R", KEY_D: "R" }.get(key, "")
	if not down:
		touches.erase(key)
	elif key == KEY_ESCAPE:
		game._go_back()
	elif side != "" and _is_driving():
		touches[key] = side
	elif side != "" and game.mode == game.Mode.TRACKS:
		var names: Array = game.TRACKS.keys()
		game.chosen = names[posmod(names.find(game.chosen) + (1 if side == "R" else -1), names.size())]
	elif key == KEY_SPACE and _is_driving():
		want_boost = true
	else:
		var shown := buttons()
		for button: String in { KEY_LEFT: ["PREVIOUS"], KEY_RIGHT: ["NEXT"], KEY_R: ["WAY BACK"], KEY_P: ["PAUSE", "RESUME"], KEY_ENTER: ["RESUME", "NEXT RACE", "RACE AGAIN", "SINGLE RACE", game.chosen, "USE", "START RACE", "CREATE GAME"] }.get(key, []):
			if shown.has(button):
				game._press(button)
				return
