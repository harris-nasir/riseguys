class_name PlayerCharacter
extends CharacterBody2D

enum State {
	FALL,
	FLOOR,
	RISE,
	LEDGE_CLIMB,
	LEDGE_JUMP,
	WALL_SLIDE,
	WALL_JUMP,
	DIVE,
	SLIDE,
	GRAB,
	TURNING,
	KNOCKBACK,
	HANG,
	DEAD,
	RESPAWN,
}

const TILE := Grid.TILE
const DEATH_TIME := 1.0 ## seconds frozen before respawning
const RESPAWN_TIME := 0.3 ## seconds fading back in before the player can move
const FOOTSTEP_INTERVAL := 0.3 ## seconds between steps when walking, sprinting steps faster
const HANG_OFFSET := 56.0 ## px from the grab point down to the player's center
const GROUND_STATES: Array[State] = [State.FLOOR, State.SLIDE, State.TURNING] ## walking off from these gives coyote time

@export_group("Jump")
@export_custom(PROPERTY_HINT_NONE, "suffix:tiles") var jump_height := 3.0 ## when holding jump
@export_custom(PROPERTY_HINT_NONE, "suffix:s") var jump_time_to_apex := 0.35
@export_custom(PROPERTY_HINT_NONE, "suffix:s") var fall_time_from_apex := 0.3 ## lower than jump_time_to_apex feels snappier
@export_custom(PROPERTY_HINT_NONE, "suffix:tiles") var ledge_jump_height := 2.0
@export_custom(PROPERTY_HINT_NONE, "suffix:tiles/s") var max_fall_speed := 24.0

@export_group("Movement")
@export_custom(PROPERTY_HINT_NONE, "suffix:tiles/s") var walk_speed := 6.0
@export_custom(PROPERTY_HINT_NONE, "suffix:s") var walk_accel_time := 0.06 ## also used for stopping
@export_custom(PROPERTY_HINT_NONE, "suffix:tiles/s") var sprint_speed := 10.0
@export_custom(PROPERTY_HINT_NONE, "suffix:s") var sprint_accel_time := 0.3
@export_custom(PROPERTY_HINT_NONE, "suffix:tiles/s") var grab_speed := 3.0

@export_group("Wall", "wall")
@export_custom(PROPERTY_HINT_NONE, "suffix:tiles/s") var wall_slide_speed := 5.0
@export_custom(PROPERTY_HINT_NONE, "suffix:s") var wall_slide_settle_time := 0.15 ## time to reach full wall_slide_speed
@export_custom(PROPERTY_HINT_NONE, "suffix:tiles") var wall_jump_height := 3.0
@export_custom(PROPERTY_HINT_NONE, "suffix:tiles") var wall_jump_push := 2.0 ## pushed off the wall before getting the control back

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
var grab_velocity: float:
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

var active_state := State.FALL
var facing_direction := 1.0
var can_dive := false
var is_sprinting := false
var wall_jump_start := Vector2.ZERO
var slide_friction := 0.0
var footstep_timer := 0.0
var state_timer := 0.0 ## counts down in KNOCKBACK, DEAD and RESPAWN
var grabbed: Grabbable
var grab_surface: GrabSurface
var checkpoint: Checkpoint ## set by Checkpoint, null means respawn where the level started
var spawn_position: Vector2

@onready var animated_sprite: AnimatedSprite2D = %AnimatedSprite
@onready var player_collider: CollisionShape2D = %PlayerCollider
@onready var pivot: Node2D = %Pivot
@onready var camera: Camera2D = $CameraOffset/Camera2D
@onready var coyote_timer: Timer = %CoyoteTimer
@onready var jump_buffer: Timer = %JumpBuffer
@onready var ledge_climb_ray_cast: RayCast2D = %LedgeClimbRayCast
@onready var ledge_space_ray_cast: RayCast2D = %LedgeSpaceRayCast
@onready var wall_slide_ray_cast: RayCast2D = %WallSlideRayCast
@onready var grab_ray_cast: RayCast2D = %GrabRayCast
@onready var state_label: Label = %DebugStateLabel
@onready var jump_sound: Node2D = %Jump
@onready var footstep_sound: Node2D = %Footsteps


