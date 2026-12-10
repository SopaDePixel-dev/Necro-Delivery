extends Control

signal turno_terminado
signal batalla_terminada(resultado: String)

const TIEMPO := 0.32

# Fondos
@onready var _fondo_ceniza: Sprite2D = get_node_or_null("FondoCeniza")
@onready var _fondo_guardia_coloso: Sprite2D = get_node_or_null("fondo_guardiaEsq_ColosoHueso")
@onready var _fondo_ilusionista: Sprite2D = get_node_or_null("fondo_Ilucionista")
@onready var _fondo_ratas: Sprite2D = get_node_or_null("fondo_Ratas_Sanguijuelas")

# Enemigos bestia
@onready var _bestia_full: Sprite2D = get_node_or_null("BestiaDeCeniza_FullVida")
@onready var _bestia_baja: Sprite2D = get_node_or_null("BestiaDeCeniza_VidaBaja")
@onready var _bestia_muerto: Sprite2D = get_node_or_null("BestiaDeCeniza_Muerto")
# Coloso
@onready var _coloso_full: Sprite2D = get_node_or_null("Esq_Coloso_hueso_FullVida")
@onready var _coloso_baja: Sprite2D = get_node_or_null("Esq_Coloso_hueso_VidaBaja")
@onready var _coloso_muerto: Sprite2D = get_node_or_null("Esq_Coloso_hueso_Muerto")
# Rata
@onready var _rata_full: Sprite2D = get_node_or_null("Rata_FullVida")
@onready var _rata_baja: Sprite2D = get_node_or_null("Rata_VidaBaja")
@onready var _rata_muerto: Sprite2D = get_node_or_null("Rata_Muerto")
# Sanguijuela
@onready var _sang_full: Sprite2D = get_node_or_null("Sanguijuela_fullVida")
@onready var _sang_baja: Sprite2D = get_node_or_null("Sanguijuela_VidaBaja")
@onready var _sang_muerto: Sprite2D = get_node_or_null("Sanguijuela_Muerto")
# Ilusionista
@onready var _ilu_full: Sprite2D = get_node_or_null("Ilucionista_FullVida")
@onready var _ilu_baja: Sprite2D = get_node_or_null("Ilucionista_VidaBaja")
@onready var _ilu_muerto: Sprite2D = get_node_or_null("Ilucionista_Muerto")
# Guardia
@onready var _guard_full: Sprite2D = get_node_or_null("GuardiaEsqueleto_FullVida")
@onready var _guard_baja: Sprite2D = get_node_or_null("GuardiaEsqueleto_VidaBaja")
@onready var _guard_muerto: Sprite2D = get_node_or_null("GuardiaEsqueleto_Muerto")

# Personajes
@onready var _nodo_mago_base: Sprite2D = get_node_or_null("Mago_Base")
@onready var _nodo_esq_base: Sprite2D = get_node_or_null("Esqueleto_Base")
@onready var _nodo_esq_def: Sprite2D = get_node_or_null("Esqueleto_Def")
@onready var _nodo_esq_atk: Sprite2D = get_node_or_null("Esqueleto_Atk")

# HUD
@onready var _lbl_vida_jugador: Label = get_node_or_null("Hud/VidaJugador")
@onready var _lbl_vida_esqueleto: Label = get_node_or_null("Hud/VidaEsqueleto")
@onready var _lbl_mana: Label = get_node_or_null("Hud/Mana")
@onready var _lbl_vida_enemigo: Label = get_node_or_null("Hud/VidaEnemigo")
@onready var _lbl_intencion: Label = get_node_or_null("Hud/Intencion_Enemigo")
@onready var _btn_atk: Button = get_node_or_null("Hud/btn_atk")
@onready var _btn_atk_esp: Button = get_node_or_null("Hud/btn_atk_esp")
@onready var _btn_def: Button = get_node_or_null("Hud/btn_def")
@onready var _btn_invocar: Button = get_node_or_null("Hud/btn_invocar")

