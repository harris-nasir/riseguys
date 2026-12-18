class_name Hazard
extends Area2D

## put this on any obstacle that should knock the player back
## the obstacle sets these from its own exports, so level design only touches the obstacle

const TILE := Grid.TILE

var enabled := true
var force := 12.0 ## tiles/s
var direction := Vector2.ZERO ## zero knocks away from the center
var carry := Vector2.ZERO ## px/s, the obstacle's own speed added on top, so a fast one can't run through you
var turn := 0.0 ## radians added to the away-from-center direction, spinning things use ±90° to knock along the spin


func _ready() -> void:
	body_entered.connect(_on_body_entered)


func _on_body_entered(body: Node2D) -> void:
	if not enabled or not body.has_method("knockback"):
		return
	var dir := direction.normalized()
	if dir == Vector2.ZERO:
		dir = global_position.direction_to(body.global_position).rotated(turn)
	body.knockback(dir * force * TILE + carry)
