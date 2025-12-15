extends Node2D

signal max_health_upgrade_collected
signal health_pickup_collected
signal key_collected
signal lock_block_touched
signal room_changed_sig #oops
signal final_boss_defeated

var current_coords : Vector2i = Vector2i(1, 3)
var coords_to_room : Dictionary = {
																																							Vector2i(1, -6) : preload("res://scenes/rooms/boss.tscn"),
																																							Vector2i(1, -5) : preload("res://scenes/rooms/1,-5.tscn"),
																																							Vector2i(1, -4) : preload("res://scenes/rooms/1,-4.tscn"),
																																							Vector2i(1, -3) : preload("res://scenes/rooms/1,-3.tscn"),
																																							Vector2i(1, -2) : preload("res://scenes/rooms/1,-2.tscn"),
																																							Vector2i(1, -1) : preload("res://scenes/rooms/1,-1.tscn"),
								   Vector2i(-1,0) : preload("res://scenes/rooms/-1,0.tscn"),	Vector2i(0, 0) : preload("res://scenes/rooms/0,0.tscn"),	Vector2i(1, 0) : preload("res://scenes/rooms/1,0.tscn"),	Vector2i(2, 0) : preload("res://scenes/rooms/2,0.tscn"), Vector2i(3, 0) : preload("res://scenes/rooms/3,0.tscn"), Vector2i(4, 0) : preload("res://scenes/rooms/4,0.tscn"),
								   Vector2i(-1, 1) : preload("res://scenes/rooms/-1,1.tscn"),	Vector2i(0, 1) : preload("res://scenes/rooms/0,1.tscn"),	Vector2i(1, 1) : preload("res://scenes/rooms/1,1.tscn"),	Vector2i(2, 1) : preload("res://scenes/rooms/2,1.tscn"), Vector2i(3, 1) : preload("res://scenes/rooms/3,1.tscn"),
																								Vector2i(0, 2) : preload("res://scenes/rooms/0,2.tscn"),	Vector2i(1, 2) : preload("res://scenes/rooms/1,2.tscn"),	Vector2i(2, 2) : preload("res://scenes/rooms/2,2.tscn"),
															 																								Vector2i(1, 3) : preload("res://scenes/rooms/entry.tscn")
}
var is_reward_collected : Dictionary = {} # built in _ready()
var are_blocks_unlocked : Dictionary = {} # built in _ready()

@onready var player : Player = $Player
@onready var tick = $Tick
@onready var room = $Room
@onready var scroll_borders = $ScrollBorders

@onready var enemy_death_sfx = $EnemyDeathSFX
@onready var reward_spawn_sfx = $RewardSpawnSFX


var a = true

const BAT = preload("res://scenes/enemies/enemy.tscn")

const ENEMY_DEATH_ANIMATION = preload("res://scenes/effects/enemy_death_animation.tscn")
const REWARD_SPAWN_ANIMATION = preload("res://scenes/effects/reward_spawn_animation.tscn")

const HEALTH_PICKUP = preload("res://scenes/health_pickup.tscn")

const BULLET = preload("res://scenes/projectiles/bullet.tscn")

var room_changed : bool

# Called when the node enters the scene tree for the first time.
func _ready():
	
	tick.start()
	
	# build is_reward_collected dict from coords_to_room leys
	for key in coords_to_room.keys():
		is_reward_collected.merge({key : false})
		are_blocks_unlocked.merge({key : false})

# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(_delta):
	pass
	#if a:
		#a = false
		#load_room(coords_to_room[current_coords], Vector2(250, 170))

func load_room(new_room : PackedScene, new_player_pos : Vector2):
	# set new player position
	player.position = new_player_pos
	
	# set player's state to walking
	player.state = player.States.STANDING
	
	# set room
	room_changed = true
	remove_child(room)
	room.queue_free()
	room = new_room.instantiate()
	
	# hook up connectors -- need to do this before adding as child so initial children trigger signals
	room.child_entered_tree.connect(_on_room_child_entered_tree)
	
	# get rid of locks if room is unlocked
	if are_blocks_unlocked[current_coords]:
		for node in room.get_children():
			if node is LockBlock:
				node.queue_free()
	
	# add room as child
	call_deferred("add_child", room)
	
	# emit signal indicating room changed, triggering new BGM (if any) and saving (if appropriate)
	room_changed_sig.emit()

func get_enemy_count() -> int:
	var c := 0
	
	for child in room.get_children():
		if child is Enemy && !child.dead:
			c += 1
	
	print("Enemies left: %s" % c)
	return c

func get_player_position() -> Vector2:
	return player.position - position

