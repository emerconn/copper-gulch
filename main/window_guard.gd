extends Node
## One graphical session per Linux user, shared by editor runs and exported builds.
## The autoload outlives scene restarts. A crashed process leaves a dangling link.

const LOCK := "copper-gulch.instance"

var owned := false


func _ready() -> void:
	if OS.get_name() != "Linux" or DisplayServer.get_name() == "headless":
		return
	owned = claim(DirAccess.open("user://"))
	if not owned:
		print("Copper Gulch is already running or the instance lock is unavailable.")
		get_tree().quit()
		return
	get_tree().auto_accept_quit = false
	get_tree().root.close_requested.connect(_close_game, CONNECT_DEFERRED | CONNECT_ONE_SHOT)


func _close_game() -> void:
	# Release the players first, then give the mixer time to drop its stream references.
	var tree := get_tree()
	tree.unload_current_scene()
	await tree.create_timer(0.1, true, false, true).timeout
	tree.quit()


func claim(directory: DirAccess) -> bool:
	if directory == null:
		return false
	if directory.is_link(LOCK) and not directory.dir_exists(LOCK):
		directory.remove(LOCK)
	# Linux creates a symbolic link exclusively, so two simultaneous launches can't both win.
	return directory.create_link("/proc/%d" % OS.get_process_id(), LOCK) == OK


func _exit_tree() -> void:
	if owned:
		DirAccess.remove_absolute("user://" + LOCK)
