class_name Grabbable
extends CharacterBody2D

## Anything the player can grab, push and pull.
## While held, the player's GRAB state moves it; otherwise it just falls.

var is_held := false


func _physics_process(delta: float) -> void:
	if is_held:
		return
	
	velocity.x = 0
	velocity += get_gravity() * delta
	move_and_slide()
