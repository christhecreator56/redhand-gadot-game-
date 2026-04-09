extends CharacterBody2D

enum State { IDLE, CHASE, ATTACK }

const SPEED = 100.0
const DETECTION_RANGE = 500.0
const ATTACK_RANGE = 60.0
const ATTACK_COOLDOWN = 1.2

@export var max_health: int = 50
var current_health: int = max_health
var current_state = State.IDLE
var target_player: CharacterBody2D = null
var attack_timer: float = 0.0
var damage_amount: int = 15

@onready var anim = $AnimatedSprite2D

func _ready() -> void:
	add_to_group("enemy")
	find_player()

func find_player():
	var players = get_tree().get_nodes_in_group("player")
	if players.size() > 0:
		target_player = players[0]

func _physics_process(delta: float) -> void:
	# Add the gravity.
	if not is_on_floor():
		velocity += get_gravity() * delta

	# Handle cooldowns
	if attack_timer > 0:
		attack_timer -= delta

	# AI Logic
	update_state()
	handle_state(delta)
	
	update_animations()
	move_and_slide()

func update_state():
	if target_player == null:
		find_player()
		current_state = State.IDLE
		return

	var distance = global_position.distance_to(target_player.global_position)
	
	if distance < ATTACK_RANGE:
		current_state = State.ATTACK
	elif distance < DETECTION_RANGE:
		current_state = State.CHASE
	else:
		current_state = State.IDLE

func handle_state(delta: float):
	match current_state:
		State.IDLE:
			velocity.x = move_toward(velocity.x, 0, SPEED)
		
		State.CHASE:
			var direction = sign(target_player.global_position.x - global_position.x)
			velocity.x = direction * SPEED
			if anim:
				anim.flip_h = direction < 0
		
		State.ATTACK:
			velocity.x = move_toward(velocity.x, 0, SPEED)
			if attack_timer <= 0:
				perform_attack()

func update_animations():
	match current_state:
		State.IDLE:
			anim.play("Ready state ")
		State.CHASE:
			anim.play("Run")
		State.ATTACK:
			if attack_timer > 0.5: # Show attack animation
				anim.play("Enemy attack 1")
			else:
				anim.play("Ready state ")

func perform_attack():
	attack_timer = ATTACK_COOLDOWN
	print("Enemy attacks!")
	if target_player and target_player.has_method("take_damage"):
		target_player.take_damage(damage_amount)

func take_damage(amount: int):
	current_health -= amount
	print("Enemy took damage! Health: ", current_health)
	
	# Add visual hit feedback if you have a "Hit" animation
	# anim.play("Hit") 
	
	if current_health <= 0:
		die()

func die():
	print("Enemy defeated!")
	queue_free()
