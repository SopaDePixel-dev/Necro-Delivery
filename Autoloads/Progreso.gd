extends Node

# ============================================================
#  PROGRESO DE LA PARTIDA (autoload "Progreso")
#  Guarda el estado de la corrida rogue-like entre escenas.
#  NO lleva class_name: el autoload ya crea el global "Progreso".
# ============================================================

# ---------- GUARDADO ----------
const RUTA_GUARDADO := "user://necrodelivery_partida.json"
const CLAVE_MAPA := "necro_partida"   # la misma que usa Escenas/mapa.gd

# Estado persistente de la partida
var dinero := 0
var tipo_esqueleto := ""          # tipo actual seleccionado
var tipo_desbloqueado := false
var esqueletos_desbloqueados: Array[String] = ["base"]
var nivel := 1
var batallas_ganadas := 0
var necro_hp := CombateDatos.NECRO_HP
var mejoras := {"danio": 0, "vida": 0, "mana": 0, "regen": 0, "defensa": 0}


func _ready() -> void:
	nueva_partida()


# ---------- PARTIDA ----------
func nueva_partida() -> void:
	dinero = 0
	tipo_esqueleto = "base"
	tipo_desbloqueado = true
	esqueletos_desbloqueados = ["base"]
	nivel = 1
	batallas_ganadas = 0
	necro_hp = CombateDatos.NECRO_HP
	mejoras = {"danio": 0, "vida": 0, "mana": 0, "regen": 0, "defensa": 0}
	print("[Progreso] Nueva partida. Esqueleto: ", tipo_esqueleto)


func asegurar_tipo() -> void:
	if tipo_esqueleto == "" or not CombateDatos.TIPOS.has(tipo_esqueleto):
		tipo_esqueleto = "base"
	if not esqueletos_desbloqueados.has(tipo_esqueleto):
		tipo_esqueleto = "base"
	if not tipo_desbloqueado:
		tipo_desbloqueado = true
	if not esqueletos_desbloqueados.has("base"):
		esqueletos_desbloqueados.append("base")


# ---------- ESTADOS DERIVADOS ----------
func datos_tipo() -> Dictionary:
	return CombateDatos.TIPOS.get(tipo_esqueleto, CombateDatos.TIPOS["base"])


func hp_max_esqueleto() -> int:
	return int(datos_tipo()["hp"]) + (nivel - 1) * 8 + int(mejoras["vida"])


func ataque_esqueleto() -> int:
	return int(datos_tipo()["ataque"]) + (nivel - 1) * 2 + int(mejoras["danio"])


func defensa_esqueleto() -> int:
	return int(datos_tipo()["defensa"]) + (nivel - 1) / 2 + int(mejoras.get("defensa", 0))


func habilidades_desbloqueadas() -> int:
	return mini(5, CombateDatos.HABILIDADES_INICIALES + (nivel - 1))


func mana_max() -> int:
	return CombateDatos.MANA_MAX + int(mejoras["mana"])


func mana_por_turno() -> int:
	return CombateDatos.MANA_POR_TURNO + int(mejoras["regen"]) * 4


func vida_por_turno() -> int:
	return int(mejoras["regen"])


func coste_invocar() -> int:
	return int(datos_tipo()["coste_invocar"])


# ---------- RESULTADOS ----------
func ganar_batalla(turnos: int) -> int:
	var recompensa = CombateDatos.RECOMPENSA_BASE + randi() % (CombateDatos.RECOMPENSA_EXTRA + 1)
	recompensa += maxi(0, CombateDatos.BONO_VICTORIA_RAPIDA - turnos)
	dinero += recompensa
	batallas_ganadas += 1
	nivel += 1
	necro_hp = mini(CombateDatos.NECRO_HP, necro_hp + 10)
	print("[Progreso] Victoria! +", recompensa, " monedas. Nivel esqueleto: ", nivel)
	return recompensa


func perder_batalla() -> void:
	print("[Progreso] Derrota. Game over.")


# ---------- TIENDA ----------
func comprar(objeto: Dictionary) -> bool:
	if int(objeto["coste"]) > dinero:
		return false
	dinero -= int(objeto["coste"])
	var clave = String(objeto["mejora"])
	var valor = int(objeto["valor"])
	if clave == "hp":
		necro_hp = mini(CombateDatos.NECRO_HP, necro_hp + valor)
	elif mejoras.has(clave):
		mejoras[clave] = int(mejoras[clave]) + valor
	else:
		return false
	return true


func abrir_cofre_esqueleto() -> String:
	var candidatos: Array[String] = []
	for k in ["defensa", "ataque"]:
		if not esqueletos_desbloqueados.has(k):
			candidatos.append(k)
	if candidatos.is_empty():
		return "ya_todo"
	var nuevo: String = candidatos[randi() % candidatos.size()]
	esqueletos_desbloqueados.append(nuevo)
	tipo_esqueleto = nuevo
	tipo_desbloqueado = true
	print("[Progreso] Esqueleto desbloqueado: %s" % CombateDatos.TIPOS[nuevo]["nombre"])
	return nuevo


