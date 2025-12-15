extends CharacterBody2D
class_name Enemy

signal died(position : Vector2, enemy)
signal fired_bullet(position : Vector2)
signal phase_changed(new_phase : int)

enum States {STANDING, MOVING, KNOCKBACK, DYING, ATTACKING, WALLSTUN, PAUSED, STILL, ATTACK_RECOVERY, CHARGING}
enum MovementTypes {RUSH, NO_MOVE, STAY_ALIGNED}
enum AttackTypes {NONE, BULLET, LASER, QUAD_LASER, MATADOR, BULLET_WAVE, FINAL_BOSS, CHARGE}

const LASER = preload("res://scenes/projectiles/laser.tscn")

@export var speed = 50.0
@export var charge_speed : float = 300 # charging speed in pixels per second
@export var movement_type : MovementTypes = MovementTypes.RUSH
@export var attack_type : AttackTypes = AttackTypes.NONE
var chosen_attack : AttackTypes = AttackTypes.NONE
@export var target_distance : float = 0.0 # target distance from player if set to STAY_ALIGNED
## Duration for laser attacks.
@export var state : States = States.STANDING
@export var facing : Vector2 = Vector2.DOWN

@export var directional_animations : bool = false
@export var animated_wallstun : bool = true

var dead : bool = false
var in_attack_cooldown : bool = true
var active_lasers : Array[Node] = []
var phase = 0 # for final boss

@onready var sprite = $Sprite
@onready var attack_sfx = $AttackSFX
@onready var knockback_sfx = $KnockbackSFX
@onready var wall_hit_sfx = $WallHitSFX
@onready var projectile_sfx = $ProjectileSFX
@onready var wallstun_animator = $WallstunAnimator
@onready var wallstun_timer = $WallstunTimer
@onready var attack_cooldown_timer = $AttackCooldownTimer
@onready var attack_windup_timer = $AttackWindupTimer
@onready var attack_duration_timer = $AttackDurationTimer


func _ready():
	sprite.play()

func die():
	if position.y > 12 && position.y < 252 && position.x > 12 && position.x < 350:
		await get_tree().create_timer(0.04).timeout
	
	dead = true
	died.emit(position, self)

func pathfind(player_pos):
	var pos_diff : Vector2 = player_pos - position
	
	if movement_type == MovementTypes.RUSH:
		if abs(pos_diff.x) >= abs(pos_diff.y):
			if pos_diff.x < 0:
				facing = Vector2.LEFT
			else:
				facing = Vector2.RIGHT
		else:
			if pos_diff.y < 0:
				facing = Vector2.UP
			else:
				facing = Vector2.DOWN
	elif movement_type == MovementTypes.STAY_ALIGNED:
		if abs(pos_diff.x) >= abs(pos_diff.y):
			if pos_diff.x < 0:
				facing = Vector2.LEFT
			else:
				facing = Vector2.RIGHT
		else:
			if pos_diff.y < 0:
				facing = Vector2.UP
			else:
				facing = Vector2.DOWN
	elif movement_type == MovementTypes.NO_MOVE:
		facing = Vector2.DOWN

func check_attack():
	if !in_attack_cooldown && state != States.KNOCKBACK && state != States.WALLSTUN && state != States.ATTACKING && state != States.CHARGING && state != States.PAUSED:		
		if attack_type == AttackTypes.FINAL_BOSS:
			match phase:
				0:
					chosen_attack = AttackTypes.CHARGE
				1:
					chosen_attack = [AttackTypes.CHARGE, AttackTypes.BULLET].pick_random()
				2:
					chosen_attack = [AttackTypes.CHARGE, AttackTypes.CHARGE, AttackTypes.BULLET, AttackTypes.QUAD_LASER, AttackTypes.QUAD_LASER].pick_random()
				_:
					printerr("check_attack(): final boss phase not in (0, 2)")
		else:
			chosen_attack = attack_type
		
		if chosen_attack == AttackTypes.BULLET:
			sprite.play("attack")
			state = States.ATTACKING
			in_attack_cooldown = true
			attack_windup_timer.start()
			attack_cooldown_timer.start()
		elif chosen_attack == AttackTypes.LASER || chosen_attack == AttackTypes.QUAD_LASER:
			sprite.play("attack")
			state = States.ATTACKING
			in_attack_cooldown = true
			attack_windup_timer.start()
			attack_cooldown_timer.start()
		elif chosen_attack == AttackTypes.CHARGE:
			state = States.CHARGING
			in_attack_cooldown = true
			attack_cooldown_timer.start()
			$ChargeTimeout.start()

