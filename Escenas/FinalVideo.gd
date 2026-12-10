extends Control

signal terminado

func _ready() -> void:
	terminado.connect(_ir_al_menu, CONNECT_ONE_SHOT)
	var vp := VideoStreamPlayer.new()
	vp.name = "VP"
	vp.set_anchors_preset(Control.PRESET_FULL_RECT)
	vp.autoplay = false
	vp.expand = true
	vp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(vp)
	var ruta := "res://Otros/Final.ogv"
	if not ResourceLoader.exists(ruta):
		ruta = "res://Otros/Final.mp4"
	var stream = load(ruta)
	if stream == null:
		call_deferred("_ir_al_menu")
		return
	vp.stream = stream
	vp.finished.connect(func(): emit_signal("terminado"), CONNECT_ONE_SHOT)
	vp.play()

func _ir_al_menu() -> void:
	set_process_input(false)
	get_tree().call_deferred("change_scene_to_file", "res://Escenas/menu_principal.tscn")

func _input(event: InputEvent) -> void:
	if (event is InputEventKey and event.pressed) or (event is InputEventMouseButton and event.pressed):
		emit_signal("terminado")
