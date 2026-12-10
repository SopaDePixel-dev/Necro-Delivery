# IA de los enemigos

Modelo entrenado de verdad (no reglas escritas a mano) para elegir la acción
del enemigo en cada turno de batalla.

## Cómo funciona

1. `entrenar_ia.py` genera 30.000 estados de combate realistas.
2. Una **política experta** heurística los etiqueta (aprendizaje por imitación).
3. Una red **MLP 14 → 24 → 24 → 7** se entrena con Adam + entropía cruzada.
4. Los pesos se exportan a `pesos_enemigo.json`.
5. `ModeloIA.gd` hace el *forward pass* dentro de Godot (ReLU + softmax),
   sin Python ni extensiones en la exportación.

## Entrenar de nuevo

```bash
python IA/entrenar_ia.py
```

Requiere solo `numpy`. Tarda unos segundos y sobrescribe `pesos_enemigo.json`.

## Observación (14 valores normalizados 0..1)

| # | Dato | # | Dato |
|---|------|---|------|
| 0 | Vida enemigo / máxima | 7 | Maná / 100 |
| 1 | Ataque del enemigo | 8 | Turno / 15 |
| 2 | Defensa del enemigo | 9 | Última acción del jugador |
| 3 | Vida del esqueleto activo | 10 | Última acción del enemigo |
| 4 | Defensa del esqueleto | 11 | Daño recibido acumulado |
| 5 | Esqueletos vivos / 3 | 12 | ¿Es ilusionista? |
| 6 | Vida del necromago / 50 | 13 | ¿No quedan esqueletos? |

**Salida:** logits para 7 acciones (atacar, golpe fuerte, doble ataque,
defender, drenar, enfurecerse, cargar).

## Detalles de diseño

- **Intención visible:** la red elige al *inicio* del turno y la UI muestra
  la acción con el daño/defensa exactos antes de que el jugador decida.
- **Action masking:** las acciones prohibidas se enmascaran a probabilidad 0.
  Si mueren los 3 esqueletos, solo quedan disponibles los ataques; el enemigo
  deja de defenderse y de usar habilidades (modo desesperación).
- **Ilusionista:** capa separada sobre el modelo. Con un 35% de probabilidad
  anuncia una acción y ejecuta otra. Es una mecánica del personaje, no un
  error de predicción de la red.
- **Temperatura 0.35:** muestreo softmax para que no siempre salga la misma
  acción. Pon `ModeloIA.temperatura = 0.0` si quieres decisiones fijas.
