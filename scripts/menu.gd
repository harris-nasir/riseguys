extends Control

var can_start := false

@onready var background_animation: AnimationPlayer = $Background/AnimationPlayer
@onready var indizu_logo_animation: AnimationPlayer = $IndizuLogo/AnimationPlayer
@onready var rise_guys_logo: Sprite2D = $ParallaxLogo/RiseGuysLogo
@onready var rise_guys_logo_animation: AnimationPlayer = $ParallaxLogo/RiseGuysLogo/AnimationPlayer
@onready var level_selector: LevelSelector = $LevelSelector/LevelSelectorControl


func _ready() -> void:
	rise_guys_logo.hide()
	level_selector.hide()
	level_selector.closed.connect(_on_level_selector_closed)
	indizu_logo_animation.play("fade")


# any key, click or gamepad button opens the level selector once the title logo is in
func _input(event: InputEvent) -> void:
	var pressed := event.is_pressed() and not event.is_echo()
	if not can_start or not pressed or event is InputEventMouseMotion:
		return
	can_start = false
	get_viewport().set_input_as_handled() # the same press would also click a selector button
	rise_guys_logo_animation.play("size_out")
	await rise_guys_logo_animation.animation_finished
	level_selector.open()


func _on_indizu_logo_animation_finished(_anim_name: StringName) -> void:
	rise_guys_logo.show()
	background_animation.play("brighten")
	rise_guys_logo_animation.play("jump_in")
	can_start = true


func _on_level_selector_closed() -> void:
	rise_guys_logo_animation.play_backwards("size_out")
	await rise_guys_logo_animation.animation_finished
	can_start = true
