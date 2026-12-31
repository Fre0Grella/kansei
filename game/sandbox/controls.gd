extends Node
## Fingers and keys: steering at the bottom, nitro above it, on both sides, and the buttons.

const SWIPE := 60.0 # Pixels.

var game: Node3D
var touches := {}
var swipe_from := {} # Finger -> where it touched the screen outside a button.
var touched := false # The player has taken the wheel.
var want_boost := false


## What can be tapped now, and where.
func buttons() -> Dictionary[String, Rect2]:
	var end: Vector2 = game.hud.size
	var middle := end / 2.0
	if game.loading:
		return {}
	if game.mode == game.Mode.MENU:
		return {
			"CAREER": Rect2(64, middle.y - 222, 340, 76), "SINGLE RACE": Rect2(64, middle.y - 130, 340, 76), "TIME TRIAL": Rect2(64, middle.y - 38, 340, 76),
			"FREE PLAY": Rect2(64, middle.y + 54, 340, 76), "GARAGE": Rect2(64, middle.y + 146, 340, 76),
			"LANGUAGE": Rect2(end.x - 64 - 72 * TranslationServer.get_loaded_locales().size(), 20, 72 * TranslationServer.get_loaded_locales().size(), 56),
		}
	if game.mode == game.Mode.GARAGE:
		return {
			"MENU": Rect2(64, 20, 180, 56), "PREVIOUS": Rect2(64, middle.y - 48, 72, 96), "NEXT": Rect2(end.x - 136, middle.y - 48, 72, 96),
			"USE": Rect2(end.x - 344, end.y - 132, 280, 92),
		}
	if game.mode == game.Mode.TRACKS:
		return { "MENU": Rect2(64, 20, 180, 56), "VALLEY": Rect2(middle.x - 256, middle.y - 150, 512, 352) }
	if game.mode == game.Mode.CAREER:
		var open: Dictionary[String, Rect2] = { "MENU": Rect2(64, 20, 180, 56) }
		for n in range(1, mini(game.career_won + 1, game.CAREER_RACES) + 1):
			open[str(n)] = career_box(n)
		return open
	if game.paused:
		return { "RESUME": Rect2(middle.x - 130, middle.y - 30, 260, 64), "RESTART": Rect2(middle.x - 130, middle.y + 50, 260, 64), "MENU": Rect2(middle.x - 130, middle.y + 130, 260, 64) }
	if game.mode == game.Mode.RACE and game.race.has_finished(0):
		var names: Array[String] = ["MENU", "RACE AGAIN"]
		if game.event == "CAREER" and game.career_race <= game.career_won and game.career_race < game.CAREER_RACES:
			names.append("NEXT RACE")
		var row: Dictionary[String, Rect2] = {}
		for n in names.size():
			row[names[n]] = Rect2(middle.x + 10 + (n - names.size() / 2.0) * 280, end.y - 92, 260, 64)
		return row
	var shown: Dictionary[String, Rect2] = { "PAUSE": Rect2(end.x - 128, 20, 64, 64) }
	if game.mode == game.Mode.DRIVE:
		shown = { "MENU": Rect2(64, 20, 140, 56), "YARD": Rect2(216, 20, 330, 56) }
	if _needs_way_back():
		shown["WAY BACK"] = Rect2(middle.x - 150, 88, 300, 56)
	return shown


func career_box(n: int) -> Rect2:
	var middle: Vector2 = game.hud.size / 2.0
	return Rect2(middle.x + (n - 1 - game.CAREER_RACES / 2.0) * 200 + 12, middle.y - 70, 176, 176)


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
					game._press(button)
					return
			swipe_from[event.index] = event.position
		elif game.mode == game.Mode.MENU:
			game.camera.menu_turn -= event.relative.x * 0.006
		var zone := _zone(event.position)
		if zone == "":
			touches.erase(event.index)
			return
		touched = true
		if zone.begins_with("N") and not str(touches.get(event.index, "")).begins_with("N"):
			want_boost = true
		touches[event.index] = zone


## The same controls on a computer: arrows or A and D, space for nitro, R way back, P pause,
## Escape as the Android back button, Enter for the big button on the screen.
func _key(key: Key, down: bool) -> void:
	var side: String = { KEY_LEFT: "L", KEY_A: "L", KEY_RIGHT: "R", KEY_D: "R" }.get(key, "")
	if not down:
		touches.erase(key)
	elif key == KEY_ESCAPE:
		game._go_back()
	elif side != "" and _is_driving():
		touched = true
		touches[key] = side
	elif key == KEY_SPACE and _is_driving():
		touched = true
		want_boost = true
	else:
		var shown := buttons()
		for button: String in { KEY_LEFT: ["PREVIOUS"], KEY_RIGHT: ["NEXT"], KEY_R: ["WAY BACK"], KEY_P: ["PAUSE", "RESUME"], KEY_ENTER: ["RESUME", "NEXT RACE", "RACE AGAIN", "SINGLE RACE", "VALLEY", "USE"] }.get(key, []):
			if shown.has(button):
				game._press(button)
				return
