class_name LevelSelector
extends Control

signal closed

@export var day_icon: Texture2D
@export var night_icon: Texture2D

var current_level := 0

@onready var left_button: Button = $LeftButton
@onready var right_button: Button = $RightButton
@onready var level_button: Button = $LevelButton
@onready var level_title_label: Label = $LevelTitleLabel
@onready var day_night_indicator: Sprite2D = $DayNightIndicator


func _ready() -> void:
	update_level()


func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed("ui_left") and current_level > 0:
		_on_left_button_pressed()
	elif event.is_action_pressed("ui_right") and current_level < GameManager.levels.size() - 1:
		_on_right_button_pressed()
	elif event.is_action_pressed("ui_cancel"):
		_on_back_button_pressed()
	else:
		return
	get_viewport().set_input_as_handled()


func open() -> void:
	show()
	update_level()


func update_level() -> void:
	var levels := GameManager.levels
	left_button.visible = current_level > 0
	right_button.visible = current_level < levels.size() - 1
	level_button.disabled = levels.is_empty()
	if levels.is_empty():
		level_button.text = ""
		level_title_label.text = "No levels yet"
		return
	var level := levels[current_level]
	level_button.text = "%s %d" % [GameManager.TimeOfDay.keys()[level.time].capitalize(), level.number]
	level_title_label.text = level.title
	day_night_indicator.texture = day_icon if level.time == GameManager.TimeOfDay.DAY else night_icon
	level_button.grab_focus() # so keyboard and gamepad can press it


func _on_left_button_pressed() -> void:
	current_level -= 1
	update_level()


func _on_right_button_pressed() -> void:
	current_level += 1
	update_level()


func _on_back_button_pressed() -> void:
	hide()
	closed.emit()


func _on_level_button_pressed() -> void:
	GameManager.play_level(current_level)
