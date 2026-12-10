extends RefCounted
class_name ModeloIA

# ============================================================
#  RED NEURONAL ENTRENADA (inferencia)
#  Los pesos se generan con IA/entrenar_ia.py (numpy puro).
#  Aquí solo se hace el forward pass: ReLU -> ReLU -> lineal + softmax.
#  Cero dependencias extra: funciona en cualquier exportación.
# ============================================================

const RUTA_PESOS := "res://IA/pesos_enemigo.json"

var _capas: Array = []            # [{"W": [[f...]], "b": [f...], "act": "relu"|"lineal"}]
var _ruta := RUTA_PESOS
var _cargado := false

# 0 = siempre argmax (determinista), >0 = muestreo con temperatura (más variado)
var temperatura := 0.35


func _init(ruta: String = RUTA_PESOS) -> void:
	_ruta = ruta
	cargar(_ruta)


func esta_cargado() -> bool:
	return _cargado


func cargar(ruta: String) -> bool:
	_ruta = ruta
	_capas.clear()
	_cargado = false
	if not FileAccess.file_exists(_ruta):
		push_warning("No encontré los pesos de la IA: " + _ruta)
		return false
	var archivo := FileAccess.open(_ruta, FileAccess.READ)
	if archivo == null:
		push_warning("No pude abrir los pesos de la IA: " + _ruta)
		return false
	var texto := archivo.get_as_text()
	archivo.close()

	var datos = JSON.parse_string(texto)
	if typeof(datos) != TYPE_DICTIONARY:
		push_warning("Los pesos de la IA no son un JSON válido.")
		return false
	var capas = datos.get("capas", [])
	if typeof(capas) != TYPE_ARRAY or capas.is_empty():
		push_warning("El JSON de la IA no tiene capas.")
		return false
	_capas = capas
	_cargado = true
	return true


# devuelve el ID de la acción elegida (0..NUM_ACCIONES-1)
func predecir(observacion: Array, permitidas: Array) -> int:
	if permitidas.is_empty():
		return 0
	if not _cargado:
		return int(permitidas[randi() % permitidas.size()])

	var logits := _forward(observacion)
	if logits.size() <= CombateDatos.NUM_ACCIONES:
		return int(permitidas[randi() % permitidas.size()])

	# Enmascarado de acciones: las prohibidas reciben -inf (probabilidad 0).
	var mascara := []
	for i in range(CombateDatos.NUM_ACCIONES):
		mascara.append(float(i in permitidas))
	var maxima := -1000000.0
	for i in range(CombateDatos.NUM_ACCIONES):
		if mascara[i] > 0.5:
			maxima = maxf(maxima, float(logits[i]))

	var pesos := []
	var total := 0.0
	for i in range(CombateDatos.NUM_ACCIONES):
		if mascara[i] <= 0.5:
			pesos.append(0.0)
			continue
		var p := exp(clampf(float(logits[i]) - maxima, -40.0, 0.0) / maxf(0.01, temperatura))
		pesos.append(p)
		total += p

	if total <= 0.0:
		return int(permitidas[0])
	if temperatura <= 0.0:
		var mejor := int(permitidas[0])
		var mejor_p := -1.0
		for i in range(CombateDatos.NUM_ACCIONES):
			if pesos[i] > mejor_p:
				mejor_p = pesos[i]
				mejor = i
		return mejor

	var tirada := randf() * total
	var acumulado := 0.0
	for i in range(CombateDatos.NUM_ACCIONES):
		acumulado += pesos[i]
		if tirada <= acumulado:
			return i
	return int(permitidas[permitidas.size() - 1])


func _forward(x: Array) -> Array:
	var actual := x.duplicate()
	for capa in _capas:
		var w: Array = capa.get("W", [])
		var b: Array = capa.get("b", [])
		var lineal = bool(capa.get("act", "relu") == "lineal")
		var salida: Array = []
		for j in range(b.size()):
			var fila: Array = w[j] if j < w.size() else []
			var valor := float(b[j])
			for i in range(mini(fila.size(), actual.size())):
				valor += float(fila[i]) * float(actual[i])
			salida.append(valor if lineal else maxf(0.0, valor))
		actual = salida
	return actual
