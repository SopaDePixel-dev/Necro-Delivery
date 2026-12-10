extends Control

@onready var _btn_continuar: Button = get_node_or_null("BtnContinuar")
@onready var _lbl_msg: Label = get_node_or_null("LblMensaje")
@onready var _anim_cofre: AnimatedSprite2D = get_node_or_null("TextureRect/AnimatedSprite2D")

func _ready() -> void:
	if _btn_continuar and not _btn_continuar.pressed.is_connected(_on_continuar):
		_btn_continuar.pressed.connect(_on_continuar)
	var mus := get_node_or_null("AudioStreamPlayer2D")
	if mus and mus is AudioStreamPlayer2D and not mus.playing:
		mus.play()
	_reproducir_cofre_una_vez()
	_mostrar_mensaje()

func _reproducir_cofre_una_vez() -> void:
	if _anim_cofre == null:
		return
	_anim_cofre.visible = true
	_anim_cofre.stop()
	if _anim_cofre.sprite_frames:
		_anim_cofre.sprite_frames.set_animation_loop("default", false)
	_anim_cofre.play("default")
	if not _anim_cofre.animation_finished.is_connected(_on_cofre_anim_fin):
		_anim_cofre.animation_finished.connect(_on_cofre_anim_fin)

func _on_cofre_anim_fin() -> void:
	if _anim_cofre == null:
		return
	if _anim_cofre.sprite_frames and _anim_cofre.sprite_frames.has_animation("default"):
		var total := _anim_cofre.sprite_frames.get_frame_count("default")
		if total > 0:
			_anim_cofre.animation = "default"
			_anim_cofre.frame = total - 1
	_anim_cofre.pause()

func _mostrar_mensaje() -> void:
	if _lbl_msg == null:
		return
	var tiene_def := Progreso.esqueletos_desbloqueados.has("defensa")
	var tiene_atk := Progreso.esqueletos_desbloqueados.has("ataque")
	if tiene_def and tiene_atk:
		_lbl_msg.text = "Ya tienes todos los esqueletos (base, defensa, ataque)."
	else:
		var ultimo := Progreso.tipo_esqueleto
		if ultimo == "defensa" or ultimo == "ataque":
			if Progreso.esqueletos_desbloqueados.has(ultimo):
				var nombre := "Esqueleto de defensa"
				if ultimo == "ataque":
					nombre = "Esqueleto de ataque"
				_lbl_msg.text = "¡Desbloqueaste: %s!" % nombre
				return
		if not tiene_def:
			_lbl_msg.text = "¡Desbloqueaste: Esqueleto de defensa!"
		else:
			_lbl_msg.text = "¡Desbloqueaste: Esqueleto de ataque!"

func _on_continuar() -> void:
	get_tree().change_scene_to_file("res://Escenas/mapa.tscn")