func _ready() -> void:
	spawn_position = global_position
	switch_state(active_state)
	ledge_climb_ray_cast.add_exception(self)
	grab_ray_cast.add_exception(self)
	state_label.visible = OS.is_debug_build()


func _physics_process(delta: float) -> void:
	if Input.is_action_just_pressed("jump"):
		jump_buffer.start()
	process_state(delta)
	move_and_slide()
	if state_label.visible:
		state_label.text = State.keys()[active_state]


#region States

## runs once when entering a state
func switch_state(to_state: State) -> void:
	var previous_state := active_state
	active_state = to_state

	if previous_state == State.GRAB and to_state != State.GRAB:
		release_grab()

	match active_state:
		State.FALL:
			animated_sprite.play("fall")
			if previous_state in GROUND_STATES:
				coyote_timer.start()

		State.FLOOR:
			can_dive = true
			# buffered jump only goes off if jump is still held
			if jump_buffer.time_left > 0 and Input.is_action_pressed("jump"):
				jump_buffer.stop()
				switch_state(State.RISE)

		State.RISE:
			jump_sound.play()
			if previous_state == State.TURNING:
				animated_sprite.play("flip")
				is_sprinting = false
			else:
				animated_sprite.play("jump")
			velocity.y = jump_velocity
			coyote_timer.stop()

		State.LEDGE_CLIMB:
			animated_sprite.play("ledge_climb")
			velocity = Vector2.ZERO
			global_position.y = ledge_climb_ray_cast.get_collision_point().y
			reset_physics_interpolation()

		State.LEDGE_JUMP:
			jump_sound.play()
			animated_sprite.play("flip")
			velocity.y = ledge_jump_velocity
			is_sprinting = false

		State.WALL_SLIDE:
			animated_sprite.play("wall_slide")
			velocity.y = 0
			can_dive = true
			is_sprinting = false

		State.WALL_JUMP:
			jump_sound.play()
			animated_sprite.play("jump")
			velocity.y = wall_jump_velocity
			set_facing_direction(-facing_direction)
			wall_jump_start = position

		State.DIVE:
			animated_sprite.play("dive")
			set_facing_direction(get_input_direction())
			velocity = Vector2(facing_direction * dive_velocity, dive_hop_velocity)
			can_dive = false
			is_sprinting = false

		State.SLIDE:
			animated_sprite.play("dive")
			animated_sprite.pause()
			slide_friction = absf(velocity.x) / slide_duration

		State.GRAB:
			grabbed = get_grab_target()
			velocity = Vector2.ZERO
			is_sprinting = false
			grabbed.is_held = true

		State.TURNING:
			set_facing_direction(-facing_direction)

		State.KNOCKBACK:
			animated_sprite.play("fall")
			is_sprinting = false
			state_timer = knockback_stun

		State.HANG:
			animated_sprite.play("ledge_climb") # TODO: need a hang animation
			animated_sprite.pause() # pausing on first frame
			is_sprinting = false
			can_dive = true

		State.DEAD:
			velocity = Vector2.ZERO
			is_sprinting = false
			animated_sprite.pause()
			state_timer = DEATH_TIME

		State.RESPAWN:
			global_position = respawn_position()
			velocity = Vector2.ZERO
			grab_surface = null
			coyote_timer.stop()
			jump_buffer.stop()
			reset_physics_interpolation()
			camera.reset_smoothing() # snap there instead of panning across the level
			animated_sprite.play("idle")
			animated_sprite.modulate.a = 0.0
			create_tween().tween_property(animated_sprite, "modulate:a", 1.0, RESPAWN_TIME)
			state_timer = RESPAWN_TIME


