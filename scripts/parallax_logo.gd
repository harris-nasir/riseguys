extends Node2D

## how far it drifts away from the mouse
@export var intensity := 20.0
@export var smoothing := 5.0

var start_position: Vector2


func _ready() -> void:
	start_position = position


func _process(delta: float) -> void:
	var screen_size := get_viewport().get_visible_rect().size
	if screen_size == Vector2.ZERO:
		return
	var mouse := get_viewport().get_mouse_position().clamp(Vector2.ZERO, screen_size)
	var offset := mouse / screen_size * 2.0 - Vector2.ONE # -1 to 1 from the screen center
	position = position.lerp(start_position - offset * intensity, smoothing * delta)