# ============================================================
#  GUARDAR / CARGAR
#  Se guarda tanto el progreso rogue-like como el avance del mapa
#  (semilla, nodo actual, visitados y barreras) en un JSON en user://.
# ============================================================
func hay_partida_guardada() -> bool:
	return FileAccess.file_exists(RUTA_GUARDADO)


func guardar(mapa_estado: Dictionary = {}) -> bool:
	var mapa_serial: Dictionary = {}
	for clave in mapa_estado.keys():
		var valor = mapa_estado[clave]
		if valor is Array:
			var lista: Array = []
			for item in valor:
				# Vector2i no se puede escribir directo en JSON: lo pasamos a [x, y].
				if item is Vector2i:
					lista.append([item.x, item.y])
				else:
					lista.append(item)
			mapa_serial[String(clave)] = lista
		else:
			mapa_serial[String(clave)] = valor

	var datos := {
		"version": 1,
		"progreso": {
			"dinero": dinero,
			"tipo_esqueleto": tipo_esqueleto,
			"tipo_desbloqueado": tipo_desbloqueado,
			"nivel": nivel,
			"batallas_ganadas": batallas_ganadas,
			"necro_hp": necro_hp,
			"mejoras": mejoras.duplicate(true),
		},
		"mapa": mapa_serial,
	}

	var archivo := FileAccess.open(RUTA_GUARDADO, FileAccess.WRITE)
	if archivo == null:
		push_warning("[Progreso] No se pudo crear el archivo de guardado.")
		return false
	archivo.store_string(JSON.stringify(datos, "  "))
	archivo.close()
	print("[Progreso] Partida guardada: ", ProjectSettings.globalize_path(RUTA_GUARDADO))
	return true


# Devuelve los datos cargados (vacío si no hay guardado válido) y restaura
# el autoload + el meta del mapa para que "Cargar" siga donde se guardó.
func cargar() -> Dictionary:
	if not hay_partida_guardada():
		return {}
	var archivo := FileAccess.open(RUTA_GUARDADO, FileAccess.READ)
	if archivo == null:
		return {}
	var texto := archivo.get_as_text()
	archivo.close()

	var datos = JSON.parse_string(texto)
	if typeof(datos) != TYPE_DICTIONARY:
		push_warning("[Progreso] El guardado no es válido; se ignoró.")
		return {}

	var p = datos.get("progreso", {})
	if typeof(p) == TYPE_DICTIONARY:
		dinero = maxi(0, int(p.get("dinero", dinero)))
		tipo_esqueleto = String(p.get("tipo_esqueleto", tipo_esqueleto))
		if not CombateDatos.TIPOS.has(tipo_esqueleto):
			tipo_esqueleto = "base"
		tipo_desbloqueado = bool(p.get("tipo_desbloqueado", tipo_desbloqueado))
		var ed = p.get("esqueletos_desbloqueados", null)
		if typeof(ed) == TYPE_ARRAY:
			esqueletos_desbloqueados.clear()
			for v in ed:
				var s := String(v)
				if CombateDatos.TIPOS.has(s) and not esqueletos_desbloqueados.has(s):
					esqueletos_desbloqueados.append(s)
		if not esqueletos_desbloqueados.has("base"):
			esqueletos_desbloqueados.insert(0, "base")
		if not esqueletos_desbloqueados.has(tipo_esqueleto):
			tipo_esqueleto = "base"
		nivel = maxi(1, int(p.get("nivel", nivel)))
		batallas_ganadas = maxi(0, int(p.get("batallas_ganadas", batallas_ganadas)))
		necro_hp = clampi(int(p.get("necro_hp", necro_hp)), 1, CombateDatos.NECRO_HP)
		var m = p.get("mejoras", {})
		if typeof(m) == TYPE_DICTIONARY:
			for clave in ["danio", "vida", "mana", "regen", "defensa"]:
				if not mejoras.has(clave):
					mejoras[clave] = 0
				mejoras[clave] = maxi(0, int(m.get(clave, mejoras.get(clave, 0))))

	var mapa = datos.get("mapa", {})
	if typeof(mapa) == TYPE_DICTIONARY and not mapa.is_empty():
		var barreras: Array = []
		for b in mapa.get("barreras", []):
			if b is Array and b.size() >= 2:
				barreras.append(Vector2i(int(b[0]), int(b[1])))
		mapa["barreras"] = barreras
		# JSON convierte los números a float; el mapa espera enteros para seed().
		for clave in ["semilla", "actual"]:
			if mapa.has(clave):
				mapa[clave] = int(mapa[clave])
		if mapa.has("visitados") and mapa["visitados"] is Array:
			var visitados: Array = []
			for v in mapa["visitados"]:
				visitados.append(int(v))
			mapa["visitados"] = visitados
		Engine.set_meta(CLAVE_MAPA, mapa)

	print("[Progreso] Partida cargada (nivel %d, oro %d)." % [nivel, dinero])
	return datos
