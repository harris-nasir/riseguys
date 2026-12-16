class_name Hazard
extends Area2D

## put this on any obstacle that should knock the player back
## the obstacle sets these from its own exports, so level design only touches the obstacle

const TILE := 96.0

var enabled := true
var force := 12.0 ## tiles/s
var direction := Vector2.ZERO ## zero knocks away from the center


func _ready() -> void:
	body_entered.connect(on_body_entered)


func on_body_entered(body: Node2D) -> void:
	if not enabled or not body.has_method("knockback"):
		return
	var dir := direction.normalized()
	if dir == Vector2.ZERO:
		dir = global_position.direction_to(body.global_position)
	body.knockback(dir * force * TILE)
