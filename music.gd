extends AudioStreamPlayer

# converts song ID to filepath
var _id_to_BGM : Dictionary = {
	silence = "silence",
	field = preload("res://sound/bgm/MusMus-CT-NV-21 - Field.mp3"),
	castle = preload("res://sound/bgm/MusMus-CT-SC3-NV00 - Castle.mp3"),
	boss = preload("res://sound/bgm/MusMus-CT-NV-01 - Boss.mp3"),
	credits = preload("res://sound/bgm/MusMus-CT-NV-END - Credits.mp3"),
}

func play_by_id(id : String) -> void:
	if _id_to_BGM[id]:
		var bgm = _id_to_BGM[id]
		
		if bgm is String and bgm == "silence":
			stop()
			stream = null
		elif bgm != stream:
			stream = bgm
			play()
		else:
			pass
	else:
		printerr("music.play_by_id(): id '%s' not found" % id)
