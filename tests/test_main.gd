extends SceneTree


func _initialize() -> void:
	run_test.call_deferred()


func run_test() -> void:
	var path: String = ProjectSettings.get_setting("application/run/main_scene", "")
	if path.is_empty() or not ResourceLoader.exists(path, "PackedScene"):
		push_error("Missing startup scene")
		quit(1)
		return

	var result := change_scene_to_file(path)
	if result != OK:
		push_error("Cannot start %s: %s" % [path, error_string(result)])
		quit(1)
		return

	await scene_changed
	var title := current_scene.get_node_or_null("Title") as Label
	if not title or not title.is_visible_in_tree():
		push_error("Startup title is missing or hidden")
		quit(1)
		return

	if title.text != ProjectSettings.get_setting("application/config/name"):
		push_error("Startup title should match the project name")
		quit(1)
		return

	quit(0)
