extends Node2D
class_name Room

enum BGMs {FIELD, CASTLE}

const SINKING_BLOCK = preload("res://scenes/sinking_block.tscn")

@onready var tiles = $Tiles


# room id
@export var id : String

# node to reveal upon slaying all enemies in the room (unless previously collected)
@export var reward : PackedScene

## If true, game will not save on entry. Used for final boss room (if this game even ends up having saving.)
@export var no_save : bool = false
@export var is_boss_room : bool = false

## BGM to play in room (as id)
@export var bgm_id : String

# Called when the node enters the scene tree for the first time.
#func _ready():
	#pass # Replace with function body.


# Called every frame. 'delta' is the elapsed time since the previous frame.
#func _process(delta):
	#pass

func get_reward_spawn_position() -> Vector2:
	return $RewardSpawn.position

func sink_all_blocks() -> void:
	if $SinkingBlocks:
		for block in $SinkingBlocks.get_children():
			block.sink()

func remove_entryway() -> void:
	#remove (6,9) to (8,10)
	for coords in [Vector2i(6, 9), Vector2i(7, 9), Vector2i(8, 9), Vector2i(6, 10), Vector2i(7, 10), Vector2i(8,10)]:
		tiles.set_cell(0, coords, 1, Vector2i(6, 7))
		
	# spawn blocks to replace (6, 9) to (8, 9)

func _on_area_2d_body_entered(_body):
	remove_entryway()
	
	# change music via evil code
	get_parent().get_parent().music.play_by_id("boss")
	
	for coords : Vector2 in [Vector2(156, 228), Vector2(180, 228), Vector2(204, 228)]:
		var block := SINKING_BLOCK.instantiate()
		block.position = coords
		$SinkingBlocks.call_deferred("add_child", block)
		$BlockSpawnSFX.play()
	$Area2D.queue_free()


func _on_white_knight_phase_changed(new_phase) -> void:
	if new_phase == 1:
		sink_all_blocks()
		$MovingBlockPath.show_blocks()
	if new_phase == 2:
		$MovingBlockPath.start_block_movement()

func stop_block_movement():
	$MovingBlockPath.stop_block_movement()
