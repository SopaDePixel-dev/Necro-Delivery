"""
Entrenamiento de la IA de los enemigos de NecroDelivery.

Es un modelo de APRENDIZAJE POR IMITACION: primero se generan miles de
estados de combate realistas y una politica experta (heuristica Strategica)
los etiqueta con la mejor accion. Despues se entrena una red neuronal MLP
con descenso de gradiente (Adam) para copiar esa politica.

No necesita PyTorch ni TensorFlow: solo numpy. El resultado se exporta a
pesos_enemigo.json, que ModeloIA.gd lee directamente dentro de Godot.

Uso:
    python IA/entrenar_ia.py

El orden de las 14 caracteristicas DEBE coincidir con batalla.gd:_observacion().
El orden de las 7 acciones DEBE coincidir con CombateDatos.ACCIONES.
"""

import json
import os
import numpy as np

RNG = np.random.default_rng(20261124)

# --- Mismo orden que CombateDatos.ACCIONES ---
ACCIONES = ["ataque", "golpe_fuerte", "doble_ataque", "defender",
            "drenar", "buff", "cargar"]
ATAQUE = [0, 1, 2]

ENEMIGOS = [
    dict(id="rata", hp=30, ataque=6, defensa=1, acciones=[0, 1, 2, 4]),
    dict(id="guardia", hp=50, ataque=8, defensa=6, acciones=[0, 1, 3, 5]),
    dict(id="ilusionista", hp=40, ataque=7, defensa=2, acciones=[0, 1, 2, 3, 4, 5, 6]),
    dict(id="bestia", hp=45, ataque=12, defensa=2, acciones=[0, 1, 2, 6]),
    dict(id="sanguijuela", hp=35, ataque=5, defensa=3, acciones=[0, 2, 4, 3]),
    dict(id="coloso", hp=70, ataque=14, defensa=5, acciones=[0, 1, 3, 5, 6]),
]

TIPOS = [
    dict(id="base", hp=60, ataque=10, defensa=3),
    dict(id="defensa", hp=100, ataque=6, defensa=8),
    dict(id="ataque", hp=40, ataque=18, defensa=0),
]


# ------------------------------------------------------------------
# 1) OBSERVACION (14 floats en 0..1) -- identica a la de Godot
# ------------------------------------------------------------------
def observacion(s):
    return np.array([
        s["eh"] / max(1, s["ehmax"]),     # 0  vida enemigo
        min(1.0, s["ea"] / 20.0),          # 1  ataque enemigo
        min(1.0, s["ed"] / 15.0),          # 2  defensa enemigo
        s["sh"] / max(1, s["shmax"]),      # 3  vida esqueleto activo
        min(1.0, s["sd"] / 15.0),          # 4  defensa esqueleto
        s["vivos"] / 3.0,                  # 5  esqueletos vivos
        s["nh"] / 50.0,                    # 6  vida necromago
        s["mana"] / 100.0,                 # 7  mana (se recorta en 100)
        min(1.0, s["turno"] / 15.0),       # 8  turno
        s["ult_jug"] / 6.0,                # 9  ultima accion jugador
        s["ult_ene"] / 6.0,                # 10 ultima accion enemigo
        min(1.0, s["dano_recibido"] / 100.0),  # 11 dano recibido
        1.0 if s["ilusionista"] else 0.0,  # 12 es ilusionista
        1.0 if s["vivos"] == 0 else 0.0,   # 13 sin esqueletos
    ], dtype=np.float32)


