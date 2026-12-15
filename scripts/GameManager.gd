extends Node


static var GAME_SCENES : Dictionary[int, PackedScene] = {
	#LEVELS.Menu: preload(""), #supposed to place uid of levels
	#LEVELS.Level1: preload(""),
	#LEVELS.Level2: preload(""),
	#LEVELS.Level3: preload("")
}


enum LEVELS {
	Menu,
	Level1,
	Level2,
	Level3,
}


func switch_scenes(change_to : int) -> void:
	get_tree().change_scene_to_packed(GAME_SCENES[change_to])