# Animaciones invocacion (nombres reales del .tscn)
@onready var _anim_mago_inv: AnimatedSprite2D = get_node_or_null("Mago_Invocando")
@onready var _anim_esq_inv_def: AnimatedSprite2D = get_node_or_null("Esqueleto_Invocacion_Def")
@onready var _anim_esq_inv_atk: AnimatedSprite2D = get_node_or_null("Esqueleto_Invocacion_Atk")
@onready var _anim_esq_inv_base: AnimatedSprite2D = get_node_or_null("Esqueleto_Invocacion_Base")

var _overlay: CenterContainer = null
var _lbl_resultado: Label = null
var _btn_volver: Button = null

# Estado
var _enemigo: Dictionary = {}
var _esqueleto_vivo: bool = false
var _esq_hp := 0
var _esq_hp_max := 0
var _necro_hp := CombateDatos.NECRO_HP
var _mana := 100
var _turno := 1
var _intento := 0
var _cargado := false
var _ult_jug := 0
var _ult_ene := 0
var _dano_recibido := 0.0
var _turnos_sin_atacar := 0
var _esperando := false
var _terminado := false
var _ia: ModeloIA
var _fase_enemigo := "vida"
var _tipo_esq_actual := "base"
var _enemigo_id := ""
var _panel_invocacion: PanelContainer = null


func _ready() -> void:
	_ia = ModeloIA.new()
	_conectar_botones()
	_crear_overlay_resultado()
	var mus := get_node_or_null("Musica")
	if mus and mus is AudioStreamPlayer2D and not mus.playing:
		mus.play()
	_iniciar_batalla()


func _conectar_botones() -> void:
	if _btn_atk != null and not _btn_atk.pressed.is_connected(func(): ejecutar_accion("atacar")):
		_btn_atk.pressed.connect(func(): ejecutar_accion("atacar"))
	if _btn_atk_esp != null:
		_btn_atk_esp.pressed.connect(func(): ejecutar_accion("ataque_especial"))
	if _btn_def != null:
		_btn_def.pressed.connect(func(): ejecutar_accion("defender"))
	if _btn_invocar != null:
		_btn_invocar.pressed.connect(_on_btn_invocar)


func _crear_overlay_resultado() -> void:
	_overlay = CenterContainer.new()
	_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	_overlay.visible = false
	var panel := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("#1d1726")
	sb.set_corner_radius_all(8)
	sb.set_border_width_all(2)
	sb.border_color = Color("#4a3f59")
	panel.add_theme_stylebox_override("panel", sb)
	var vb := VBoxContainer.new()
	_lbl_resultado = Label.new()
	_lbl_resultado.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl_resultado.add_theme_font_size_override("font_size", 22)
	_btn_volver = Button.new()
	_btn_volver.text = "Volver al mapa"
	_btn_volver.pressed.connect(_volver)
	vb.add_child(_lbl_resultado)
	vb.add_child(_btn_volver)
	panel.add_child(vb)
	_overlay.add_child(panel)
	add_child(_overlay)


func _iniciar_batalla() -> void:
	Progreso.asegurar_tipo()
	_tipo_esq_actual = "base"
	_esqueleto_vivo = false
	_necro_hp = Progreso.necro_hp
	_mana = Progreso.mana_max()
	_turno = 1
	_cargado = false
	_ult_jug = 0
	_ult_ene = 0
	_dano_recibido = 0.0
	_turnos_sin_atacar = 0
	_terminado = false
	_esperando = false
	_fase_enemigo = "vida"

	_ocultar_todos_fondos()
	_ocultar_todos_enemigos()
	if _nodo_esq_base: _nodo_esq_base.visible = false
	if _nodo_esq_def: _nodo_esq_def.visible = false
	if _nodo_esq_atk: _nodo_esq_atk.visible = false
	if _anim_mago_inv: _anim_mago_inv.visible = false
	if _anim_esq_inv_base: _anim_esq_inv_base.visible = false
	if _anim_esq_inv_def: _anim_esq_inv_def.visible = false
	if _anim_esq_inv_atk: _anim_esq_inv_atk.visible = false
	if _nodo_mago_base: _nodo_mago_base.visible = true

	var datos = CombateDatos.enemigoAleatorio()
	_enemigo = {
		"datos": datos,
		"hp": int(datos["hp"]),
		"hp_max": int(datos["hp"]),
		"def_bono": 0,
		"ataque_bono": 0,
		"debuff": 0,
		"debuff_turnos": 0,
	}
	_enemigo_id = String(datos.get("id", "bestia"))
	_esq_hp = 0
	_esq_hp_max = 0
	_mostrar_fondo_enemigo()
	_actualizar_fase_enemigo()
	_elegir_intencion()
	_actualizar_ui()


