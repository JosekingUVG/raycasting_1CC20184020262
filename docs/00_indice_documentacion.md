# Índice de documentación del proyecto

Este conjunto de documentos complementa la documentación ya existente del proyecto y está pensado para entender el flujo completo del juego: mapa, jugador, raycasting, render y lógica de actualización.

## Documentación base ya existente

- [Arquitectura_final.md](Arquitectura_final.md): explica la arquitectura modular propuesta del juego y cómo se organiza el código.
- [nomenclatura.md](nomenclatura.md): describe los tipos de celda, su semántica y la interpretación del mapa.
- [map_example.md](map_example.md): muestra un ejemplo visual de un mapa y explica qué representan los símbolos del nivel.
- [logica_jugador_y_movimiento.md](logica_jugador_y_movimiento.md): describe cómo se crea el jugador, qué campos contiene y cómo se mueve en el mundo.
- [logica_raycast_y_distancias.md](logica_raycast_y_distancias.md): explica el algoritmo de raycasting, la detección de colisiones y el cálculo de distancias.
- [logica_render_y_mapa.md](logica_render_y_mapa.md): explica cómo se construye el mapa, cómo se dibuja la vista 2D y cómo se proyecta la escena 3D.
- [logica_sprites_y_animaciones.md](logica_sprites_y_animaciones.md): explica la carga, colocación, proyección, oclusión y animación temporal de los sprites.

## Archivos fuente clave relacionados

- [../src/app/game.zig](../src/app/game.zig): composición principal del juego.
- [../src/app/game_state.zig](../src/app/game_state.zig): estado del juego y del jugador.
- [../src/config/game_config.zig](../src/config/game_config.zig): valores globales del juego.
- [../src/core/player/player.zig](../src/core/player/player.zig): definición del jugador.
- [../src/core/player/movement_system.zig](../src/core/player/movement_system.zig): movimiento y colisiones.
- [../src/core/raycast/raycaster.zig](../src/core/raycast/raycaster.zig): algoritmo de trazado de rayos.
- [../src/render/first_person_renderer.zig](../src/render/first_person_renderer.zig): proyección 3D de la escena.
- [../src/resources/level_parser.zig](../src/resources/level_parser.zig): parseo del mapa desde texto.

## Cómo leer esta documentación

1. Revisa primero [nomenclatura.md](nomenclatura.md) y [map_example.md](map_example.md) para entender el mapa.
2. Luego sigue [logica_jugador_y_movimiento.md](logica_jugador_y_movimiento.md) para entender el estado del jugador.
3. Después lee [logica_raycast_y_distancias.md](logica_raycast_y_distancias.md) para comprender la geometría del raycasting.
4. Luego revisa [logica_sprites_y_animaciones.md](logica_sprites_y_animaciones.md) para entender los objetos 2D, sus animaciones y su oclusión.
5. Por último, revisa [logica_render_y_mapa.md](logica_render_y_mapa.md) para entender la proyección visual final.

La intención es que la documentación avance desde el “qué es el mapa” hasta el “cómo se pinta la escena” sin perder la lógica matemáticamente responsable que hace funcionar el motor.
