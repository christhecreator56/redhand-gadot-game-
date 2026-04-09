extends CharacterBody2D

signal health_changed(new_health)
signal died

const SPEED = 250.0 
const JUMP_VELOCITY = -450.0 # Increased for better feel
const ATTACK_COOLDOWN = 0.5

@export var max_health: int = 100
var current_health: int = max_health
var is_attacking: bool = false
var is_dead: bool = false
var attack_timer: float = 0.0
var damage_amount: int = 25

@onready var anim = $AnimatedSprite2D

func _ready() -> void:
	add_to_group("player")
	
	# Input Setup
	if not InputMap.has_action("attack"):
		InputMap.add_action("attack")
		var event = InputEventKey.new()
		event.keycode = KEY_F
		InputMap.action_add_event("attack", event)

func _physics_process(delta: float) -> void:
	if is_dead:
		return

	# Add the gravity.
	if not is_on_floor():
		velocity += get_gravity() * delta

	# Handle cooldowns
	if attack_timer > 0:
		attack_timer -= delta
	else:
		if is_attacking:
			is_attacking = false

	# Handle jump.
	if (Input.is_action_just_pressed("ui_select") or Input.is_action_just_pressed("ui_up") or Input.is_action_just_pressed("ui_accept")) and is_on_floor():
		velocity.y = JUMP_VELOCITY

	# Handle Attack
	if Input.is_action_just_pressed("attack") and not is_attacking:
		perform_attack()

	# Get the input direction
	var direction := Input.get_axis("ui_left", "ui_right")
	
	if not is_attacking:
		if direction:
			velocity.x = direction * SPEED
			anim.flip_h = direction < 0
		else:
			velocity.x = move_toward(velocity.x, 0, SPEED)
	else:
		velocity.x = move_toward(velocity.x, 0, SPEED)

	update_animations(direction)
	move_and_slide()

func update_animations(direction):
	if is_attacking:
		anim.play("Attack 1")
		return

	if not is_on_floor():
		if velocity.y < 0:
			anim.play("Jump")
		else:
			anim.play("Fall")
	elif direction != 0:
		anim.play("Run")
	else:
		anim.play("Idle")

func perform_attack():
	is_attacking = true
	attack_timer = ATTACK_COOLDOWN
	
	var enemies = get_tree().get_nodes_in_group("enemy")
	for enemy in enemies:
		if global_position.distance_to(enemy.global_position) < 80.0:
			if enemy.has_method("take_damage"):
				enemy.take_damage(damage_amount)

func take_damage(amount: int):
	if is_dead: return
	
	current_health -= amount
	health_changed.emit(current_health)
	
	if current_health <= 0:
		die()
	else:
		anim.play("Hit")

func die():
	if is_dead: return
	is_dead = true
	died.emit()
	anim.play("Death")
	
	# Disable collisions to prevent "glitching" or floating in air
	set_collision_layer_value(1, false)
	set_collision_mask_value(1, false)
	
	# Optional: Let the character fall out of screen or stay static
	velocity.x = 0
	# We don't stop physics process entirely yet so gravity can pull them down if they die in air
	# But we set is_dead to true to stop input handling

	# Final stop after animation
	await get_tree().create_timer(2.0).timeout
	# get_tree().reload_current_scene()
