extends Control

const TEXT_SPEED := 35.0 ## characters per second
const SLIDES: Array[Dictionary] = [
	{
		"image": preload("res://art/cinematics/intro_art_1.png"),
		"text": "Once upon a time, there was a television show called Fallen Stumbles.",
	},
	{
		"image": preload("res://art/cinematics/intro_art_2.png"),
		"text": "It was a game show full of contests and challenges, where numerous contestants competed for an extraordinary prize: making the winner's dream come true!",
	},
	{
		"image": preload("res://art/cinematics/intro_art_3.png"),
		"text": "Although the show seemed colorful and fun, behind the scenes, it was a nightmare.",
	},
	{
		"image": preload("res://art/cinematics/intro_art_4.png"),
		"text": "The contestants suffered in silence. They couldn't escape or quit. Everything was presented as just part of the show.",
	},
	{
		"image": preload("res://art/cinematics/intro_art_5.png"),
		"text": "However, all hope was not lost... There was one contestant who had grown tired of the abuse in these games.",
	},
	{
		"image": preload("res://art/cinematics/intro_art_6.png"),
		"text": "And so, he planned a new chapter called: REVOLUTION!",
	},
]

var current_slide := 0
var typing: Tween

@onready var cinematic_art: Sprite2D = $CinematicArt
@onready var dialogue_text: RichTextLabel = $DialogueBox/MarginContainer/DialogueText
@onready var fade_animation: AnimationPlayer = $FadeRect/AnimationPlayer


func _ready() -> void:
	fade_animation.play("fade_in")
	show_slide()


func _input(event: InputEvent) -> void:
	var mouse := event as InputEventMouseButton
	var clicked := mouse != null and mouse.pressed and mouse.button_index == MOUSE_BUTTON_LEFT
	if event.is_action_pressed("ui_cancel"):
		finish() # esc / gamepad back skips the whole cinematic
	elif clicked or event.is_action_pressed("ui_accept"):
		if typing.is_running():
			typing.kill()
			dialogue_text.visible_ratio = 1.0
		elif current_slide < SLIDES.size() - 1:
			current_slide += 1
			show_slide()
		else:
			finish()


func show_slide() -> void:
	var slide := SLIDES[current_slide]
	cinematic_art.texture = slide.image
	dialogue_text.text = slide.text
	dialogue_text.visible_ratio = 0.0
	var duration := dialogue_text.get_total_character_count() / TEXT_SPEED
	typing = create_tween()
	typing.tween_property(dialogue_text, "visible_ratio", 1.0, duration)


func finish() -> void:
	set_process_input(false)
	GameManager.intro_seen = true
	GameManager.play_level(0)
