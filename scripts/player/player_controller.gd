class_name PlayerCharacter 
extends CharacterBody2D

var FootstepTimer = 0
var FootstepTimerReset = 0.3
enum STATE {
	FALL,
	FLOOR,
	JUMP,
	LEDGE_CLIMB,
	LEDGE_JUMP,
	WALL_SLIDE,
	WALL_JUMP,
	DIVE,
	SLIDE,
	GRAB,
	TURNING,
	KNOCKBACK,
	DEAD,
}

const TILE := 96.0
const DEATH_TIME := 1.0 ## seconds frozen before the level restarts

@export_group("Jump")
@export_custom(PROPERTY_HINT_NONE, "suffix:tiles") var jump_height := 3.0 ## when holding jump
@export_custom(PROPERTY_HINT_NONE, "suffix:s") var jump_time_to_apex := 0.35 ## to reach the top
@export_custom(PROPERTY_HINT_NONE, "suffix:s") var fall_time_from_apex := 0.3 ## to fall back down. lower than apex time feels snappier
@export_custom(PROPERTY_HINT_NONE, "suffix:tiles") var ledge_jump_height := 2.0
@export_custom(PROPERTY_HINT_NONE, "suffix:tiles/s") var max_fall_speed := 24.0

@export_group("Movement")
@export_custom(PROPERTY_HINT_NONE, "suffix:tiles/s") var walk_speed := 6.0
@export_custom(PROPERTY_HINT_NONE, "suffix:s") var walk_accel_time := 0.06 ## to get to walk speed (same for stopping)
@export_custom(PROPERTY_HINT_NONE, "suffix:tiles/s") var sprint_speed := 10.0
@export_custom(PROPERTY_HINT_NONE, "suffix:s") var sprint_accel_time := 0.3 ## to get to sprint speed
@export_custom(PROPERTY_HINT_NONE, "suffix:tiles/s") var grab_speed := 3.0

@export_group("Wall", "wall")
@export_custom(PROPERTY_HINT_NONE, "suffix:tiles/s") var wall_slide_speed := 5.0
@export_custom(PROPERTY_HINT_NONE, "suffix:s") var wall_slide_settle_time := 0.15 ## to get to slide speed
@export_custom(PROPERTY_HINT_NONE, "suffix:tiles") var wall_jump_height := 3
@export_custom(PROPERTY_HINT_NONE, "suffix:tiles") var wall_jump_push := 2 ## pushed off the wall before you get control back

@export_group("Dive", "dive")
@export_custom(PROPERTY_HINT_NONE, "suffix:tiles/s") var dive_speed := 10.0
@export_custom(PROPERTY_HINT_NONE, "suffix:tiles") var dive_hop_height := 0.5 ## small hop at the start of the dive

@export_group("Slide", "slide")
@export_custom(PROPERTY_HINT_NONE, "suffix:s") var slide_duration := 0.5

@export_group("Knockback", "knockback")
@export_custom(PROPERTY_HINT_NONE, "suffix:s") var knockback_stun := 0.4 ## no control after getting hit

var jump_deceleration: float:
	get: return 2.0 * jump_height * TILE / pow(jump_time_to_apex, 2)
var jump_velocity: float:
	get: return -2.0 * jump_height * TILE / jump_time_to_apex
var ledge_jump_velocity: float:
	get: return -sqrt(2.0 * jump_deceleration * ledge_jump_height * TILE)
var wall_jump_velocity: float:
	get: return -sqrt(2.0 * jump_deceleration * wall_jump_height * TILE)
var fall_gravity: float:
	get: return 2.0 * jump_height * TILE / pow(fall_time_from_apex, 2)
var fall_velocity: float:
	get: return max_fall_speed * TILE
var walk_velocity: float:
	get: return walk_speed * TILE
var walk_acceleration: float:
	get: return walk_velocity / walk_accel_time
var sprint_velocity: float:
	get: return sprint_speed * TILE
var sprint_acceleration: float:
	get: return sprint_velocity / sprint_accel_time
var grab_velocity : float:
	get: return grab_speed * TILE
var wall_slide_velocity: float:
	get: return wall_slide_speed * TILE
var wall_slide_gravity: float:
	get: return wall_slide_velocity / wall_slide_settle_time
var wall_jump_length: float:
	get: return wall_jump_push * TILE
var dive_velocity: float:
	get: return dive_speed * TILE
var dive_hop_velocity: float:
	get: return -sqrt(2.0 * fall_gravity * dive_hop_height * TILE)

