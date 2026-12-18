@tool
class_name KillZone
extends Area2D

const TILE := Grid.TILE

@export var enabled := true
@export_range(1, 500, 1, "suffix:tiles") var width := 4:
	set(value):
		width = value
		resize()
@export_range(1, 100, 1, "suffix:tiles") var height := 1:
	set(value):
		height = value
		resize()

@onready var collider: CollisionShape2D = $Collider


func _ready() -> void:
	collider.shape = collider.shape.duplicate()
	resize()
	if not Engine.is_editor_hint():
		body_entered.connect(_on_body_entered)


func _on_body_entered(body: Node2D) -> void:
	if enabled and body.has_method("die"):
		body.die()


func resize() -> void:
	if not is_node_ready():
		return
	collider.shape.size = Vector2(width, height) * TILE
	queue_redraw()


func _draw() -> void:
	if Engine.is_editor_hint() or not OS.is_debug_build() or not is_node_ready():
		return
	var size: Vector2 = collider.shape.size
	draw_rect(Rect2(collider.position - size / 2.0, size), collider.debug_color)
