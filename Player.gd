extends CharacterBody2D
class_name Player

enum States {STANDING, WALKING, CHARGING, HITSTUN, DEAD, PAUSED}

signal took_damage
signal died

@export var speed : float = 100 # walking speed in pixels per second
@export var charge_speed : float = 300 # charging speed in pixels per second
@export var knockback_speed : float = 4

var state : States = States.STANDING
var facing : Vector2i = Vector2i(0, -1)

@onready var invulnerability_timer = $InvulnerabilityTimer
var invulnerable : bool = false

@onready var charge_timer = $ChargeTimer
var charge_over : bool = false

@onready var knockback_timer = $KnockbackTimer

@onready var sprite = $Sprite
@onready var animator = $Animator
@onready var knockback_sfx = $KnockbackSFX
@onready var pain_sfx = $PainSFX


# Called when the node enters the scene tree for the first time.
#func _ready():
	#pass # Replace with function body.

# Called every frame. 'delta' is the elapsed time since the previous frame.
#func _process(delta):
	#pass
	#var will_move = true
	#
	#if state == States.STANDING || state == States.WALKING:
		#if Input.is_action_pressed("ui_up"):
			#facing = Vector2i.UP
		#elif Input.is_action_pressed("ui_right"):
			#facing = Vector2i.RIGHT
		#elif Input.is_action_pressed("ui_left"):
			#facing = Vector2i.LEFT
		#elif Input.is_action_pressed("ui_down"):
			#facing = Vector2i.DOWN
		#else:
			#will_move = false
		#
		#if will_move:
			#position += Vector2(Vector2i(facing * speed * delta))
		

func _physics_process(delta):	
	var will_move = true
	
	if state == States.STANDING || state == States.WALKING:
		if Input.is_action_pressed("ui_up"):
			facing = Vector2i.UP
		elif Input.is_action_pressed("ui_right"):
			facing = Vector2i.RIGHT
		elif Input.is_action_pressed("ui_left"):
			facing = Vector2i.LEFT
		elif Input.is_action_pressed("ui_down"):
			facing = Vector2i.DOWN
		else:
			will_move = false
		
		if Input.is_action_just_pressed("charge"):
			will_move = false
			state = States.CHARGING
			charge_timer.start()
		
		if will_move:
			state = States.WALKING
			velocity = facing * delta * speed
		else:
			velocity = Vector2.ZERO
	
	if state == States.CHARGING:
		# probably a really inefficient way to do this but idgaf		
		if charge_over == true:
			state = States.STANDING
		else:
			velocity = facing * delta * charge_speed	
	
	if state == States.STANDING:
		velocity = Vector2.ZERO

	charge_over = false
	
	# set sprite based on state and facing
	sprite.flip_h = false
	if state == States.WALKING || state == States.STANDING || state == States.HITSTUN:
		if facing == Vector2i.UP:
			sprite.play("idle_up")
		elif facing == Vector2i.DOWN:
			sprite.play("idle_down")
		elif facing == Vector2i.RIGHT:
			sprite.play("idle_right")
		elif facing == Vector2i.LEFT:
			sprite.flip_h = true
			sprite.play("idle_right")
	elif state == States.CHARGING:
		if facing == Vector2i.UP:
			sprite.play("charge_up")
		elif facing == Vector2i.DOWN:
			sprite.play("charge_down")
		elif facing == Vector2i.RIGHT:
			sprite.play("charge_right")
		elif facing == Vector2i.LEFT:
			sprite.flip_h = true
			sprite.play("charge_right")
	
	var collision_event = move_and_collide(velocity)
	if collision_event:
		var struck_object = collision_event.get_collider()
		
		if struck_object is CharacterBody2D:
			if state == States.CHARGING:
				#struck_object.velocity = facing * 250
				#struck_object.state = struck_object.States.KNOCKBACK
				#state = States.STANDING
				#strike_enemy(struck_object)
				pass
		elif struck_object.name == "InternalWall" && state == States.CHARGING:
			strike_enemy(struck_object.get_parent())
		elif struck_object is SinkingBlock && state == States.HITSTUN:
			struck_object.sink()
	

func strike_enemy(struck_object : CharacterBody2D) -> void:
	# put struck object in knockback
	struck_object.velocity = facing * charge_speed
	struck_object.state = struck_object.States.KNOCKBACK
	
	# play SFX
	knockback_sfx.play()
	
	# end own charge
	state = States.STANDING
	
	# get rid of struck object's lasers (if any)
	struck_object.remove_lasers()
	return

func receive_damage() -> void:
	took_damage.emit()
	invulnerable = true
	invulnerability_timer.start()
	
	# play invulnerability flicker
	animator.play("invulnerability_flicker")

func die() -> void:
	state = States.DEAD
	rotation_degrees = -90
	modulate = Color.RED
	died.emit()

func _on_charge_timer_timeout():
	charge_over = true
	return

func _on_invulnerability_timer_timeout():
	# remove invulnerability
	invulnerable = false
	
	# remove invulnerability flicker effect
	animator.stop()
	return

func _on_hurtbox_body_entered(body):
	# if charging and body is not on the projectile layer, do nothing
	if state == States.CHARGING && !body.get_collision_layer_value(5):
		return
	# if invulnerable, do nothing
	elif !invulnerable && state != States.DEAD:
		# otherwise:
		# enter hitstun
		state = States.HITSTUN
		
		# receive knockback based on body's direction and own knockback_speed
		velocity = body.velocity.limit_length() * knockback_speed
		
		# special case for touching a still enemy -- get knocked back relative to current facing
		if velocity == Vector2.ZERO:
			velocity = -facing * knockback_speed
		
		# activate knockback timer which ends hitstun upon completion
		knockback_timer.start()
		
		# play pain SFX
		pain_sfx.play()
		
		# take 1 HP damage
		receive_damage()

func _on_knockback_timer_timeout():
	velocity = Vector2.ZERO
	
	if state == States.HITSTUN:
		state = States.STANDING


func _on_attackbox_body_entered(body):
	if state == States.CHARGING:
		if body is Enemy:
			strike_enemy(body)
	pass # Replace with function body.


func _on_lavabox_body_entered(_body):
	receive_damage() #even if invincible
	velocity = (-velocity * 1000000).limit_length(knockback_speed)
	state = States.HITSTUN
	knockback_timer.start()

	# TODO: knockback