@onready var animated_sprite: AnimatedSprite2D = %AnimatedSprite
@onready var coyote_timer: Timer = %CoyoteTimer
@onready var player_collider: CollisionShape2D = %PlayerCollider
@onready var ledge_climb_ray_cast: RayCast2D = %LedgeClimbRayCast
@onready var ledge_space_ray_cast: RayCast2D = %LedgeSpaceRayCast
@onready var wall_slide_ray_cast: RayCast2D = %WallSlideRayCast
@onready var jump_buffer: Timer = %JumpBuffer
@onready var pivot: Node2D = %Pivot
@onready var state_label: Label = %DebugStateLabel
@onready var grab_ray_cast: RayCast2D = $Pivot/GrabRayCast

var active_state := STATE.FALL
var facing_direction := 1.0
var saved_position := Vector2.ZERO
var can_dive := false
var is_sprinting := false
var slide_friction := 0.0
var grabbed: Grabbable
var stun_left := 0.0

func _ready() -> void:
	switch_state(active_state)
	ledge_climb_ray_cast.add_exception(self)
	grab_ray_cast.add_exception(self)
	state_label.visible = OS.is_debug_build()


func _physics_process(delta: float) -> void:
	if Input.is_action_just_pressed("jump"):
		jump_buffer.start()
	process_state(delta)
	move_and_slide()
	state_label.text = STATE.keys()[active_state]


func switch_state(to_state: STATE) -> void:
	var previous_state := active_state
	active_state = to_state
	
	if previous_state == STATE.GRAB and to_state != STATE.GRAB:
		release_grab()
	
	match active_state:
		STATE.FALL:
			animated_sprite.play("fall")
			if previous_state == STATE.FLOOR:
				coyote_timer.start()
		
		STATE.FLOOR:
			can_dive = true
			# buffered jump only goes off if jump is still held
			if jump_buffer.time_left > 0 and Input.is_action_pressed("jump"):
				jump_buffer.stop()
				switch_state(STATE.JUMP)

		STATE.JUMP:
			$Jump.play()
			if previous_state != STATE.TURNING:
				animated_sprite.play("jump")
			velocity.y = jump_velocity
			coyote_timer.stop()
		
		STATE.LEDGE_CLIMB:
			animated_sprite.play("ledge_climb")
			velocity = Vector2.ZERO
			global_position.y = ledge_climb_ray_cast.get_collision_point().y
			reset_physics_interpolation()
		
		STATE.LEDGE_JUMP:
			$Jump.play()
			animated_sprite.play("flip")
			velocity.y = ledge_jump_velocity
			is_sprinting = false
		
		STATE.WALL_SLIDE:
			animated_sprite.play("wall_slide")
			velocity.y = 0
			can_dive = true
			is_sprinting = false
		
		STATE.WALL_JUMP:
			$Jump.play()
			animated_sprite.play("jump")
			velocity.y = wall_jump_velocity
			set_facing_direction(-facing_direction)
			saved_position = position
		
		STATE.DIVE:
			animated_sprite.play("dive")
			set_facing_direction(get_input_direction())
			velocity = Vector2(facing_direction * dive_velocity, dive_hop_velocity)
			can_dive = false
			is_sprinting = false
		
		STATE.SLIDE:
			animated_sprite.play("dive")
			animated_sprite.pause()
			slide_friction = absf(velocity.x) / slide_duration
		
		STATE.GRAB:
			grabbed = get_grab_target()
			velocity = Vector2.ZERO
			is_sprinting = false
			grabbed.is_held = true
		
		STATE.TURNING:
			set_facing_direction(-facing_direction)
		
		STATE.KNOCKBACK:
			animated_sprite.play("fall")
			is_sprinting = false
			stun_left = knockback_stun
		
		STATE.DEAD:
			velocity = Vector2.ZERO
			is_sprinting = false
			animated_sprite.pause()
			# swap for a checkpoint respawn with RESPAWN state
			get_tree().create_timer(DEATH_TIME).timeout.connect(get_tree().reload_current_scene)


