@tool
class_name FinishLine
extends Area2D

const TILE := Grid.TILE
const CHECKER_SIZE := TILE / 4.0

@export_range(1, 50, 1, "suffix:tiles") var width := 1:
	set(value):
		width = value
		resize()
@export_range(1, 50, 1, "suffix:tiles") var height := 4:
	set(value):
		height = value
		resize()

@onready var collider: CollisionShape2D = $Collider
@onready var banner: CanvasLayer = $Banner


func _ready() -> void:
	collider.shape = collider.shape.duplicate()
	resize()
	if not Engine.is_editor_hint():
		body_entered.connect(_on_body_entered)


func _on_body_entered(body: Node2D) -> void:
	if body is PlayerCharacter:
		set_deferred("monitoring", false)
		banner.show()
		GameManager.finish_level()


func resize() -> void:
	if not is_node_ready():
		return
	var size := Vector2(width, height) * TILE
	collider.shape.size = size
	collider.position = Vector2(0, -size.y / 2.0)
	queue_redraw()


func _draw() -> void:
	if not is_node_ready():
		return
	var top_left: Vector2 = collider.position - collider.shape.size / 2.0
	var squares := Vector2i(collider.shape.size / CHECKER_SIZE)
	for x in squares.x:
		for y in squares.y:
			var color := Color.WHITE if (x + y) % 2 == 0 else Color.BLACK
			draw_rect(Rect2(top_left + Vector2(x, y) * CHECKER_SIZE, Vector2.ONE * CHECKER_SIZE), color)
