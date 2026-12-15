extends SceneTree

const Guard := preload("res://main/window_guard.gd")


func _initialize() -> void:
	if OS.get_name() != "Linux":
		quit()
		return
	var guard := Guard.new()
	var path := "user://guard-test-%d" % OS.get_process_id()
	if DirAccess.make_dir_absolute(path) != OK:
		quit(1)
		return
	var folder := DirAccess.open(path)
	var first := guard.claim(folder)
	var second := guard.claim(folder)
	folder.remove(Guard.LOCK)
	folder.create_link("/proc/0", Guard.LOCK)
	var recovered := guard.claim(folder)
	folder.remove(Guard.LOCK)
	DirAccess.remove_absolute(path)
	guard.free()
	if not first or second or not recovered:
		push_error("Expected exclusive access and recovery after a stale game lock")
		quit(1)
		return
	quit()
