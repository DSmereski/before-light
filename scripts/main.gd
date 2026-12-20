extends Node
## Entry point. Picks a module by first user arg (after --), else random implemented.
## Usage: godot --path . -- starfield

const Registry := preload("res://scripts/registry.gd")

func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var mod_name := "starfield"
	if args.size() > 0:
		mod_name = args[0]
	var path: String = Registry.scene_path(mod_name)
	print("Before Light boot ok | module=%s | window=%s" % [mod_name, get_window().get_visible_rect().size])
	if path.is_empty():
		push_error("Before Light: unknown or unimplemented module: " + mod_name)
		return
	add_child(load(path).instantiate())
