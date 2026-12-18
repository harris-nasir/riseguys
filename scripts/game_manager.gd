extends Node

enum Screen {
	MENU,
	INTRO,
}
enum TimeOfDay {
	DAY,
	NIGHT,
}

class LevelInfo:
	var path: String
	var number: int
	var title: String
	var time: TimeOfDay

const FINISH_PAUSE := 2.0 ## seconds the level stays frozen on the qualified banner
const BANKS: Array[String] = [
	"res://fmod_banks/Desktop/Master.bank",
	"res://fmod_banks/Desktop/Music.bank",
	"res://fmod_banks/Desktop/Player.bank",
]
const SCREEN_PATHS: Dictionary[Screen, String] = {
	Screen.MENU: "res://scenes/menu.tscn",
	Screen.INTRO: "res://scenes/cinematic.tscn",
}
## any scene saved in these folders is a level, its number and title come from the file name: 2_conveyor_chaos.tscn
const LEVEL_FOLDERS: Dictionary[TimeOfDay, String] = {
	TimeOfDay.DAY: "res://scenes/levels/day",
	TimeOfDay.NIGHT: "res://scenes/levels/night",
}

var levels: Array[LevelInfo] = []
var intro_seen := false


func _ready() -> void:
	# once for the whole game, so scenes don't each need a bank loader
	var bank_loader: Node = ClassDB.instantiate("FmodBankLoader")
	bank_loader.set("bank_paths", BANKS)
	add_child(bank_loader)
	levels = find_levels()


func switch_scenes(screen: Screen) -> void:
	get_tree().change_scene_to_file(SCREEN_PATHS[screen])


## the first level plays the intro cinematic first, once per session
func play_level(index: int) -> void:
	if index == 0 and not intro_seen:
		intro_seen = true
		switch_scenes(Screen.INTRO)
		return
	if index >= levels.size():
		switch_scenes(Screen.MENU)
		return
	get_tree().change_scene_to_file(levels[index].path)


func finish_level() -> void:
	get_tree().paused = true
	await get_tree().create_timer(FINISH_PAUSE).timeout
	get_tree().paused = false
	var next := level_index(get_tree().current_scene.scene_file_path) + 1
	if next > 0 and next < levels.size():
		play_level(next)
	else:
		switch_scenes(Screen.MENU)


func level_index(path: String) -> int:
	for i in levels.size():
		if levels[i].path == path:
			return i
	return -1


func find_levels() -> Array[LevelInfo]:
	var found: Array[LevelInfo] = []
	for time in LEVEL_FOLDERS:
		var folder := LEVEL_FOLDERS[time]
		for file in ResourceLoader.list_directory(folder):
			if file.get_extension() != "tscn":
				continue
			var file_name := file.get_basename()
			var number := file_name.get_slice("_", 0)
			if not number.is_valid_int():
				push_warning("%s is skipped, its name needs to start with its level number, like 1_%s.tscn" % [folder.path_join(file), file_name])
				continue
			var level := LevelInfo.new()
			level.path = folder.path_join(file)
			level.number = number.to_int()
			level.title = file_name.trim_prefix(number + "_").capitalize()
			level.time = time
			found.append(level)
	found.sort_custom(func(a: LevelInfo, b: LevelInfo) -> bool:
		return a.number < b.number if a.number != b.number else a.time < b.time)
	return found
