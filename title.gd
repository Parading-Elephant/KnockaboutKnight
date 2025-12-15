extends Node2D
signal continue_picked(save : SavedGame)
signal new_game_picked

@onready var ng_row = $Background/V/NGRow
@onready var ng_button = $Background/V/NGRow/NGButton

@onready var cont_row = $Background/V/ContRow
@onready var cont_button = $Background/V/ContRow/ContButton

const SAVE_HP_TEXTURE = preload("res://scenes/ui/save_hp_texture.tscn")
const SAVE_KEY_TEXTURE = preload("res://scenes/ui/save_key_texture.tscn")

var saved_game : SavedGame

# Called when the node enters the scene tree for the first time.
func _ready():
	# attempt to load save from file
	saved_game = ResourceLoader.load("user://save.tres")
	
	# check if save exists
	if saved_game:
		# if it does, build and show ContRow and give ContButton focus
		
		# add one narrow HP square for each MHP
		# add one gold key for each Key
		for i in saved_game.max_health:
			cont_row.add_child(SAVE_HP_TEXTURE.instantiate())
		for i in saved_game.keys:
			cont_row.add_child(SAVE_KEY_TEXTURE.instantiate())
		
		cont_row.show()
		cont_button.grab_focus()
	else:
		# otherwise, give NGRButton focus
		ng_button.grab_focus()


# Called every frame. 'delta' is the elapsed time since the previous frame.
#func _process(delta):
	#pass

func _on_cont_button_pressed():
	continue_picked.emit(saved_game)

func _on_ng_button_pressed():
	new_game_picked.emit()
