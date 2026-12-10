extends Control

@onready var lbl_dinero: Label = $Panel/VBox/Dinero
@onready var lbl_mensaje: Label = $Panel/VBox/Mensaje
@onready var btn_volver: Button = $Panel/VBox/BtnVolver

func _ready() -> void:
	_actualizar()
	if lbl_mensaje:
		lbl_mensaje.text = ""
	var mus := get_node_or_null("AudioStreamPlayer2D")
	if mus and mus is AudioStreamPlayer2D and not mus.playing:
		mus.play()

func _actualizar() -> void:
	if lbl_dinero:
		lbl_dinero.text = "Monedas: %d" % Progreso.dinero

func _mostrar_msg(txt: String) -> void:
	if lbl_mensaje:
		lbl_mensaje.text = txt

func _comprar_pocion_vida() -> void:
	var coste := 30
	var curacion := 30
	if Progreso.dinero < coste:
		_mostrar_msg("No tienes suficientes monedas.")
		return
	Progreso.dinero -= coste
	Progreso.necro_hp = mini(CombateDatos.NECRO_HP, Progreso.necro_hp + curacion)
	_actualizar()
	_mostrar_msg("Se te ha sumado +%d de vida." % curacion)

func _comprar_pocion_ataque() -> void:
	var coste := 50
	var valor := 2
	if Progreso.dinero < coste:
		_mostrar_msg("No tienes suficientes monedas.")
		return
	Progreso.dinero -= coste
	Progreso.mejoras["danio"] = int(Progreso.mejoras.get("danio", 0)) + valor
	_actualizar()
	_mostrar_msg("Se te ha sumado +%d de daño al esqueleto." % valor)

func _comprar_pocion_defensa() -> void:
	var coste := 50
	var valor := 1
	if Progreso.dinero < coste:
		_mostrar_msg("No tienes suficientes monedas.")
		return
	Progreso.dinero -= coste
	Progreso.mejoras["defensa"] = int(Progreso.mejoras.get("defensa", 0)) + valor
	_actualizar()
	_mostrar_msg("Se te ha sumado +%d de defensa al esqueleto." % valor)

func _on_btn_vida_pressed() -> void:
	_comprar_pocion_vida()

func _on_btn_ataque_pressed() -> void:
	_comprar_pocion_ataque()

func _on_btn_defensa_pressed() -> void:
	_comprar_pocion_defensa()

func _on_btn_volver_pressed() -> void:
	get_tree().change_scene_to_file("res://Escenas/mapa.tscn")