func process_state(delta: float) -> void:
	match active_state:
		STATE.FALL:
			velocity.y = move_toward(velocity.y, fall_velocity, fall_gravity * delta)
			if is_sprinting:
				handle_sprint(delta)
			else:
				handle_movement()
			
			if is_on_floor():
				switch_state(STATE.FLOOR)
			elif Input.is_action_just_pressed("jump") and coyote_timer.time_left > 0:
				switch_state(STATE.JUMP)
			elif is_input_toward_facing() and is_ledge() and is_space_on_ledge():
				switch_state(STATE.LEDGE_CLIMB)
			elif is_input_toward_facing() and can_wall_slide():
				switch_state(STATE.WALL_SLIDE)
			elif Input.is_action_just_pressed("dive") and can_dive:
				switch_state(STATE.DIVE)
		
		STATE.FLOOR:
			if not is_sprinting:
				is_sprinting = Input.is_action_pressed("sprint") and get_input_direction() and not is_on_wall()
				if is_sprinting:
					set_facing_direction(get_input_direction())
			if is_sprinting:
				animated_sprite.play("sprint")
				handle_sprint(delta)
			else:
				if get_input_direction():
					animated_sprite.play("walk")
					if FootstepTimer <= 0:
						$Footsteps.play()
						FootstepTimer = FootstepTimerReset
					FootstepTimer -= delta
				else:
					animated_sprite.play("idle")
				handle_movement()
			
			if not is_on_floor():
				switch_state(STATE.FALL)
			elif Input.is_action_pressed("grab") and get_grab_target():
				switch_state(STATE.GRAB)
			elif Input.is_action_just_pressed("jump"):
				switch_state(STATE.JUMP)
			elif is_sprinting and is_input_against_facing():
				switch_state(STATE.TURNING)
		
		STATE.JUMP, STATE.LEDGE_JUMP, STATE.WALL_JUMP:
			velocity.y = move_toward(velocity.y, 0, jump_deceleration * delta)
			if active_state == STATE.WALL_JUMP:
				var distance := absf(position.x - saved_position.x)
				if distance >= wall_jump_length or can_wall_slide():
					active_state = STATE.JUMP # not switch_state so it keeps the current upward speed

			if active_state == STATE.WALL_JUMP:
				handle_movement(facing_direction) # push away from the wall, ignores input
			elif is_sprinting:
				handle_sprint(delta)
			else:
				handle_movement()
			
			if Input.is_action_just_released("jump") or velocity.y >= 0:
				velocity.y = 0
				switch_state(STATE.FALL)
			elif Input.is_action_just_pressed("dive") and can_dive:
				switch_state(STATE.DIVE)

		STATE.LEDGE_CLIMB:
			is_sprinting = Input.is_action_pressed("sprint")
			if not animated_sprite.is_playing():
				animated_sprite.play("idle")
				var offset := ledge_climb_offset()
				offset.x *= facing_direction
				position += offset
				reset_physics_interpolation()
				switch_state(STATE.FLOOR)
			elif Input.is_action_just_pressed("jump"):
				var progress := inverse_lerp(0, animated_sprite.sprite_frames.get_frame_count("ledge_climb"), animated_sprite.frame)
				var offset := ledge_climb_offset()
				offset.x *= facing_direction * progress
				position += offset
				reset_physics_interpolation()
				switch_state(STATE.LEDGE_JUMP)
		
		STATE.WALL_SLIDE:
			velocity.y = move_toward(velocity.y, wall_slide_velocity, wall_slide_gravity * delta)
			handle_movement()
			
			if is_on_floor():
				switch_state(STATE.FLOOR)
			elif is_ledge() and is_space_on_ledge():
				switch_state(STATE.LEDGE_CLIMB)
			elif not can_wall_slide():
				switch_state(STATE.FALL)
			elif Input.is_action_just_pressed("jump"):
				switch_state(STATE.WALL_JUMP)
		
		STATE.DIVE:
			velocity.y = move_toward(velocity.y, fall_velocity, fall_gravity * delta)
			
			if is_on_floor():
				switch_state(STATE.SLIDE)
			elif is_on_wall():
				velocity.x = 0
				switch_state(STATE.FALL)
		
		STATE.SLIDE:
			# no steering while sliding, only friction
			velocity.x = move_toward(velocity.x, 0, slide_friction * delta)
			
			if not is_on_floor():
				switch_state(STATE.FALL)
			elif Input.is_action_just_pressed("jump"):
				switch_state(STATE.JUMP) # hop up early, keeps the slide speed
			elif velocity.x == 0 or is_on_wall():
				velocity.x = 0
				switch_state(STATE.FLOOR)
		
		STATE.GRAB:
			velocity.x = move_toward(velocity.x, get_input_direction() * grab_velocity, walk_acceleration * delta)
			# whoever is in front (crate when pushing, player when pulling) stops both if it would hit something
			var leader: CharacterBody2D = self # player or crate
			if velocity.x * facing_direction > 0:
				leader = grabbed
			if leader.test_move(leader.global_transform, Vector2(velocity.x * delta, 0)):
				velocity.x = 0
			grabbed.velocity = Vector2(velocity.x, 0)
			grabbed.move_and_slide()
			# feet run backwards when pulling, freeze when standing still
			if velocity.x * facing_direction < 0:
				animated_sprite.play_backwards("grab")
			else:
				animated_sprite.play("grab")
			if not velocity.x:
				animated_sprite.pause()
			
			if not Input.is_action_pressed("grab") or not grabbed.is_held or not grabbed.is_grounded():
				switch_state(STATE.FLOOR)
			elif not is_on_floor():
				switch_state(STATE.FALL)
		
		STATE.TURNING:
			# maybe a turning sprite animation
			if signf(velocity.x) == facing_direction and is_input_against_facing():
				set_facing_direction(-facing_direction)
			handle_sprint(delta)
			
			if not is_on_floor():
				switch_state(STATE.FALL)
			elif not is_sprinting or velocity.x * facing_direction >= sprint_velocity:
				switch_state(STATE.FLOOR)
			elif Input.is_action_just_pressed("jump"):
				animated_sprite.play("flip") 
				is_sprinting = false
				switch_state(STATE.JUMP)
		
		STATE.KNOCKBACK:
			velocity.y = move_toward(velocity.y, fall_velocity, fall_gravity * delta)
			stun_left -= delta
			if stun_left <= 0:
				switch_state(STATE.FLOOR if is_on_floor() else STATE.FALL)
		
		STATE.DEAD:
			pass