func _ocultar_todos_fondos() -> void:
	if _fondo_ceniza: _fondo_ceniza.visible = false
	if _fondo_guardia_coloso: _fondo_guardia_coloso.visible = false
	if _fondo_ilusionista: _fondo_ilusionista.visible = false
	if _fondo_ratas: _fondo_ratas.visible = false


func _ocultar_todos_enemigos() -> void:
	if _bestia_full: _bestia_full.visible = false
	if _bestia_baja: _bestia_baja.visible = false
	if _bestia_muerto: _bestia_muerto.visible = false
	if _coloso_full: _coloso_full.visible = false
	if _coloso_baja: _coloso_baja.visible = false
	if _coloso_muerto: _coloso_muerto.visible = false
	if _rata_full: _rata_full.visible = false
	if _rata_baja: _rata_baja.visible = false
	if _rata_muerto: _rata_muerto.visible = false
	if _sang_full: _sang_full.visible = false
	if _sang_baja: _sang_baja.visible = false
	if _sang_muerto: _sang_muerto.visible = false
	if _ilu_full: _ilu_full.visible = false
	if _ilu_baja: _ilu_baja.visible = false
	if _ilu_muerto: _ilu_muerto.visible = false
	if _guard_full: _guard_full.visible = false
	if _guard_baja: _guard_baja.visible = false
	if _guard_muerto: _guard_muerto.visible = false


func _mostrar_fondo_enemigo() -> void:
	_ocultar_todos_fondos()
	match _enemigo_id:
		"bestia":
			if _fondo_ceniza: _fondo_ceniza.visible = true
		"guardia", "coloso":
			if _fondo_guardia_coloso: _fondo_guardia_coloso.visible = true
		"ilusionista":
			if _fondo_ilusionista: _fondo_ilusionista.visible = true
		"rata", "sanguijuela":
			if _fondo_ratas: _fondo_ratas.visible = true
		_:
			if _fondo_ceniza: _fondo_ceniza.visible = true


func _actualizar_fase_enemigo() -> void:
	var fase := "vida"
	if int(_enemigo["hp"]) <= 0:
		fase = "muerto"
	elif int(_enemigo["hp"]) * 2 <= int(_enemigo["hp_max"]):
		fase = "vida_baja"
	_fase_enemigo = fase
	_ocultar_todos_enemigos()
	match _enemigo_id:
		"bestia":
			if fase == "muerto" and _bestia_muerto:
				_bestia_muerto.visible = true
			elif fase == "vida_baja" and _bestia_baja:
				_bestia_baja.visible = true
			elif _bestia_full:
				_bestia_full.visible = true
		"coloso":
			if fase == "muerto" and _coloso_muerto:
				_coloso_muerto.visible = true
			elif fase == "vida_baja" and _coloso_baja:
				_coloso_baja.visible = true
			elif _coloso_full:
				_coloso_full.visible = true
		"rata":
			if fase == "muerto" and _rata_muerto:
				_rata_muerto.visible = true
			elif fase == "vida_baja" and _rata_baja:
				_rata_baja.visible = true
			elif _rata_full:
				_rata_full.visible = true
		"sanguijuela":
			if fase == "muerto" and _sang_muerto:
				_sang_muerto.visible = true
			elif fase == "vida_baja" and _sang_baja:
				_sang_baja.visible = true
			elif _sang_full:
				_sang_full.visible = true
		"ilusionista":
			if fase == "muerto" and _ilu_muerto:
				_ilu_muerto.visible = true
			elif fase == "vida_baja" and _ilu_baja:
				_ilu_baja.visible = true
			elif _ilu_full:
				_ilu_full.visible = true
		"guardia":
			if fase == "muerto" and _guard_muerto:
				_guard_muerto.visible = true
			elif fase == "vida_baja" and _guard_baja:
				_guard_baja.visible = true
			elif _guard_full:
				_guard_full.visible = true


