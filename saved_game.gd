extends Resource
class_name SavedGame

@export var health : int
@export var max_health : int
@export var keys : int
@export var current_coords : Vector2i
@export var player_pos : Vector2
@export var is_reward_collected : Dictionary
@export var are_blocks_unlocked : Dictionary

@warning_ignore("shadowed_variable")
func _init(health := 2, max_health := 2, keys := 0, current_coords := Vector2i(1,3), player_pos := Vector2(150, 150), is_reward_collected : Dictionary = {}, are_blocks_unlocked : Dictionary = {}):
	self.health = health
	self.max_health = max_health
	self.keys = keys
	self.current_coords = current_coords
	self.player_pos = player_pos
	self.is_reward_collected = is_reward_collected
	self.are_blocks_unlocked = are_blocks_unlocked

func save() -> void:
	ResourceSaver.save(self, "user://save.tres")
