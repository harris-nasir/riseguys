@tool
class_name Checkpoint
extends Area2D

const TILE := Grid.TILE

@export_range(1, 50, 1, "suffix:tiles") var width := 1:
	set(value):
		width = value
		resize()
@export_range(1, 50, 1, "suffix:tiles") var height := 4:
	set(value):
		height = value
		resize()

@onready var collider: CollisionShape2D = $Collider


func _ready() -> void:
	collider.shape = collider.shape.duplicate()
	resize()
	if not Engine.is_editor_hint():
		body_entered.connect(_on_body_entered)


## the last one touched is where the player comes back
func _on_body_entered(body: Node2D) -> void:
	if body is PlayerCharacter:
		body.checkpoint = self


func resize() -> void:
	if not is_node_ready():
		return
	var size := Vector2(width, height) * TILE
	collider.shape.size = size
	collider.position = Vector2(0, -size.y / 2.0)
	queue_redraw()


func _draw() -> void:
	if Engine.is_editor_hint() or not OS.is_debug_build() or not is_node_ready():
		return
	var size: Vector2 = collider.shape.size
	draw_rect(Rect2(collider.position - size / 2.0, size), collider.debug_color)