func _on_btn_invocar() -> void:
	if _esperando or _terminado:
		return
	if _esqueleto_vivo:
		return
	var coste := Progreso.coste_invocar()
	if _mana < coste:
		return
	var disponibles := _tipos_disponibles()
	if disponibles.is_empty():
		disponibles = ["base"]
	if disponibles.size() == 1:
		_iniciar_invocacion(disponibles[0])
	else:
		_mostrar_selector_invocacion(disponibles)


func _iniciar_invocacion(tipo: String) -> void:
	if _esperando or _terminado or _esqueleto_vivo:
		return
	var coste := Progreso.coste_invocar()
	if _mana < coste:
		return
	_esperando = true
	_set_botones(false)
	_tipo_esq_actual = tipo
	_mana -= coste
	_invocar_con_anim()


func _tipos_disponibles() -> Array[String]:
	var out: Array[String] = []
	for t in ["base", "defensa", "ataque"]:
		if Progreso.esqueletos_desbloqueados.has(t):
			out.append(t)
	if out.is_empty():
		out.append("base")
	return out


func _mostrar_selector_invocacion(opciones: Array[String]) -> void:
	if _panel_invocacion != null:
		_panel_invocacion.queue_free()
	_panel_invocacion = PanelContainer.new()
	var vb := VBoxContainer.new()
	var lbl := Label.new()
	lbl.text = "Elige esqueleto a invocar"
	vb.add_child(lbl)
	for t in opciones:
		var b := Button.new()
		var nombre := "Base"
		if t == "defensa":
			nombre = "Defensa"
		elif t == "ataque":
			nombre = "Ataque"
		b.text = "%s (coste %d)" % [nombre, Progreso.coste_invocar()]
		b.pressed.connect(func():
			if _panel_invocacion != null:
				_panel_invocacion.queue_free()
				_panel_invocacion = null
			_iniciar_invocacion(t)
		)
		vb.add_child(b)
	var btn_cancel := Button.new()
	btn_cancel.text = "Cancelar"
	btn_cancel.pressed.connect(func():
		if _panel_invocacion != null:
			_panel_invocacion.queue_free()
			_panel_invocacion = null
	)
	vb.add_child(btn_cancel)
	_panel_invocacion.add_child(vb)
	_panel_invocacion.set_anchors_preset(Control.PRESET_CENTER)
	add_child(_panel_invocacion)


func _invocar_con_anim() -> void:
	if _nodo_mago_base: _nodo_mago_base.visible = false
	if _anim_mago_inv:
		_anim_mago_inv.visible = true
		_anim_mago_inv.stop()
		if _anim_mago_inv.sprite_frames:
			_anim_mago_inv.sprite_frames.set_animation_loop("default", false)
		_anim_mago_inv.play("default")

	if _anim_esq_inv_base: _anim_esq_inv_base.visible = false
	if _anim_esq_inv_def: _anim_esq_inv_def.visible = false
	if _anim_esq_inv_atk: _anim_esq_inv_atk.visible = false

	if _tipo_esq_actual == "defensa":
		if _anim_esq_inv_def:
			_anim_esq_inv_def.visible = true
			_anim_esq_inv_def.stop()
			if _anim_esq_inv_def.sprite_frames:
				_anim_esq_inv_def.sprite_frames.set_animation_loop("default", false)
			_anim_esq_inv_def.play("default")
	elif _tipo_esq_actual == "ataque":
		if _anim_esq_inv_atk:
			_anim_esq_inv_atk.visible = true
			_anim_esq_inv_atk.stop()
			if _anim_esq_inv_atk.sprite_frames:
				_anim_esq_inv_atk.sprite_frames.set_animation_loop("default", false)
			_anim_esq_inv_atk.play("default")
	else:
		if _anim_esq_inv_base:
			_anim_esq_inv_base.visible = true
			_anim_esq_inv_base.stop()
			if _anim_esq_inv_base.sprite_frames:
				_anim_esq_inv_base.sprite_frames.set_animation_loop("default", false)
			_anim_esq_inv_base.play("default")

	await get_tree().create_timer(1.2).timeout
	if _anim_mago_inv: _anim_mago_inv.visible = false
	if _anim_esq_inv_base: _anim_esq_inv_base.visible = false
	if _anim_esq_inv_def: _anim_esq_inv_def.visible = false
	if _anim_esq_inv_atk: _anim_esq_inv_atk.visible = false
	if _nodo_mago_base: _nodo_mago_base.visible = true
	_esq_hp_max = Progreso.hp_max_esqueleto()
	_esq_hp = _esq_hp_max
	_esqueleto_vivo = true
	_mostrar_esqueleto_activo()
	_actualizar_ui()
	_esperando = false
	_set_botones(true)