## Spawn the current room's designated reward at its designated spawn position. If the reward has already been collected on this save, or the room does not have a reward, spawn a health pickup instead.
func spawn_reward():
	var reward_position : Vector2 = room.get_reward_spawn_position()
	var reward
	
	if is_reward_collected[current_coords] || !room.reward:
		reward = HEALTH_PICKUP.instantiate()
	else:
		reward = room.reward.instantiate()
	
	reward.position = reward_position
	
	var animation = REWARD_SPAWN_ANIMATION.instantiate()
	animation.position = reward_position
	add_child(animation)
	animation.play()
	
	reward_spawn_sfx.play()
	
	room_changed = false
	await animation.animation_finished
	if !room_changed:
		room.add_child(reward)
	else:
		print("Player changed rooms, aborting reward spawn")

## Spawn a bullet object aimed at the player at spawn_pos
func spawn_bullet(spawn_pos : Vector2):
	var bullet = BULLET.instantiate()
	bullet.position = spawn_pos
	bullet.velocity = (get_player_position() - bullet.position).normalized() * bullet.speed
	room.add_child(bullet)

func _on_enemy_died(enemy_position, enemy):
	enemy.queue_free()
	var animation = ENEMY_DEATH_ANIMATION.instantiate()
	animation.position = enemy_position
	room.add_child(animation)
	animation.play()
	enemy_death_sfx.play()
	
	if get_enemy_count() == 0:
		print("All enemies defeated!")
		
		# spawn reward (unless boss room
		if !room.is_boss_room:
			room_changed = false
			if animation:
				await animation.animation_finished
			if !room_changed:
				call_deferred("spawn_reward")
			else:
				print("Player changed rooms, aborting reward spawn")
		
		if current_coords == Vector2i(1,-6):
			final_boss_defeated.emit()
			
func _on_tick_timeout():
	for child in room.get_children():
		if child is Enemy:
			if child.state == child.States.STANDING:
				child.pathfind(player.position - position)
			child.check_attack()
			


func _on_room_child_entered_tree(node):
	if node is Enemy:
		node.died.connect(_on_enemy_died)
		node.fired_bullet.connect(_on_bullet_fired)
	elif node is Pickup:
		node.touched.connect(_on_pickup_touched)
	elif node is LockBlock:
		node.touched.connect(_on_lock_block_touched)

## Upon touching the edge of the screen, load the next room
func _on_scroll_borders_border_touched(direction) -> void:
	# ignore if player is dead (IMPORTANT)
	if player.state == player.States.DEAD:
		return
	
	var new_player_pos
	current_coords += direction
	
	match direction:
		Vector2i.LEFT:
			new_player_pos = Vector2(scroll_borders.get_right_border_x() - 14 + position.x, player.position.y)
		Vector2i.RIGHT:
			new_player_pos = Vector2(scroll_borders.get_left_border_x() + 14 + position.x, player.position.y)
		Vector2i.UP:
			new_player_pos = Vector2(player.position.x, scroll_borders.get_down_border_y() - 14 + position.y)
		Vector2i.DOWN:
			new_player_pos = Vector2(player.position.x, scroll_borders.get_up_border_y() + 14 + position.y)
		_:
			printerr("_on_scroll_borders_border_touched received non-cardinal vector")
			new_player_pos = Vector2(100, 100)
	
	load_room(coords_to_room[current_coords], new_player_pos)
	return

func _on_pickup_touched(type : Pickup.PickupTypes) -> void:
	match type:
		Pickup.PickupTypes.HealthPickup:
			health_pickup_collected.emit()
		Pickup.PickupTypes.MaxHealthUpgrade:
			# note collection of reward
			is_reward_collected[current_coords] = true
			max_health_upgrade_collected.emit()
		Pickup.PickupTypes.Key:
			# note collection of reward
			is_reward_collected[current_coords] = true
			key_collected.emit()

func _on_lock_block_touched() -> void:
	# signal Main to check key count; if keys > 0, calls destroy_lock_blocks()
	lock_block_touched.emit()

func _on_bullet_fired(spawn_pos : Vector2) -> void:
	spawn_bullet(spawn_pos)

func destroy_lock_blocks() -> void:
	# destroy all lock blocks in current room
	for node in room.get_children():
		if node is LockBlock:
			# TODO: play key-in-lock sound
			
			# play gfx
			var animation = ENEMY_DEATH_ANIMATION.instantiate()
			animation.position = node.position
			add_child(animation)
			animation.play()
			
			# get rid of block
			node.queue_free()
			
			# save status of room's locks
			are_blocks_unlocked[current_coords] = true