# ------------------------------------------------------------------
# 2) POLITICA EXPERTA (profesor que etiqueta los datos)
# ------------------------------------------------------------------
def experto(s):
    a = s["permitidas"]
    if not a:
        return 0

    # Sin esqueletos: el enemigo solo puede atacar.
    if s["vivos"] == 0:
        opciones = [x for x in ATAQUE if x in a]
        if s["eh"] / max(1, s["ehmax"]) < 0.25 and 1 in opciones:
            return 1
        return RNG.choice(opciones) if opciones else a[0]

    ratio_enemigo = s["eh"] / max(1, s["ehmax"])
    ratio_esqueleto = s["sh"] / max(1, s["shmax"])
    ultima_defendio = (s["ult_jug"] == 1)

    # Rematar
    if ratio_enemigo < 0.22 and 1 in a:
        return 1
    if ratio_enemigo < 0.32 and 2 in a and RNG.random() < 0.7:
        return 2

    # El esqueleto esta por caer: drenar para aguantar
    if ratio_esqueleto < 0.3 and 4 in a:
        return 4

    # Defensa alta del rival: ignorar defensa drenando o crear hueco con buff
    if s["ed"] >= 6 and 4 in a:
        return 4
    if s["ed"] >= 6 and 5 in a and RNG.random() < 0.35:
        return 5

    # El jugador se ha defenbido: no golpees un muro, crece
    if ultima_defendio and 5 in a and RNG.random() < 0.6:
        return 5

    # Primeros turnos con vida: cargar un golpe grande
    if s["turno"] <= 2 and 6 in a and ratio_enemigo > 0.55:
        return 6

    # Bestia/Coloso: cargar de vez en cuando para amenazar
    if 6 in a and ratio_enemigo > 0.5 and RNG.random() < 0.18:
        return 6

    # Golpe fuerte si la defensa es baja
    if s["ed"] <= 3 and 1 in a and RNG.random() < 0.35:
        return 1

    # Drenar de vez en cuando para sostenerse
    if 4 in a and s["eh"] < 0.65 and RNG.random() < 0.25:
        return 4

    # Defender muy de vez en cuando (la IA no debe abusar)
    if 3 in a and ratio_enemigo > 0.75 and RNG.random() < 0.12:
        return 3

    if 0 in a:
        return 0
    return int(a[0])


