class_name DesktopSource
extends Node2D
## Renders Desktop95 offscreen and hands modules back the pixels.
##
## Puzzle needs the desktop as an Image it can cut into tiles; Punch Out needs
## one it can punch holes in and copy pieces out of. A SubViewport can't be
## asked for a synchronous snapshot, so this asks for one render
## (UPDATE_ONCE), waits the frame it takes, and then publishes image/texture.
## Callers get the previous image (or null on the first frame) while waiting.

var viewport: SubViewport
var image: Image
var texture: ImageTexture

var _painter: Desktop95
var _wait := 0
var _asked := Vector2i.ZERO


func _ready() -> void:
	viewport = SubViewport.new()
	viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
	_painter = Desktop95.new()
	viewport.add_child(_painter)
	add_child(viewport)
	_wait = 1


func _process(_delta: float) -> void:
	if _wait <= 0:
		return
	_wait -= 1
	if _wait > 0:
		return
	if DisplayServer.get_name() == "headless":
		# The dummy renderer owns no real textures, so there is nothing to read
		# back: asking for the image every frame would log an error forever.
		# Headless runs still exercise the module's parse and boot; the pixels
		# only exist in a real window.
		return
	var tex := viewport.get_texture()
	if tex == null:
		return
	var got := tex.get_image()
	if got == null or got.get_width() <= 0:
		_wait = 1
		return
	image = got
	texture = ImageTexture.create_from_image(got)


## Ask for the desktop at this size; the new pixels arrive a frame later.
func request(size: Vector2) -> void:
	var want := Vector2i(maxi(1, int(size.x)), maxi(1, int(size.y)))
	if want == _asked and image != null:
		return
	_asked = want
	viewport.size = want
	_painter.canvas_size = size
	viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
	_wait = 2
