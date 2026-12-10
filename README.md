# Necro Delivery

Juego hecho en **Godot 4.7.2** (proyecto Godot 4.x).

## Requisitos

- [Godot Engine 4.7.2](https://godotengine.org/) (o una versión 4.7.x compatible).
- Clonar o descargar este repositorio y abrir la carpeta del proyecto en Godot.

## Cómo ejecutar

1. Abre Godot 4.7.2.
2. **Importar / abrir** el proyecto seleccionando el archivo `project.godot` de esta carpeta.
3. Si el editor lo pide, deja que reimporte los recursos (texturas, audio, videos `.ogv`, etc.).
4. Ejecuta el proyecto (F5) o abre y reproduce `Escenas/menu_principal.tscn`.

## Flujo básico

- **Menú principal:** “Jugar” inicia una partida nueva y reproduce el intro (si los archivos de video están presentes). También existe “Continuar” si hay partida guardada.
- **Mapa:** te mueves entre nodos (batalla, tienda, nodo de vida/bono, cofre/aleatorio, etc.). Usa el menú de pausa con **ESC**.
- **Batalla:** acciones principales (invocar, atacar, defender, ataque especial) con mecánicas de maná y esqueleto invocado.
- **Tienda:** compra de pociones con monedas.
- **Nodo de vida/bono:** elige una recompensa gratuita (una vez por visita).
- **Cofre / nodo aleatorio:** puede desbloquear esqueletos adicionales (defensa/ataque) según progreso.

## Controles (resumen)

- **ESC:** abrir/cerrar menú de pausa (en el mapa).
- Ratón: interacción con botones y nodos en el mapa según la UI.

## Notas

- Los videos de intro/final usan archivos en `Otros/` (por ejemplo `.ogv`). Si faltan, el juego intenta continuar sin bloquearse.
- El guardado/partida usa el sistema del proyecto (autoload `Progreso` y datos en `Datos/`).

## Estructura relevante

- `Escenas/`: escenas principales (menú, mapa, batalla, tienda, etc.)
- `Autoloads/`: lógica global (progreso, etc.)
- `Datos/`, `IA/`: datos y lógica de combate/IA
- `Musica/`, `Fx/`, `Fondos/`, `Otros/`: recursos de audio, video e imágenes
