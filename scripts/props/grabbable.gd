class_name Grabbable
extends CharacterBody2D

## anything the player can grab, push and pull
## while held the player's GRAB state moves it, otherwise it just falls

var is_held := false
var start_position: Vector2


func _ready() -> void:
	start_position = global_position


## called by kill zones, goes back to where it was placed so a lost crate can't block a puzzle
func die() -> void:
	is_held = false # the player lets go of it
	global_position = start_position
	velocity = Vector2.ZERO
	reset_physics_interpolation()


## floor within snap distance, steadier than is_on_floor() which flickers when squeezed against things
func is_grounded() -> bool:
	return is_on_floor() or test_move(global_transform, Vector2.DOWN * floor_snap_length)


func _physics_process(delta: float) -> void:
	if is_held:
		return
	
	velocity.x = 0
	velocity += get_gravity() * delta
	move_and_slide()