func handle_movement(input_direction: float = 0, horizontal_velocity: float = walk_velocity, step: float = walk_acceleration * get_physics_process_delta_time()) -> void:
	if input_direction == 0:
		input_direction = get_input_direction()
	set_facing_direction(input_direction)
	velocity.x = move_toward(velocity.x, input_direction * horizontal_velocity, step)


func handle_sprint(delta: float) -> void:
	handle_movement(facing_direction, sprint_velocity, sprint_acceleration * delta)
	# only need a direction on the ground, so sprint speed carries in the air
	is_sprinting = Input.is_action_pressed("sprint") and (get_input_direction() or not is_on_floor()) and not is_on_wall()


func set_facing_direction(direction: float) -> void:
	if direction:
		facing_direction = direction
		pivot.scale.x = direction
		ledge_climb_ray_cast.force_raycast_update()
		wall_slide_ray_cast.force_raycast_update()


func is_input_toward_facing() -> bool:
	return get_input_direction() == facing_direction


func is_input_against_facing() -> bool:
	return get_input_direction() == -facing_direction


func is_ledge() -> bool:
	return is_on_wall_only() and \
	ledge_climb_ray_cast.is_colliding() and \
	ledge_climb_ray_cast.get_collision_normal().is_equal_approx(Vector2.UP)


func is_space_on_ledge() -> bool:
	# start 1 px up and count hits from inside, so a seam between 
	# wall tiles isn't mistaken for a ledge
	ledge_space_ray_cast.global_position = ledge_climb_ray_cast.get_collision_point() + Vector2.UP
	ledge_space_ray_cast.hit_from_inside = true
	ledge_space_ray_cast.force_raycast_update()
	return not ledge_space_ray_cast.is_colliding()


func ledge_climb_offset() -> Vector2:
	var shape := player_collider.shape
	if shape is CapsuleShape2D:
		return Vector2(shape.radius * 2.0, -shape.height * 0.5)
	if shape is RectangleShape2D:
		return Vector2(shape.size.x, -shape.size.y * 0.5)
	return Vector2.ZERO


func can_wall_slide() -> bool:
	return is_on_wall_only() and wall_slide_ray_cast.is_colliding()


func get_grab_target() -> Grabbable:
	grab_ray_cast.force_raycast_update() # otherwise it can still see a crate that just teleported away
	var target := grab_ray_cast.get_collider() as Grabbable
	# only grab things resting on the floor
	return target if target and target.is_on_floor() else null


func release_grab() -> void:
	if is_instance_valid(grabbed):
		grabbed.is_held = false
	grabbed = null


## called by hazards, push is a velocity in px/s
func knockback(push: Vector2) -> void:
	if active_state == STATE.DEAD:
		return
	velocity = push
	switch_state(STATE.KNOCKBACK) # also restarts the stun when hit again


## called by kill zones
func die() -> void:
	if active_state != STATE.DEAD:
		switch_state(STATE.DEAD)


func get_input_direction() -> float:
	return signf(Input.get_axis("move_left", "move_right"))