func attack() -> void:
	attack_sfx.play()
	if chosen_attack == AttackTypes.BULLET:
		fired_bullet.emit(position)
		projectile_sfx.play()
		state = States.STANDING
	if chosen_attack == AttackTypes.LASER:
		generate_laser(facing)
		attack_duration_timer.start()
	if chosen_attack == AttackTypes.QUAD_LASER:
		generate_laser(Vector2.UP)
		generate_laser(Vector2.DOWN)
		generate_laser(Vector2.LEFT)
		generate_laser(Vector2.RIGHT)
		attack_duration_timer.start()
	return

func generate_laser(direction : Vector2) -> void:
	var laser = LASER.instantiate()
	
	if attack_type == AttackTypes.FINAL_BOSS:
		laser.use_boss_gfx = true
	if chosen_attack == AttackTypes.QUAD_LASER:
		laser.quieter = true
	
	laser.facing = -direction
	laser.position = direction * 15
	active_lasers.append(laser)
	add_child(laser)
	return

func _physics_process(delta):
	if state == States.STANDING:
		velocity = facing * speed
		
		if directional_animations:
			if velocity.normalized() == Vector2.RIGHT:
				if sprite.animation != "idle_right" || sprite.flip_h:
					sprite.flip_h = false
					sprite.play("idle_right")
			elif velocity.normalized() == Vector2.LEFT:
				if sprite.animation != "idle_left" || !sprite.flip_h:
					sprite.flip_h = true
					sprite.play("idle_right")
			elif velocity.normalized() == Vector2.UP:
				if sprite.animation != "idle_up":
					sprite.flip_h = false
					sprite.play("idle_up")
			elif velocity.normalized() == Vector2.DOWN:
				if sprite.animation != "idle_down":
					sprite.flip_h = false
					sprite.play("idle_down")
	elif state == States.PAUSED || state == States.STILL || state == States.ATTACKING:
		velocity = Vector2.ZERO
	elif state == States.CHARGING:
		velocity = facing * charge_speed
		
		if facing == Vector2.RIGHT:
			if sprite.animation != "charge_right" || sprite.flip_h:
				sprite.flip_h = false
				sprite.play("charge_right")
		elif velocity.normalized() == Vector2.LEFT:
			if sprite.animation != "charge_right" || !sprite.flip_h:
				sprite.flip_h = true
				sprite.play("charge_right")
		elif velocity.normalized() == Vector2.UP:
			if sprite.animation != "charge_up":
				sprite.flip_h = false
				sprite.play("charge_up")
		elif velocity.normalized() == Vector2.DOWN:
			if sprite.animation != "charge_down":
				sprite.flip_h = false
				sprite.play("charge_down")
		
	var old_velocity = velocity
	
	var collision_information = move_and_collide(velocity * delta)
	
	if collision_information:
		var struck_object = collision_information.get_collider()
		
		# pass on knockback to struck enemies
		if state == States.KNOCKBACK && struck_object is Enemy && old_velocity != Vector2.ZERO && struck_object.state != States.WALLSTUN:
			velocity = old_velocity
			struck_object.state = States.KNOCKBACK
			struck_object.velocity = old_velocity
			struck_object.remove_lasers()
			knockback_sfx.play()
		# enter wallstun upon touching a wall or another enemy in wallstun
		elif state == States.KNOCKBACK && (struck_object is TileMap || struck_object is LockBlock || struck_object is SinkingBlock || struck_object is MovingBlock || struck_object is Enemy):
			# enter wallstun
			state = States.WALLSTUN
			velocity = Vector2.ZERO
			
			# play vertical jitter for horizontal collisions, horizontal jitter for vertical collisions
			var angle := collision_information.get_angle()
			var animation : String
			
			# convert angle to degrees because I'm too lazy to relearn radians
			angle = rad_to_deg(angle)
			
			# only 90-degree collisions are possible, so this works
			if int(angle) % 180 == 0:
				animation = "horizontal"
			else:
				animation = "vertical"
			
			# set and start wallstun timer
			wallstun_timer.wait_time = wallstun_animator.get_animation(animation).length
			wallstun_timer.start()
			
			# play wallstun sfx
			wall_hit_sfx.play()
			
			# play wallstun effect (unless flagged not to)
			if animated_wallstun:
				wallstun_animator.play(animation)
			if struck_object is SinkingBlock:
				struck_object.sink()
		else:
			state = States.STANDING
			velocity = Vector2.ZERO

