extends Control

@onready var bg_color = $"Background/BG color"
@onready var IG_logo = $"logo IG"
@onready var IG_logo_anim = $"logo IG/logo IG Fade"
@onready var RG_logo = $"Node 2D/Logo RG"
@onready var RG_logo_anim = $"Node 2D/Logo RG/AnimationPlayer"
@onready var music = $Main001Demo150Bpm44_1Khz

const CINEMATIC := "res://scenes/cinematic.tscn"

var can_start := false

# Called when the node enters the scene tree for the first time.
func _ready() -> void:
	RG_logo.hide()
	music.play()
	IG_logo_anim.play("Fade")

func _on_logo_ig_fade_animation_finished(_anim_name: StringName) -> void:
	RG_logo.show()
	bg_color.play("Black To Brighter")
	RG_logo_anim.play("jump in")
	can_start = true

# any key, click or gamepad button starts the game once the title logo is in
func _input(event: InputEvent) -> void:
	var pressed := event.is_pressed() and not event.is_echo()
	if not can_start or not pressed or event is InputEventMouseMotion:
		return
	can_start = false
	RG_logo_anim.play("size out")
	await RG_logo_anim.animation_finished
	get_tree().change_scene_to_file(CINEMATIC)
