extends RefCounted
class_name CombateDatos

# ============================================================
#  DATOS DEL COMBATE
#  Todo lo ajustable (enemigos, esqueletos, habilidades, economía)
#  vive aquí. No hay .tres ni UID que se rompan al exportar.
# ============================================================

# ---------- ACCIONES DEL ENEMIGO (IDs usados por la IA) ----------
# El ID es importante: el modelo de IA devuelve uno de estos números.
const ACCIONES := {
	0: {"id": "ataque",       "nombre": "Atacar",        "categoria": "ataque"},
	1: {"id": "golpe_fuerte", "nombre": "Golpe fuerte",  "categoria": "ataque"},
	2: {"id": "doble_ataque", "nombre": "Doble ataque",  "categoria": "ataque"},
	3: {"id": "defender",     "nombre": "Defender",      "categoria": "defensa"},
	4: {"id": "drenar",       "nombre": "Drenar vida",   "categoria": "ataque"},
	5: {"id": "buff",         "nombre": "Enfurecerse",   "categoria": "buff"},
	6: {"id": "cargar",       "nombre": "Cargar",        "categoria": "carga"},
}
const NUM_ACCIONES := 7

# ---------- BANCO DE ENEMIGOS ----------
# "peso" controla qué veces sale cada uno (selección aleatoria ponderada).
const ENEMIGOS := [
	{
		"id": "rata", "nombre": "Rata necrófaga",
		"hp": 30, "ataque": 6, "defensa": 1, "peso": 30, "color": "#7d6a4f",
		"acciones": [0, 1, 2, 4],
		"aviso": "Sus intenciones son honestas. Muerde rápido y se alimenta.",
	},
	{
		"id": "guardia", "nombre": "Guardia esquelético",
		"hp": 50, "ataque": 8, "defensa": 6, "peso": 22, "color": "#9aa3ad",
		"acciones": [0, 1, 3, 5],
		"aviso": "Se protege bien. Golpear sin romper su defensa es inútil.",
	},
	{
		"id": "ilusionista", "nombre": "Ilusionista",
		"hp": 40, "ataque": 7, "defensa": 2, "peso": 14, "color": "#a066c8",
		"acciones": [0, 1, 2, 3, 4, 5, 6], "ilusionista": true,
		"aviso": "Miente: lo que anuncia puede no ser lo que hace (35%).",
	},
	{
		"id": "bestia", "nombre": "Bestia de ceniza",
		"hp": 45, "ataque": 12, "defensa": 2, "peso": 16, "color": "#d0653a",
		"acciones": [0, 1, 2, 6],
		"aviso": "Carga un turno y suelta un golpe devastador. Defiende cuando ves 'Cargando'.",
		"fase_vida_sprite": "res://Enemigos/BestiaDeCeniza_FullVida.png",
		"fase_vida_baja_sprite": "res://Enemigos/BestiaDeCeniza_VidaBaja.png",
		"fase_muerto_sprite": "res://Enemigos/BestiaDeCeniza_Muerto.png",
	},
	{
		"id": "sanguijuela", "nombre": "Sanguijuela",
		"hp": 35, "ataque": 5, "defensa": 3, "peso": 16, "color": "#a83a4a",
		"acciones": [0, 2, 4, 3],
		"aviso": "Drena vida para curarse. Córtala rápido o se hará eterna.",
	},
	{
		"id": "coloso", "nombre": "Coloso de hueso",
		"hp": 70, "ataque": 14, "defensa": 5, "peso": 12, "color": "#c9b98a",
		"acciones": [0, 1, 3, 5, 6],
		"aviso": "Lento y brutal. Crece con cada turno; no lo dejes vivir mucho.",
	},
]

