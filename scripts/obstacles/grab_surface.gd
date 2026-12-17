class_name GrabSurface
extends Area2D

var enabled := true


func _ready() -> void:
	body_entered.connect(_on_body_entered)
	body_exited.connect(_on_body_exited)


func _on_body_entered(body: Node2D) -> void:
	if body is PlayerCharacter:
		body.grab_surface = self


func _on_body_exited(body: Node2D) -> void:
	# while hanging the player trails it a little, so don't drop them for that
	if body is PlayerCharacter and body.grab_surface == self and body.active_state != PlayerCharacter.State.HANG:
		body.grab_surface = null
