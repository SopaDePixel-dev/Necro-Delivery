extends Control

@onready var _lbl_msg: Label = get_node_or_null("Panel/VBox/Mensaje")
@onready var _lbl_estado: Label = get_node_or_null("Panel/VBox/Estado")
@onready var _btn_vida: Button = get_node_or_null("Panel/VBox/BtnVida")
@onready var _btn_ataque: Button = get_node_or_null("Panel/VBox/BtnAtaque")
@onready var _btn_defensa: Button = get_node_or_null("Panel/VBox/BtnDefensa")

var _elegido := false

func _ready() -> void:
	_actualizar_estado()
	if _lbl_msg:
		_lbl_msg.text = "Elige una recompensa gratuita (solo una vez)."

func _actualizar_estado() -> void:
	if _lbl_estado == null:
		return
	_lbl_estado.text = "Vida: %d/%d | Daño+ : %d | Defensa+ : %d" % [
		Progreso.necro_hp,
		CombateDatos.NECRO_HP,
		int(Progreso.mejoras.get("danio", 0)),
		int(Progreso.mejoras.get("defensa", 0))
	]

func _mensaje(txt: String) -> void:
	if _lbl_msg:
		_lbl_msg.text = txt

func _deshabilitar_opciones() -> void:
	_elegido = true
	if _btn_vida:
		_btn_vida.disabled = true
	if _btn_ataque:
		_btn_ataque.disabled = true
	if _btn_defensa:
		_btn_defensa.disabled = true

func _on_btn_vida_pressed() -> void:
	if _elegido:
		return
	var cura := 20
	var antes := Progreso.necro_hp
	Progreso.necro_hp = mini(CombateDatos.NECRO_HP, Progreso.necro_hp + cura)
	var gano := Progreso.necro_hp - antes
	if gano <= 0:
		_mensaje("Tu vida ya está al máximo (no se usó la recompensa).")
	else:
		_mensaje("Ganaste +%d de vida (gratis)." % gano)
	_deshabilitar_opciones()
	_actualizar_estado()

func _on_btn_ataque_pressed() -> void:
	if _elegido:
		return
	Progreso.mejoras["danio"] = int(Progreso.mejoras.get("danio", 0)) + 2
	_mensaje("Ganaste +2 de daño al esqueleto (gratis).")
	_deshabilitar_opciones()
	_actualizar_estado()

func _on_btn_defensa_pressed() -> void:
	if _elegido:
		return
	Progreso.mejoras["defensa"] = int(Progreso.mejoras.get("defensa", 0)) + 1
	_mensaje("Ganaste +1 de defensa al esqueleto (gratis).")
	_deshabilitar_opciones()
	_actualizar_estado()

func _on_btn_volver_pressed() -> void:
	get_tree().change_scene_to_file("res://Escenas/mapa.tscn")