func _mostrar_esqueleto_activo() -> void:
	if _nodo_esq_base: _nodo_esq_base.visible = false
	if _nodo_esq_def: _nodo_esq_def.visible = false
	if _nodo_esq_atk: _nodo_esq_atk.visible = false
	if not _esqueleto_vivo:
		return
	if _tipo_esq_actual == "defensa":
		if _nodo_esq_def: _nodo_esq_def.visible = true
	elif _tipo_esq_actual == "ataque":
		if _nodo_esq_atk: _nodo_esq_atk.visible = true
	else:
		if _nodo_esq_base: _nodo_esq_base.visible = true


func _acciones_permitidas() -> Array:
	var permitidas: Array = []
	if not _esqueleto_vivo:
		for a in [0, 1, 2]:
			if a in _enemigo["datos"]["acciones"]:
				permitidas.append(a)
		return permitidas
	for a in _enemigo["datos"]["acciones"]:
		if int(a) == 6 and _cargado:
			continue
		permitidas.append(int(a))
	return permitidas


func _observacion() -> Array:
	var sk_hp_ratio := 1.0 if _esqueleto_vivo else 0.0
	var sk_def := float(Progreso.defensa_esqueleto()) if _esqueleto_vivo else 0.0
	var datos = _enemigo["datos"]
	return [
		float(_enemigo["hp"]) / maxf(1.0, float(_enemigo["hp_max"])),
		mini(1.0, float(datos["ataque"]) / 20.0),
		mini(1.0, float(datos["defensa"]) / 15.0),
		sk_hp_ratio,
		mini(1.0, sk_def / 15.0),
		1.0 if _esqueleto_vivo else 0.0,
		float(_necro_hp) / 50.0,
		mini(1.0, float(_mana) / 100.0),
		mini(1.0, float(_turno) / 15.0),
		float(_ult_jug) / 6.0,
		float(_ult_ene) / 6.0,
		mini(1.0, _dano_recibido / 100.0),
		1.0 if bool(datos.get("ilusionista", false)) else 0.0,
		0.0 if _esqueleto_vivo else 1.0,
	]


func _elegir_intencion() -> void:
	var permitidas := _acciones_permitidas()
	_intento = _ia.predecir(_observacion(), permitidas)
	if not permitidas.has(_intento):
		_intento = int(permitidas[0])
	if _turnos_sin_atacar >= 3 and 0 in permitidas:
		_intento = 0


func ejecutar_accion(tipo: String) -> bool:
	if _esperando or _terminado:
		return false
	if tipo == "invocar":
		return false
	if not _esqueleto_vivo:
		return false
	if tipo == "ataque_especial":
		var coste_esp := 15
		if _mana < coste_esp:
			return false
	_resolver_turno(tipo)
	return true


func _resolver_turno(tipo: String) -> void:
	_esperando = true
	_set_botones(false)

	match tipo:
		"atacar":
			var dmg := _calcular_danio_esqueleto(1.0, false)
			_danar_enemigo(dmg)
			_ult_jug = 0
		"ataque_especial":
			var coste_esp := 15
			_mana -= coste_esp
			var dmg2 := _calcular_danio_esqueleto(1.8, false)
			_danar_enemigo(dmg2)
			_ult_jug = 2
		"defender":
			_ult_jug = 1

	_actualizar_ui()
	await get_tree().create_timer(TIEMPO).timeout
	_actualizar_fase_enemigo()
	if int(_enemigo["hp"]) <= 0:
		_victoria()
		return

	var accion := _intento
	if bool(_enemigo["datos"].get("ilusionista", false)) and randf() < 0.35:
		var otras: Array = []
		for a in _acciones_permitidas():
			if int(a) != accion:
				otras.append(a)
		if not otras.is_empty():
			accion = int(otras[randi() % otras.size()])
	_resolver_enemigo(accion)
	_actualizar_ui()
	await get_tree().create_timer(TIEMPO).timeout

	_turno += 1
	_mana = mini(Progreso.mana_max(), _mana + Progreso.mana_por_turno())
	if Progreso.vida_por_turno() > 0:
		_necro_hp = mini(CombateDatos.NECRO_HP, _necro_hp + Progreso.vida_por_turno())
	Progreso.necro_hp = _necro_hp
	_tick_efectos_simples()
	_actualizar_ui()

	if _necro_hp <= 0:
		_derrota()
		return
	_elegir_intencion()
	_actualizar_ui()
	_esperando = false
	_set_botones(true)
	turno_terminado.emit()


