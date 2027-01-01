extends Node
## Runs every test_* method in tests/test_*.gd, then quits with the result.

var checks := 0
var failures := 0
var _name := ""


func _ready() -> void:
	# Never what someone saved on this computer
	Progress.path = "user://test_progress.cfg"
	Progress.reset()
	Wardrobe.path = "user://test_wardrobe.cfg"
	Wardrobe.reset()
	Armoury.path = "user://test_weapons.cfg"
	Armoury.reset()
	var only := OS.get_cmdline_user_args()
	var count := 0
	for file in DirAccess.get_files_at("res://tests"):
		if not file.begins_with("test_") or not file.ends_with(".gd"):
			continue
		if not only.is_empty() and not only.has(file.get_basename()):
			continue
		var suite: Object = load("res://tests/" + file).new()
		for method in suite.get_method_list():
			if (method["name"] as String).begins_with("test_"):
				_name = "%s.%s" % [file.get_basename(), method["name"]]
				count += 1
				@warning_ignore("redundant_await")
				await suite.call(method["name"], self)
	for file: String in [Progress.path, Wardrobe.path]:
		DirAccess.remove_absolute(file)
	print("%d tests, %d checks, %d failures" % [count, checks, failures])
	get_tree().quit(1 if failures > 0 or count == 0 else 0)


func check(passed: bool, message: String) -> void:
	checks += 1
	if not passed:
		failures += 1
		print("FAIL %s: %s" % [_name, message])