# not handling it this way because I don't want the bullet to be a child of the enemy
#func fire_bullet(pos_diff : Vector2) -> void:
	#var bullet = BULLET.instantiate()
	#bullet.velocity = pos_diff.normalized() * bullet.speed
	#add_child(bullet)

func _on_hurtbox_body_entered(_body):
	if state == States.KNOCKBACK:
		die()

func _on_wallstun_timer_timeout():
	# end wallstun
	if state == States.WALLSTUN:
		state = States.STANDING
		pass

func _on_attack_cooldown_timer_timeout():
	in_attack_cooldown = false

func _on_sprite_animation_looped():
	if sprite.animation == "attack":
		sprite.play("idle_down")

func _on_attack_windup_timer_timeout():
	if state == States.ATTACKING:
		attack()

func _on_attack_duration_timer_timeout():
	remove_lasers()
	if state == States.ATTACKING:
		state = States.STANDING

func remove_lasers():
	for i in range(active_lasers.size() - 1, -1, -1):
		active_lasers[i].queue_free()
	active_lasers.clear()

func _on_initial_attack_delay_timer_timeout():
	in_attack_cooldown = false
	return

func _on_attacked():
	if !active_lasers.is_empty():
		remove_lasers()


func _on_charge_timeout_timeout():
	if state == States.CHARGING:
		state = States.STANDING

func unpause():
	state = States.STANDING

func jump():
	
	# disable collision
	$Collision.set_deferred("disabled", true)
	$Deathbox/CollisionShape2D.set_deferred("disabled", true)
	$LavaDetectBox/CollisionShape2D.set_deferred("disabled", true)
	
	# change state to JUMPING or PAUSED or something
	state =  States.PAUSED
	
	#play spin animation
	sprite.play("spin")
	
	# place shadow at departure point
	var shadow := Sprite2D.new()
	shadow.texture = preload("res://graphics/gfx/shadow.png")
	shadow.position = position
	get_parent().add_child(shadow)
	
	# tween pos.y to -40 or something
	# create a fresh tween every time to avoid bugs (idk if there's a way to reuse them that isn't busted)
	var tween := create_tween()
	tween.tween_property(self, "position", Vector2(position.x, position.y - 200), 1.0)
	
	# wait for tween
	await get_tree().create_timer(1.0).timeout
	tween.stop()
	
	# set position to above middle of screen
	self.position = Vector2(180, -24)
	# small additional wait (while shadow tweens to arrival point?)
	
	tween = create_tween()
	tween.tween_property(shadow, "position", Vector2(180, 150), 0.2)
	await get_tree().create_timer(0.2).timeout
	tween.stop()
	# leap back onscreen via tween
	tween = create_tween()
	tween.tween_property(self, "position", Vector2(180, 150), 0.8)
	await get_tree().create_timer(1.0).timeout
	tween.stop()
	
	# delete shadow
	shadow.queue_free()
	
	# wait
	await get_tree().create_timer(0.01).timeout
	# change state back to STANDING
	state = States.STANDING
	
	# emit phase_changed(phase : int) signal, signaling Room to change arena walls
	phase_changed.emit(phase)
	
	# re-enable collision
	$Collision.set_deferred("disabled", false)
	$Deathbox/CollisionShape2D.set_deferred("disabled", false)
	$LavaDetectBox/CollisionShape2D.set_deferred("disabled", false)
	# done


# begin to move when player crosses line
func _on_area_2d_body_entered(_body):
	unpause()


func _on_lava_detect_box_body_entered(_body):
	if phase < 2:
		phase += 1
		jump()
	else:
		# lots of get_parent() calls here because idgaf
		# TODO:
		# pause player's movement
		var player = get_parent().get_parent().player
		player.state = player.States.PAUSED
		player.velocity = Vector2.ZERO
		
		# kill music
		get_parent().get_parent().get_parent().music.play_by_id("silence")
		
		# stop blocks
		get_parent().stop_block_movement()
		
		# spin around
		state = States.PAUSED
		sprite.play("spin")
		sprite.speed_scale = 2.0
		# wait 2 seconds
		await get_tree().create_timer(1.2).timeout
		
		# *then* die
		die()
