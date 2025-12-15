extends Node2D

@onready var music = $Music
var field : Node
@onready var ui = $UI
var title : Node

@onready var victory_screen = $VictoryScreen
@onready var game_over_screen = $GameOverScreen


@onready var unlock_sfx = $UnlockSFX

@onready var game_over_screen_timer = $GameOverScreenTimer
@onready var game_over_wait_timer = $GameOverWaitTimer

var player_hp = 2
var player_hp_max = 2
var keys = 0

@export var debug = false
@export var ignore_save = false

var BGM_to_id : Dictionary = {Room.BGMs.FIELD : "", Room.BGMs.CASTLE : ""}
var just_loaded : bool

const TITLE = preload("res://scenes/ui/title.tscn")
const FIELD_PACKED = preload("res://scenes/field.tscn")

# Called when the node enters the scene tree for the first time.
func _ready():
	ui.update_health_bar(0, 2)
	ui.update_keys(0)
	
	load_title_screen()
	
	#load_game()
	#if debug:
		#player_hp = 6
		#player_hp_max = 6
		#keys = 5
	
	# move this stuff
	#ui.update_health_bar(player_hp, player_hp_max)
	#ui.update_keys(keys)

# Called every frame. 'delta' is the elapsed time since the previous frame.
func _process(_delta):
	# check for fullscreen toggle
	if Input.is_action_just_pressed("ui_fullscreen"):
		if DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_WINDOWED || DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_MAXIMIZED:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
		else:
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	if game_over_screen.visible && Input.is_action_just_pressed("charge"):
		game_over_wait_timer.wait_time = game_over_wait_timer.time_left * 0.5
		game_over_wait_timer.start()

func save_game():
	var saved_game : SavedGame = SavedGame.new(player_hp, player_hp_max, keys, field.current_coords, field.player.position,
		field.is_reward_collected, field.are_blocks_unlocked)
	saved_game.save()


func load_game():
	just_loaded = true
	
	#load field
	load_field()
	
	# load game
	
	var saved_game : SavedGame = ResourceLoader.load("user://save.tres")
	
	if saved_game && !ignore_save:
		player_hp = saved_game.health
		player_hp_max = saved_game.max_health
		keys = saved_game.keys
		field.current_coords = saved_game.current_coords
		field.player.position = saved_game.player_pos
		field.is_reward_collected = saved_game.is_reward_collected
		field.are_blocks_unlocked = saved_game.are_blocks_unlocked
		field.load_room(field.coords_to_room[field.current_coords], saved_game.player_pos)
	
	# show field
	field.show()
	
	# update ui
	ui.update_health_bar(player_hp, player_hp_max)
	ui.update_keys(keys)

func new_game():
	# load field
	load_field()

	# initialize values
	player_hp = 2
	player_hp_max = 2
	keys = 0
	field.current_coords = Vector2i(1, 3)
	field.player.position = Vector2(150, 150) # TODO: fix
	field.load_room(field.coords_to_room[field.current_coords], Vector2(240, 180))
	
	# display field
	field.show()
	
	# update ui
	ui.update_health_bar(player_hp, player_hp_max)
	ui.update_keys(keys)

func victory():
	field.hide()
	
	victory_screen.show()
	
	field.player.queue_free()
	
	music.play_by_id("credits")
	

func modify_current_hp(modifier : int) -> void:
	player_hp = min(player_hp + modifier, player_hp_max)
	
	ui.update_health_bar(player_hp, player_hp_max)
	
	# check for and handle game over
	if(player_hp == 0):
		field.player.die()
		field.tick.stop()
		for node in field.room.get_children():
			if node is Enemy:
				node.state = node.States.PAUSED
		print("Game over!")

func _on_player_took_damage():
	# subtract 1 from player's HP
	modify_current_hp(-1)

func _on_field_health_pickup_collected():
	modify_current_hp(1)

func _on_field_max_health_upgrade_collected():
	player_hp_max += 1
	modify_current_hp(1)

func _on_field_key_collected():
	keys += 1
	ui.update_keys(keys)

func _on_field_lock_block_touched():
	# if keys > 0, reduce keys by 1 and signal field to unlock current room 
	if keys > 0:
		keys -= 1
		ui.update_keys(keys)
		field.destroy_lock_blocks()
		unlock_sfx.play()


func _on_field_room_changed_sig():
	# change music
	music.play_by_id(field.room.bgm_id)
	
	# save game (unless current room prevents saving)
	if !field.room.no_save && !just_loaded:
		save_game()
	just_loaded = false

func _on_field_final_boss_defeated():
	await get_tree().create_timer(1.0).timeout
	victory()


func _on_player_died():
	music.play_by_id("silence")
	game_over_screen_timer.start()

func _on_game_over_screen_timer_timeout():
	field.hide()
	remove_child(field)
	field.queue_free()
	game_over_screen.show()
	game_over_wait_timer.start()

func _on_game_over_wait_timer_timeout():
	game_over_screen.hide()
	game_over_wait_timer.wait_time = 3.0
	load_title_screen()

func load_title_screen() -> void:
	title = TITLE.instantiate()
	add_child(title)
	title.continue_picked.connect(_on_title_continue_picked)
	title.new_game_picked.connect(_on_title_new_game_picked)

## called by both load_game and new_game
func load_field() -> void:
	pass
	# instantiate field screen
	field = FIELD_PACKED.instantiate()
	
	# add to tree
	add_child(field)
	
	# hook up signals
	
	# item collection signals
	field.health_pickup_collected.connect(_on_field_health_pickup_collected)
	field.max_health_upgrade_collected.connect(_on_field_max_health_upgrade_collected)
	field.key_collected.connect(_on_field_key_collected)
	
	# room changed signal
	field.room_changed_sig.connect(_on_field_room_changed_sig)
	
	# lock block signal
	field.lock_block_touched.connect(_on_field_lock_block_touched)
	
	# final boss defeat signal
	field.final_boss_defeated.connect(_on_field_final_boss_defeated)
	
	# player signals
	field.player.died.connect(_on_player_died)
	field.player.took_damage.connect(_on_player_took_damage)
	

func _on_title_continue_picked(_save : SavedGame) -> void:
	title.hide()
	title.queue_free()
	load_game() # didn't actually need to pass that lol, file management should go through Main

func _on_title_new_game_picked() -> void:
	title.hide()
	title.queue_free()
	new_game()
	pass
