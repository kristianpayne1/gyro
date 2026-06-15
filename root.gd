extends Node

var steam_ready := false

func _ready() -> void:
	var result := Steam.steamInitEx(480)
	print("Steam init result: ", result)        # watch this
	if result["status"] != Steam.STEAM_API_INIT_RESULT_OK:
		printerr("Steam init failed: %s" % result["verbal"])
		return
	Steam.inputInit()
	Steam.enableDeviceCallbacks()
	steam_ready = true

func _process(_delta: float) -> void:
	Steam.run_callbacks()
