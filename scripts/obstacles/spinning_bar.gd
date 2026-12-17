@tool
class_name SpinningBar
extends Node2D

const TILE := Grid.TILE
const ARM_WIDTH := 0.25 ## tiles

@export var enabled := true:
	set(value):
		enabled = value
		if is_node_ready() and not Engine.is_editor_hint():
			hazard.enabled = value
		queue_redraw()
@export_range(1, 4, 1) var arms := 2:
	set(value):
		arms = value
		rebuild()
@export_range(0.5, 20, 0.25, "suffix:tiles") var length := 3.0: ## pivot to tip
	set(value):
		length = value
		rebuild()
@export_custom(PROPERTY_HINT_NONE, "suffix:turns/s") var speed := 0.25: ## negative spins the other way
	set(value):
		speed = value
		if is_node_ready() and not Engine.is_editor_hint():
			hazard.turn = knock_turn()
@export_range(-360, 360, 1, "suffix:°") var start_angle := 0.0:
	set(value):
		start_angle = value
		if is_node_ready():
			hazard.rotation_degrees = start_angle
		queue_redraw()
@export_custom(PROPERTY_HINT_NONE, "suffix:tiles/s") var force := 12.0

var time := 0.0

@onready var hazard: Hazard = $Hazard


func _ready() -> void:
	rebuild()
	if not Engine.is_editor_hint():
		hazard.enabled = enabled
		hazard.force = force
		hazard.turn = knock_turn()


func _physics_process(delta: float) -> void:
	if Engine.is_editor_hint() or not enabled:
		return
	time += delta
	hazard.rotation = deg_to_rad(start_angle) + TAU * speed * time
	queue_redraw()


## knock along the spin instead of straight out from the pivot
func knock_turn() -> float:
	return signf(speed) * PI / 2.0


func rebuild() -> void:
	if not is_node_ready():
		return
	for child in hazard.get_children():
		child.free()
	for i in arms:
		var shape := RectangleShape2D.new()
		shape.size = Vector2(length, ARM_WIDTH) * TILE
		var col := CollisionShape2D.new()
		col.shape = shape
		col.rotation = TAU * i / arms
		col.position = Vector2(length * TILE / 2.0, 0).rotated(col.rotation)
		hazard.add_child(col)
	hazard.rotation_degrees = start_angle
	queue_redraw()


func _draw() -> void:
	if not is_node_ready():
		return
	var color := Color(0.9, 0.3, 0.2) if enabled else Color(0.5, 0.5, 0.5)
	for i in arms:
		var dir := Vector2.RIGHT.rotated(hazard.rotation + TAU * i / arms)
		draw_line(Vector2.ZERO, dir * length * TILE, color, ARM_WIDTH * TILE)
	draw_circle(Vector2.ZERO, ARM_WIDTH * TILE, Color(0.3, 0.3, 0.3))
	if Engine.is_editor_hint():
		# sweep preview
		var steps := 48
		for i in range(0, steps, 2):
			draw_arc(Vector2.ZERO, length * TILE, TAU * i / steps, TAU * (i + 1) / steps, 4, Color.WHITE, 4.0)