## runs every physics frame for the current state
func process_state(delta: float) -> void:
	match active_state:
		State.FALL: process_fall_state(delta)
		State.FLOOR: process_floor_state(delta)
		State.RISE, State.LEDGE_JUMP, State.WALL_JUMP: process_rise_state(delta)
		State.LEDGE_CLIMB: process_ledge_climb_state()
		State.WALL_SLIDE: process_wall_slide_state(delta)
		State.DIVE: process_dive_state(delta)
		State.SLIDE: process_slide_state(delta)
		State.GRAB: process_grab_state(delta)
		State.TURNING: process_turning_state(delta)
		State.KNOCKBACK: process_knockback_state(delta)
		State.HANG: process_hang_state(delta)
		State.DEAD: process_dead_state(delta)
		State.RESPAWN: process_respawn_state(delta)


func process_fall_state(delta: float) -> void:
	apply_gravity(delta)
	handle_air_movement(delta)

	if is_on_floor():
		switch_state(State.FLOOR)
	elif can_hang():
		switch_state(State.HANG)
	elif Input.is_action_just_pressed("jump") and coyote_timer.time_left > 0:
		switch_state(State.RISE)
	elif is_input_toward_facing() and is_ledge() and is_space_on_ledge():
		switch_state(State.LEDGE_CLIMB)
	elif is_input_toward_facing() and can_wall_slide() and velocity.y >= 0: # not on the way up, it will eat a jump pad launch
		switch_state(State.WALL_SLIDE)
	elif Input.is_action_just_pressed("dive") and can_dive:
		switch_state(State.DIVE)


func process_floor_state(delta: float) -> void:
	if not is_sprinting:
		is_sprinting = Input.is_action_pressed("sprint") and get_input_direction() != 0 and not is_on_wall()
		if is_sprinting:
			set_facing_direction(get_input_direction())
	if is_sprinting:
		animated_sprite.play("sprint")
		play_footsteps(delta, FOOTSTEP_INTERVAL * walk_speed / sprint_speed)
		handle_sprint(delta)
	elif get_input_direction():
		animated_sprite.play("walk")
		play_footsteps(delta, FOOTSTEP_INTERVAL)
		handle_movement()
	else:
		animated_sprite.play("idle")
		handle_movement()

	if not is_on_floor():
		switch_state(State.FALL)
	elif Input.is_action_pressed("grab") and get_grab_target():
		switch_state(State.GRAB)
	elif Input.is_action_just_pressed("jump"):
		switch_state(State.RISE)
	elif is_sprinting and is_input_against_facing():
		switch_state(State.TURNING)


func process_rise_state(delta: float) -> void:
	velocity.y = move_toward(velocity.y, 0, jump_deceleration * delta)
	if active_state == State.WALL_JUMP:
		var distance := absf(position.x - wall_jump_start.x)
		if distance >= wall_jump_length or can_wall_slide():
			active_state = State.RISE # not switch_state, that would restart the jump speed

	if active_state == State.WALL_JUMP:
		handle_movement(facing_direction) # push away from the wall, ignores input
	else:
		handle_air_movement(delta)

	if Input.is_action_just_released("jump") or velocity.y >= 0:
		velocity.y = 0
		switch_state(State.FALL)
	elif can_hang():
		switch_state(State.HANG)
	elif Input.is_action_just_pressed("dive") and can_dive:
		switch_state(State.DIVE)


func process_ledge_climb_state() -> void:
	is_sprinting = Input.is_action_pressed("sprint")
	if not animated_sprite.is_playing():
		animated_sprite.play("idle")
		move_onto_ledge(1.0)
		switch_state(State.FLOOR)
	elif Input.is_action_just_pressed("jump"):
		# jumping mid-climb only moves the player as far over the ledge as the animation gets
		var frame_count := animated_sprite.sprite_frames.get_frame_count("ledge_climb")
		move_onto_ledge(inverse_lerp(0, frame_count, animated_sprite.frame))
		switch_state(State.LEDGE_JUMP)