# ------------------------------------------------------------------
# 3) GENERACION DE DATOS
# ------------------------------------------------------------------
def generar_estado():
    enemigo = ENEMIGOS[int(RNG.integers(0, len(ENEMIGOS)))]
    tipo = TIPOS[int(RNG.integers(0, len(TIPOS)))]
    nivel = int(RNG.integers(1, 9))
    shmax = tipo["hp"] + (nivel - 1) * 8
    vivos = int(RNG.integers(0, 4))

    permitidas = list(enemigo["acciones"])
    if vivos == 0:
        permitidas = [x for x in permitidas if x in ATAQUE] or list(ATAQUE)

    return dict(
        eh=float(RNG.uniform(0.03, 1.0) * enemigo["hp"]),
        ehmax=float(enemigo["hp"]),
        ea=float(enemigo["ataque"]),
        ed=float(enemigo["defensa"]),
        sh=float(RNG.uniform(0.02, 1.0) * shmax),
        shmax=float(shmax),
        sd=float(tipo["defensa"] + max(0, (nivel - 1) // 2)),
        vivos=vivos,
        nh=float(RNG.uniform(0.08, 1.0) * 50),
        mana=float(RNG.uniform(0.0, 1.0) * 100),
        turno=int(RNG.integers(1, 16)),
        ult_jug=int(RNG.integers(0, 7)),
        ult_ene=int(RNG.integers(0, 7)),
        dano_recibido=float(RNG.uniform(0, 100)),
        ilusionista=(enemigo["id"] == "ilusionista"),
        permitidas=permitidas,
    )


def generar_dataset(n=30000):
    X, y = [], []
    for _ in range(n):
        s = generar_estado()
        etiqueta = experto(s)
        # 7% de ruido para que el modelo no copie el profesor de memoria
        if RNG.random() < 0.07:
            etiqueta = int(RNG.choice(s["permitidas"]))
        X.append(observacion(s))
        y.append(etiqueta)
    return np.stack(X).astype(np.float32), np.array(y, dtype=np.int64)


# ------------------------------------------------------------------
# 4) RED (14 -> 24 -> 24 -> 7) con Adam
# ------------------------------------------------------------------
class MLP:
    def __init__(self, sizes):
        self.sizes = sizes
        self.W, self.b = [], []
        for i in range(len(sizes) - 1):
            escala = np.sqrt(2.0 / sizes[i])
            self.W.append(RNG.normal(0, escala, (sizes[i + 1], sizes[i])).astype(np.float32))
            self.b.append(np.zeros(sizes[i + 1], dtype=np.float32))
        self.mW = [np.zeros_like(w) for w in self.W]
        self.vW = [np.zeros_like(w) for w in self.W]
        self.mb = [np.zeros_like(b) for b in self.b]
        self.vb = [np.zeros_like(b) for b in self.b]
        self.t = 0

    def forward(self, x):
        activaciones, lineales = [x], []
        a = x
        for i, (w, b) in enumerate(zip(self.W, self.b)):
            z = a @ w.T + b
            lineales.append(z)
            a = np.maximum(0, z) if i < len(self.W) - 1 else z
            activaciones.append(a)
        return activaciones, lineales

    def entrenar(self, X, y,epochs=260, batch=512, lr=0.003):
        n = len(X)
        for ep in range(1, epochs + 1):
            idx = RNG.permutation(n)
            perdida_total = 0.0
            aciertos = 0
            for ini in range(0, n, batch):
                sel = idx[ini:ini + batch]
                xb, yb = X[sel], y[sel]
                acts, zs = self.forward(xb)
                logits = acts[-1]
                logits = logits - logits.max(axis=1, keepdims=True)
                exp = np.exp(logits)
                probs = exp / exp.sum(axis=1, keepdims=True)

                perdida = -np.log(probs[np.arange(len(yb)), yb] + 1e-8).mean()
                perdida_total += perdida * len(yb)
                aciertos += int((probs.argmax(axis=1) == yb).sum())

                # dsoftmax + cross entropy
                grad = probs
                grad[np.arange(len(yb)), yb] -= 1
                grad /= len(yb)

                gW, gb = [None] * len(self.W), [None] * len(self.b)
                delta = grad
                for i in range(len(self.W) - 1, -1, -1):
                    gW[i] = delta.T @ acts[i]
                    gb[i] = delta.sum(axis=0)
                    if i > 0:
                        delta = (delta @ self.W[i]) * (zs[i - 1] > 0)

                self.t += 1
                b1, b2 = 0.9, 0.999
                for i in range(len(self.W)):
                    self.mW[i] = b1 * self.mW[i] + (1 - b1) * gW[i]
                    self.vW[i] = b2 * self.vW[i] + (1 - b2) * (gW[i] ** 2)
                    self.mb[i] = b1 * self.mb[i] + (1 - b1) * gb[i]
                    self.vb[i] = b2 * self.vb[i] + (1 - b2) * (gb[i] ** 2)
                    mh = self.mW[i] / (1 - b1 ** self.t)
                    vh = self.vW[i] / (1 - b2 ** self.t)
                    self.W[i] -= lr * mh / (np.sqrt(vh) + 1e-8)
                    mh = self.mb[i] / (1 - b1 ** self.t)
                    vh = self.vb[i] / (1 - b2 ** self.t)
                    self.b[i] -= lr * mh / (np.sqrt(vh) + 1e-8)

            if ep % 40 == 0 or ep == 1:
                print(f"  epoca {ep:3d} | loss {perdida_total/n:.4f} | accuracy {aciertos/n:.3f}")

    def exportar(self):
        capas = []
        for i, (w, b) in enumerate(zip(self.W, self.b)):
            capas.append(dict(
                W=np.round(w, 6).tolist(),
                b=np.round(b, 6).tolist(),
                act="lineal" if i == len(self.W) - 1 else "relu",
            ))
        return dict(capas=capas, metadata=dict(
            entrada=14, salidas=len(ACCIONES),
            acciones=ACCIONES,
            arquitectura="->".join(str(s) for s in self.sizes),
            metodo="imitation learning (experto heurístico + MLP Adam)",
        ))


def main():
    print("Generando 30000 estados de combate...")
    X, y = generar_dataset()
    print(f"Entrenando MLP {14}->24->24->{len(ACCIONES)} ...")
    modelo = MLP([14, 24, 24, len(ACCIONES)])
    modelo.entrenar(X, y)

    ruta = os.path.join(os.path.dirname(__file__), "pesos_enemigo.json")
    with open(ruta, "w", encoding="utf-8") as f:
        json.dump(modelo.exportar(), f, separators=(",", ":"), ensure_ascii=False)
    print(f"Pesos guardados en {ruta}")

    # Comprobacion rapida de sentido comun
    print("\nPrueba de decisiones:")
    casos = [
        ("sin esqueletos", dict(vivos=0, permitidas=[0, 1, 2], eh=20, ehmax=30)),
        ("enemigo casi muerto", dict(vivos=2, permitidas=[0, 1, 2, 4], eh=4, ehmax=30)),
        ("defensa alta", dict(vivos=2, permitidas=[0, 1, 3, 5], eh=40, ehmax=50, ed=6)),
        ("bestia a full", dict(vivos=1, permitidas=[0, 1, 2, 6], eh=45, ehmax=45)),
    ]
    base = dict(eh=25, ehmax=30, ea=8, ed=2, sh=40, shmax=60, sd=3, vivos=2,
                nh=50, mana=100, turno=4, ult_jug=0, ult_ene=0,
                dano_recibido=10, ilusionista=False, permitidas=[0, 1, 2, 3, 4, 5, 6])
    for nombre, cambios in casos:
        s = dict(base)
        s.update(cambios)
        acts, _ = modelo.forward(observacion(s)[None, :])
        print(f"  {nombre:22s} -> {ACCIONES[int(acts[-1].argmax())]}")


if __name__ == "__main__":
    main()