func _tick_efectos_simples() -> void:
	if int(_enemigo["debuff_turnos"]) > 0:
		_enemigo["debuff_turnos"] -= 1
		if int(_enemigo["debuff_turnos"]) == 0:
			_enemigo["debuff"] = 0
	if _turno > 12:
		_enemigo["ataque_bono"] = int(_enemigo["ataque_bono"]) + 1


func _calcular_danio_esqueleto(mult: float, ignora: bool) -> int:
	# Daño fijo por tipo de esqueleto
	var base := 8
	if _tipo_esq_actual == "ataque":
		base = 12
	elif _tipo_esq_actual == "defensa":
		base = 6
	var def_e := int(_enemigo["datos"]["defensa"]) + int(_enemigo["def_bono"])
	var dmg := int(round(float(base) * mult))
	if not ignora:
		dmg = maxi(1, dmg - int(round(float(def_e) * 0.4)))
	else:
		dmg = maxi(1, dmg)
	return maxi(1, dmg)


func _danar_enemigo(d: int) -> void:
	_enemigo["hp"] = maxi(0, int(_enemigo["hp"]) - d)


func _resolver_enemigo(accion: int) -> void:
	_enemigo["def_bono"] = 0
	match accion:
		0, 1, 2:
			var mult := 1.0 if accion == 0 else (1.6 if accion == 1 else 0.7)
			var golpes := 2 if accion == 2 else 1
			for i in range(golpes):
				_golpe_enemigo_simple(mult)
			_cargado = false
		3:
			_enemigo["def_bono"] = 8
		4:
			var d := _golpe_enemigo_simple(0.9)
			var curado := maxi(1, int(round(float(d) / 2.0)))
			_enemigo["hp"] = mini(int(_enemigo["hp_max"]), int(_enemigo["hp"]) + curado)
		5:
			_enemigo["ataque_bono"] = int(_enemigo["ataque_bono"]) + 3
		6:
			_cargado = true
	_ult_ene = accion
	if accion in [0, 1, 2, 4]:
		_turnos_sin_atacar = 0
	else:
		_turnos_sin_atacar += 1


func _golpe_enemigo_simple(mult: float) -> int:
	var atk := maxi(1, int(_enemigo["datos"]["ataque"]) + int(_enemigo["ataque_bono"]) - int(_enemigo["debuff"]))
	if _cargado:
		mult *= 2.0
	var d := 0
	if _esqueleto_vivo:
		var def_s := 2
		if _tipo_esq_actual == "defensa":
			def_s = 5
		elif _tipo_esq_actual == "ataque":
			def_s = 1
		d = maxi(1, int(round(float(atk) * mult * 0.9 - float(def_s))))
		_esq_hp = maxi(0, _esq_hp - d)
		if _esq_hp <= 0:
			_esqueleto_vivo = false
			if _nodo_esq_base: _nodo_esq_base.visible = false
			if _nodo_esq_def: _nodo_esq_def.visible = false
			if _nodo_esq_atk: _nodo_esq_atk.visible = false
	else:
		d = maxi(1, int(round(float(atk) * mult * 0.9)))
		_necro_hp -= d
		_dano_recibido += float(d)
		Progreso.necro_hp = _necro_hp
	return d


func _victoria() -> void:
	_terminado = true
	_esperando = false
	_set_botones(false)
	var recompensa := Progreso.ganar_batalla(_turno)
	_mostrar_resultado("VICTORIA\n\n+%d monedas\nNivel esqueleto: %d" % [recompensa, Progreso.nivel])
	batalla_terminada.emit("victoria")


