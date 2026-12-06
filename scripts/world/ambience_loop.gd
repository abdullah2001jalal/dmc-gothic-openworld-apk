extends AudioStreamPlayer
## Restarts the sunlit city ambience when the clip ends (loop-safe source).

func _ready() -> void:
	finished.connect(_restart)
	volume_db = -20.0
	play()

func _restart() -> void:
	play()