# ---------- TIPOS DE ESQUELETO (3, se eligen al azar cada partida) ----------
# Los efectos de las habilidades se interpretan en batalla.gd -> _usar_habilidad().
const TIPOS := {
	"base": {
		"nombre": "Esqueleto base", "color": "#d8d8c8",
		"hp": 60, "ataque": 10, "defensa": 3, "coste_invocar": 20,
		"descripcion": "Equilibrado. Aguanta, golpea y se defiende.",
		"habilidades": [
			{"id": "golpe_oseo", "nombre": "Golpe óseo", "coste": 8, "efecto": "danio", "mult": 1.5, "desc": "Golpe fuerte (x1.5)."},
			{"id": "postura", "nombre": "Postura ósea", "coste": 8, "efecto": "defensa", "valor": 6, "duracion": 2, "desc": "+6 defensa durante 2 turnos."},
			{"id": "ultratumba", "nombre": "Voz de ultratumba", "coste": 10, "efecto": "debuff", "valor": 3, "duracion": 2, "desc": "El enemigo pierde 3 de ataque por 2 turnos."},
			{"id": "robo_vida", "nombre": "Mano temblorosa", "coste": 12, "efecto": "drenar", "mult": 1.2, "desc": "Daño x1.2 y cura 4 al necromago."},
			{"id": "tormenta", "nombre": "Tormenta de huesos", "coste": 18, "efecto": "danio", "mult": 2.0, "ignora_def": true, "desc": "Daño x2 que ignora la defensa."},
		],
	},
	"defensa": {
		"nombre": "Esqueleto de defensa", "color": "#7fbf9a",
		"hp": 100, "ataque": 6, "defensa": 8, "coste_invocar": 30,
		"descripcion": "Muy resistente. Cura, escudos y contraataques.",
		"habilidades": [
			{"id": "barrera", "nombre": "Barrera ósea", "coste": 8, "efecto": "defensa", "valor": 8, "duracion": 2, "desc": "+8 defensa durante 2 turnos."},
			{"id": "regenerar", "nombre": "Regeneración", "coste": 12, "efecto": "cura", "valor": 18, "desc": "Cura 18 de vida al esqueleto."},
			{"id": "sacrificio", "nombre": "Sacrificio", "coste": 10, "efecto": "cura_necro", "valor": 12, "sangre": 6, "desc": "Cura 12 al necromago; pierdes 6 de vida."},
			{"id": "muro", "nombre": "Muro de calaveras", "coste": 14, "efecto": "defensa_todos", "valor": 5, "duracion": 2, "desc": "+5 defensa a TODOS los esqueletos por 2 turnos."},
			{"id": "respuesta", "nombre": "Huesos vengativos", "coste": 16, "efecto": "respuesta", "valor": 12, "desc": "Bloquea 12 del próximo golpe y lo devuelve."},
		],
	},
	"ataque": {
		"nombre": "Esqueleto de ataque", "color": "#e07a5f",
		"hp": 40, "ataque": 18, "defensa": 0, "coste_invocar": 40,
		"descripcion": "Cristalino: poquísima vida, muchísimo daño.",
		"habilidades": [
			{"id": "garras", "nombre": "Garras afiladas", "coste": 8, "efecto": "danio", "mult": 1.6, "desc": "Daño x1.6."},
			{"id": "puñalada", "nombre": "Doble puñalada", "coste": 12, "efecto": "danio", "mult": 0.9, "golpes": 2, "desc": "2 golpes de x0.9."},
			{"id": "furia", "nombre": "Furia", "coste": 10, "efecto": "buff", "valor": 5, "duracion": 3, "desc": "+5 de ataque durante 3 turnos."},
			{"id": "sangre", "nombre": "Sangre y hueso", "coste": 14, "efecto": "danio", "mult": 1.8, "sangre": 5, "desc": "Daño x1.8; pierdes 5 de vida."},
			{"id": "ejecutar", "nombre": "Ejecución", "coste": 18, "efecto": "ejecutar", "mult": 1.3, "mult_umbral": 2.5, "umbral": 0.3, "desc": "x2.5 si el enemigo está al 30% o menos."},
		],
	},
}

# ---------- NECROMAGO Y ECONOMÍA ----------
const NECRO_HP := 50
const MANA_MAX := 100
const MANA_POR_TURNO := 12
const MANA_RESERVA := 8          # al invocar debe quedar maná para actuar 1 turno
const INVOCACIONES_POR_BATALLA := 3
const HABILIDADES_INICIALES := 2 # el resto se desbloquean al ganar combates

const RECOMPENSA_BASE := 20
const RECOMPENSA_EXTRA := 15     # 20..35 monedas
const BONO_VICTORIA_RAPIDA := 10 # se resta el número de turnos

# Objetos de la tienda (la escena tienda.tscn aún no existe; aquí ya están definidos).
const TIENDA := [
	{"id": "pocion", "nombre": "Poción de vida", "coste": 15, "mejora": "hp", "valor": 30, "desc": "+30 vida para el necromago."},
	{"id": "filo", "nombre": "Afilador", "coste": 40, "mejora": "danio", "valor": 2, "desc": "+2 de ataque para tus esqueletos."},
	{"id": "hueso", "nombre": "Hueso denso", "coste": 40, "mejora": "vida", "valor": 15, "desc": "+15 de vida máxima para tus esqueletos."},
	{"id": "cristal", "nombre": "Cristal de maná", "coste": 40, "mejora": "mana", "valor": 20, "desc": "+20 de maná máximo."},
	{"id": "reliquia", "nombre": "Reliquia", "coste": 50, "mejora": "regen", "valor": 1, "desc": "+1 vida y +4 maná por turno."},
]


# ---------- UTILIDADES ----------
static func tipoAleatorio() -> String:
	var claves := TIPOS.keys()
	return claves[randi() % claves.size()]


static func enemigoAleatorio() -> Dictionary:
	var total := 0
	for e in ENEMIGOS:
		total += int(e["peso"])
	var tirada := randi() % maxi(1, total)
	for e in ENEMIGOS:
		tirada -= int(e["peso"])
		if tirada < 0:
			return e
	return ENEMIGOS[0]


static func colorDe(hex: String) -> Color:
	return Color.html(hex)