func process_wall_slide_state(delta: float) -> void:
	velocity.y = move_toward(velocity.y, wall_slide_velocity, wall_slide_gravity * delta)
	handle_movement()

	if is_on_floor():
		switch_state(State.FLOOR)
	elif is_ledge() and is_space_on_ledge():
		switch_state(State.LEDGE_CLIMB)
	elif not can_wall_slide():
		switch_state(State.FALL)
	elif Input.is_action_just_pressed("jump"):
		switch_state(State.WALL_JUMP)


func process_dive_state(delta: float) -> void:
	apply_gravity(delta)

	if is_on_floor():
		switch_state(State.SLIDE)
	elif is_on_wall():
		velocity.x = 0
		switch_state(State.FALL)


func process_slide_state(delta: float) -> void:
	# no steering while sliding, only friction
	velocity.x = move_toward(velocity.x, 0, slide_friction * delta)

	if not is_on_floor():
		switch_state(State.FALL)
	elif Input.is_action_just_pressed("jump"):
		switch_state(State.RISE) # hop up early, keeps the slide speed
	elif velocity.x == 0 or is_on_wall():
		velocity.x = 0
		switch_state(State.FLOOR)


func process_grab_state(delta: float) -> void:
	velocity.x = move_toward(velocity.x, get_input_direction() * grab_velocity, walk_acceleration * delta)
	# whoever is in front (crates when pushing, player when pulling) stops both if it would hit something
	var leader: CharacterBody2D = self
	if velocity.x * facing_direction > 0:
		leader = grabbed
	if leader.test_move(leader.global_transform, Vector2(velocity.x * delta, 0)):
		velocity.x = 0
	grabbed.velocity = Vector2(velocity.x, 0)
	grabbed.move_and_slide()

	# play in reverse when going backwards
	if velocity.x * facing_direction < 0:
		animated_sprite.play_backwards("grab")
	else:
		animated_sprite.play("grab")
	if not velocity.x: # freeze when idle
		animated_sprite.pause()

	if not Input.is_action_pressed("grab") or not grabbed.is_held or not grabbed.is_grounded():
		switch_state(State.FLOOR)
	elif not is_on_floor():
		switch_state(State.FALL)


## sprinting into the other direction: brake and turn around at sprint speed
func process_turning_state(delta: float) -> void:
	if signf(velocity.x) == facing_direction and is_input_against_facing():
		set_facing_direction(-facing_direction)
	handle_sprint(delta)

	if not is_on_floor():
		switch_state(State.FALL)
	elif not is_sprinting or velocity.x * facing_direction >= sprint_velocity:
		switch_state(State.FLOOR)
	elif Input.is_action_just_pressed("jump"):
		switch_state(State.RISE)


func process_knockback_state(delta: float) -> void:
	apply_gravity(delta)
	state_timer -= delta
	if state_timer <= 0:
		switch_state(State.FLOOR if is_on_floor() else State.FALL)


func process_hang_state(delta: float) -> void:
	if not can_hang(true):
		let_go()
		return
	# follow the grab point by velocity which keeps the swings momentum
	velocity = (grab_surface.global_position + Vector2(0, HANG_OFFSET) - global_position) / delta
	if Input.is_action_just_pressed("jump"):
		velocity.y = minf(velocity.y, 0.0) + ledge_jump_velocity
		let_go()


func process_dead_state(delta: float) -> void:
	state_timer -= delta
	if state_timer <= 0:
		switch_state(State.RESPAWN)


func process_respawn_state(delta: float) -> void:
	state_timer -= delta
	if state_timer <= 0:
		switch_state(State.FALL)

#endregion


#region Movement

func apply_gravity(delta: float) -> void:
	velocity.y = move_toward(velocity.y, fall_velocity, fall_gravity * delta)


## direction 0 reads the input instead
func handle_movement(direction := 0.0, speed := walk_velocity, step := walk_acceleration * get_physics_process_delta_time()) -> void:
	if direction == 0:
		direction = get_input_direction()
	set_facing_direction(direction)
	velocity.x = move_toward(velocity.x, direction * speed, step)


func handle_sprint(delta: float) -> void:
	handle_movement(facing_direction, sprint_velocity, sprint_acceleration * delta)
	# only need a direction on the ground, so sprint speed carries in the RISE state
	is_sprinting = Input.is_action_pressed("sprint") and (get_input_direction() or not is_on_floor()) and not is_on_wall()


