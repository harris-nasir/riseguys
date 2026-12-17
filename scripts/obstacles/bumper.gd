@tool
class_name Bumper
extends StaticBody2D

## round and solid, knocks the player away from its center on touch
## crates just bump into it

const TILE := Grid.TILE
const REACH := 8.0 ## px the hazard sticks out past the body, so it hits before the player is stopped

@export var enabled := true:
	set(value):
		enabled = value
		if is_node_ready() and not Engine.is_editor_hint():
			hazard.enabled = value
		queue_redraw()
@export_range(0.25, 10, 0.25, "suffix:tiles") var radius := 0.75:
	set(value):
		radius = value
		resize()
@export_custom(PROPERTY_HINT_NONE, "suffix:tiles/s") var force := 12.0

@onready var collider: CollisionShape2D = $Collider
@onready var hazard: Hazard = $Hazard
@onready var hazard_shape: CollisionShape2D = $Hazard/Shape


func _ready() -> void:
	collider.shape = collider.shape.duplicate()
	hazard_shape.shape = hazard_shape.shape.duplicate()
	resize()
	if not Engine.is_editor_hint():
		hazard.enabled = enabled
		hazard.force = force


func resize() -> void:
	if not is_node_ready():
		return
	collider.shape.radius = radius * TILE
	hazard_shape.shape.radius = radius * TILE + REACH
	queue_redraw()


func _draw() -> void:
	draw_circle(Vector2.ZERO, radius * TILE, Color(0.9, 0.25, 0.5) if enabled else Color(0.5, 0.5, 0.5))
	draw_circle(Vector2.ZERO, radius * TILE * 0.6, Color(1, 0.6, 0.75))
