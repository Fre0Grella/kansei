extends SceneTree
## Rules of docs/architecture.md that can be read from the code itself.
## Run: godot --headless --path game -s tests/code.gd

const FOLDERS: Array[String] = ["res://src", "res://sandbox", "res://sandbox/places", "res://tests"]
## The simulation, lowest first: a script may name itself and those before it.
const SIMULATION: Array[String] = ["Tuning", "Cars", "Track", "TrainingGround", "DesertTrack", "CarState", "Driving", "Bot", "Race", "Ghost"]
## What the simulation may not know: the scene, the screen, the phone and the clock.
const OUTSIDE := "Input|FileAccess|ConfigFile|DisplayServer|Engine|OS|Time|Node|Node2D|Node3D|Control|SceneTree|get_tree"
const COPY := 6 # Lines in a row that may not appear twice.
## Called by Godot.
const CALLBACKS: Array[String] = ["_init", "_ready", "_process", "_physics_process", "_input", "_draw", "_notification"]

var _failures := 0
var _code: Dictionary[String, PackedStringArray] = {} # Lines of each script, without comments and empty lines.


func _init() -> void:
	var comment := RegEx.create_from_string("(^|\\s)#+( .*)?$")
	for folder in FOLDERS:
		for file in DirAccess.get_files_at(folder):
			if not file.ends_with(".gd"):
				continue
			var path := folder.path_join(file)
			_check((load(path) as GDScript).can_instantiate(), path + " should have no errors or warnings")
			var lines: PackedStringArray = []
			for line in FileAccess.get_file_as_string(path).split("\n"):
				line = comment.sub(line, "").strip_edges()
				if line:
					lines.append(line)
			_code[path] = lines
	_test_simulation_stands_alone()
	_test_no_copies()
	_test_nothing_unused()
	print("FAILED: %d" % _failures if _failures else "All code rules hold")
	quit(1 if _failures else 0)


func _check(ok: bool, message: String) -> void:
	if not ok:
		_failures += 1
		printerr("FAIL: " + message)


func _test_simulation_stands_alone() -> void:
	var outside := RegEx.create_from_string("res://|\\b(%s)\\b" % OUTSIDE)
	for path in _code:
		if not path.begins_with("res://src/"):
			continue
		var text := "\n".join(_code[path])
		var level := SIMULATION.find(path.get_file().get_basename().to_pascal_case())
		_check(level >= 0, path + " needs a place in SIMULATION")
		for other: String in SIMULATION.slice(level + 1):
			_check(RegEx.create_from_string("\\b%s\\b" % other).search(text) == null, "%s should not use %s" % [path, other])
		var found := outside.search(text)
		_check(found == null, "%s should not use %s" % [path, found.get_string() if found else ""])


func _test_no_copies() -> void:
	var seen: Dictionary[String, String] = {}
	for path in _code:
		for n in _code[path].size() - COPY + 1:
			var block := "\n".join(_code[path].slice(n, n + COPY))
			_check(block not in seen, "%s and %s share these lines:\n%s" % [seen.get(block, ""), path, block])
			seen[block] = path


func _test_nothing_unused() -> void:
	var count: Dictionary[String, int] = {}
	var word := RegEx.create_from_string("\\w+")
	var defined := RegEx.create_from_string("(?m)^(static )?(func|const|var|signal|enum) (?<name>\\w+)")
	for path in _code:
		for found in word.search_all("\n".join(_code[path])):
			count[found.get_string()] = count.get(found.get_string(), 0) + 1
	for path in _code:
		for found in defined.search_all("\n".join(_code[path])):
			var name := found.get_string("name")
			_check(count[name] > 1 or name in CALLBACKS, "%s is never used in %s" % [name, path])