func handle_air_movement(delta: float) -> void:
	if is_sprinting:
		handle_sprint(delta)
	else:
		handle_movement()


## first step plays right away, then one every interval
func play_footsteps(delta: float, interval: float) -> void:
	footstep_timer -= delta
	if footstep_timer <= 0:
		footstep_sound.play()
		footstep_timer = interval


func set_facing_direction(direction: float) -> void:
	if direction:
		facing_direction = direction
		pivot.scale.x = direction
		ledge_climb_ray_cast.force_raycast_update()
		wall_slide_ray_cast.force_raycast_update()


## progress 0 to 1: how far over the ledge to move
func move_onto_ledge(progress: float) -> void:
	var offset := ledge_climb_offset()
	offset.x *= facing_direction * progress
	position += offset
	reset_physics_interpolation()


func ledge_climb_offset() -> Vector2:
	var shape := player_collider.shape
	if shape is CapsuleShape2D:
		return Vector2(shape.radius * 2.0, -shape.height * 0.5)
	if shape is RectangleShape2D:
		return Vector2(shape.size.x, -shape.size.y * 0.5)
	return Vector2.ZERO

#endregion


#region Checks

func get_input_direction() -> float:
	return signf(Input.get_axis("move_left", "move_right"))


func is_input_toward_facing() -> bool:
	return get_input_direction() == facing_direction


func is_input_against_facing() -> bool:
	return get_input_direction() == -facing_direction


func is_ledge() -> bool:
	return is_on_wall_only() \
		and ledge_climb_ray_cast.is_colliding() \
		and ledge_climb_ray_cast.get_collision_normal().is_equal_approx(Vector2.UP)


func is_space_on_ledge() -> bool:
	# start 1 px up and count hits from inside, so a seam between wall tiles isn't mistaken for a ledge
	ledge_space_ray_cast.global_position = ledge_climb_ray_cast.get_collision_point() + Vector2.UP
	ledge_space_ray_cast.hit_from_inside = true
	ledge_space_ray_cast.force_raycast_update()
	return not ledge_space_ray_cast.is_colliding()


func can_wall_slide() -> bool:
	return is_on_wall_only() and wall_slide_ray_cast.is_colliding()


## if held is true then player is already hanging so being on the floor doesn't matter
func can_hang(held := false) -> bool:
	return Input.is_action_pressed("grab") \
		and is_instance_valid(grab_surface) and grab_surface.enabled \
		and (held or not is_on_floor())

#endregion


#region Grab

func get_grab_target() -> Grabbable:
	grab_ray_cast.force_raycast_update() # otherwise it can still see a crate that just teleported away
	var target := grab_ray_cast.get_collider() as Grabbable
	return target if target and target.is_on_floor() else null


func release_grab() -> void:
	if is_instance_valid(grabbed):
		grabbed.is_held = false
	grabbed = null


## no control on the way up so the swing carries the player, control comes back at the top
func let_go() -> void:
	grab_surface = null # cant snap back onto it until the player leaves it and touches it again
	knockback(velocity, maxf(-velocity.y / fall_gravity, 0.1))

#endregion


#region Respawn

## standing at the checkpoint's foot, or back where the level started
func respawn_position() -> Vector2:
	if not is_instance_valid(checkpoint):
		return spawn_position
	var feet := (player_collider.shape as CapsuleShape2D).height / 2.0
	return checkpoint.global_position + Vector2.UP * (feet + 1.0)

#endregion


#region Called by Obstacles

## push is in px/s, a negative stun uses knockback_stun
func knockback(push: Vector2, stun := -1.0) -> void:
	if active_state == State.DEAD:
		return
	velocity = push
	switch_state(State.KNOCKBACK) # also restarts the stun when hit again
	if stun >= 0.0:
		state_timer = stun


func die() -> void:
	if active_state != State.DEAD:
		switch_state(State.DEAD)

#endregion