func _derrota() -> void:
	_terminado = true
	_esperando = false
	_set_botones(false)
	_necro_hp = 0
	Progreso.necro_hp = 0
	Progreso.perder_batalla()
	_mostrar_resultado("GAME OVER\n\nEl nigromago ha caido.\nEl paquete no llego.")
	batalla_terminada.emit("derrota")


func _mostrar_resultado(texto: String) -> void:
	if _lbl_resultado:
		_lbl_resultado.text = texto
	if _btn_volver:
		_btn_volver.text = "Volver al mapa" if Progreso.necro_hp > 0 else "Volver al menu"
	if _overlay:
		_overlay.visible = true


func _volver() -> void:
	if Progreso.necro_hp <= 0:
		Progreso.nueva_partida()
		get_tree().change_scene_to_file("res://Escenas/menu_principal.tscn")
	else:
		get_tree().change_scene_to_file("res://Escenas/mapa.tscn")


func _actualizar_ui() -> void:
	if _lbl_vida_jugador: _lbl_vida_jugador.text = "Vida: %d/%d" % [_necro_hp, CombateDatos.NECRO_HP]
	if _lbl_mana: _lbl_mana.text = "Mana: %d/%d" % [_mana, Progreso.mana_max()]
	if _lbl_vida_enemigo: _lbl_vida_enemigo.text = "Vida: %d/%d" % [int(_enemigo["hp"]), int(_enemigo["hp_max"])]
	var txt_int := "Intencion: " + _describir_intento(_intento)
	if _esqueleto_vivo:
		var d_atk := _calcular_danio_esqueleto(1.0, false)
		var d_esp := _calcular_danio_esqueleto(1.8, false)
		var def_s := Progreso.defensa_esqueleto()
		txt_int += "\nTu atk: ~%d | Esp: ~%d | Def: +%d" % [d_atk, d_esp, def_s]
	if _lbl_intencion: _lbl_intencion.text = txt_int
	if _lbl_vida_esqueleto:
		if _esqueleto_vivo:
			_lbl_vida_esqueleto.text = "Esq (%s): %d/%d" % [_tipo_esq_actual, _esq_hp, _esq_hp_max]
		else:
			_lbl_vida_esqueleto.text = "Esq: -"
	_set_botones(not _esperando and not _terminado)


func _dano_enemigo_accion(accion: int) -> String:
	var atk := maxi(1, int(_enemigo["datos"]["ataque"]) + int(_enemigo["ataque_bono"]) - int(_enemigo["debuff"]))
	var mults: Array[float] = []
	match accion:
		0:
			mults = [1.0]
		1:
			mults = [1.6]
		2:
			mults = [0.7, 0.7]
		4:
			mults = [0.9]
		_:
			return ""
	var partes: Array[String] = []
	for m in mults:
		var d := 0
		if _esqueleto_vivo:
			var def_s := Progreso.defensa_esqueleto()
			d = maxi(2, int(round(float(atk) * m * 1.5 - float(def_s) * 0.6)))
		else:
			d = maxi(2, int(round(float(atk) * m * 1.5)))
		partes.append(str(d))
	if partes.size() == 1:
		return " (~%s dmg)" % partes[0]
	return " (~%s+%s dmg)" % [partes[0], partes[1]]


func _describir_intento(accion: int) -> String:
	var base := "..."
	match accion:
		0:
			base = "Atacar"
		1:
			base = "Golpe fuerte"
		2:
			base = "Doble ataque"
		3:
			base = "Defender"
		4:
			base = "Drenar"
		5:
			base = "Enfurecer"
		6:
			base = "Cargar"
		_:
			base = "..."
	if accion in [0, 1, 2, 4]:
		base += _dano_enemigo_accion(accion)
	return base


func _set_botones(activos: bool) -> void:
	if _btn_atk == null:
		return
	_btn_atk.disabled = not activos or not _esqueleto_vivo
	if _btn_def: _btn_def.disabled = not activos or not _esqueleto_vivo
	if _btn_atk_esp: _btn_atk_esp.disabled = not activos or not _esqueleto_vivo or _mana < 15
	if _btn_invocar: _btn_invocar.disabled = not activos or _esqueleto_vivo or _mana < Progreso.coste_invocar()
