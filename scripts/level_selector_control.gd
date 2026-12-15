extends Control


var current_level : int = 0
@onready var left_button: Button = $LeftButton
@onready var right_button: Button = $RightButton
@onready var level_1_button: Button = $Level1Button
@onready var level_2_button: Button = $Level2Button
@onready var level_3_button: Button = $Level3Button
var LEVELS_TO_SELECT : Dictionary[int, Button] = {}


enum LEVEL_SELECTOR {
	Level1,
	Level2,
	Level3,
}


func _ready() -> void:
	LEVELS_TO_SELECT = {
	LEVEL_SELECTOR.Level1 : level_1_button,
	LEVEL_SELECTOR.Level2 : level_2_button,
	LEVEL_SELECTOR.Level3: level_3_button,
	}
	update_level_buttons()


func _on_left_button_pressed() -> void:
	current_level -= 1
	update_level_buttons()


func _on_right_button_pressed() -> void:
	current_level += 1
	update_level_buttons()


func _on_menu_button_pressed() -> void:
	visible = false


func update_level_buttons() -> void:
	for i in LEVELS_TO_SELECT.size():
		LEVELS_TO_SELECT[i].visible = false
	LEVELS_TO_SELECT[current_level].visible = true
	left_button.visible = current_level > 0
	right_button.visible = current_level < LEVELS_TO_SELECT.size() - 1


#func _on_level_1_button_pressed() -> void:
	#GameManager.switch_scenes(GameManager.LEVELS.Level1)


#func _on_level_2_button_pressed() -> void:
	#GameManager.switch_scenes(GameManager.LEVELS.Level2)


#func _on_level_3_button_pressed() -> void:
	#GameManager.switch_scenes(GameManager.LEVELS.Level3)
