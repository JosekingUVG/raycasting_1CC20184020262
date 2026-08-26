# Arquitectura de `raycasting_1CC20184020262`

## Alcance del análisis

- Repositorio: <https://github.com/JosekingUVG/raycasting_1CC20184020262.git>
- Commit analizado: `03e3e12a8412769fb7e88bb2d984cfc1db4eb826`
- Fecha del commit: 2026-08-26
- Lenguaje y runtime gráfico: Zig 0.16.0 y Raylib mediante `raylib-zig`
- Tamaño observado: 15 archivos Zig, aproximadamente 2,491 líneas en `src/`, 349 archivos en `assets/` y 369 archivos versionados en total.

Este documento describe primero la arquitectura que existe en el commit indicado y después propone una evolución incremental. La recomendación busca corregir límites y responsabilidades sin convertir un juego pequeño en una implementación innecesariamente ceremoniosa de Clean Architecture.

## Resumen ejecutivo

El proyecto funciona conceptualmente como un monolito pequeño dirigido por un game loop. Tiene una separación inicial reconocible entre mapa, jugador, raycasting, framebuffer, renderizado, configuración y texturas, pero esas fronteras no son consistentes:

- El dominio conoce Raylib: `Player` consulta el teclado directamente.
- El cálculo de rayos conoce presentación: `Raycaster` también dibuja rayos en el minimapa.
- `Renderer` reúne minimapa, jugador, proyección 3D, muestreo de texturas y traducción de apariencias a colores.
- Algunos archivos actúan simultáneamente como catálogo de tipos, modelo, parser y servicio.
- Hay archivos duplicados que solo cambian por mayúsculas y minúsculas; esto rompe la portabilidad del checkout.
- La única prueba real pertenece al scaffold de Zig y no cubre el juego.

La organización de assets sí tiene una base valiosa: agrupa por arena, personaje, enemigo, animación y dirección. La propuesta conserva esa idea y añade un manifiesto por arena para eliminar rutas codificadas en Zig.

La arquitectura recomendada es un **monolito modular por subsistemas** con esta dirección de dependencias:

```text
platform/raylib ─┐
resources/io ────┼──> app ───> gameplay/core
render ──────────┘       └────> configuración
```

`gameplay/core` debe ser Zig puro: no importa Raylib, no lee archivos y no dibuja. `app` coordina un frame. Los adaptadores obtienen entrada, cargan recursos y presentan el estado.

## Arquitectura actual

### Árbol relevante

```text
.
├── assets/
│   ├── arenas/
│   │   └── frozen/
│   │       ├── level/level.txt
│   │       ├── level/sprites.zon
│   │       ├── sprites_no_animated/
│   │       └── walls/
│   ├── enemies_sprites_animated/
│   │   ├── mega_minion/
│   │   ├── mini_pekka/
│   │   └── royal_giant/
│   └── main_characters/
│       ├── ice_wizzard/
│       ├── lava_hound/
│       └── wich/
├── docs/
│   ├── map_example.md
│   └── nomenclatura.md
├── src/
│   ├── main.zig
│   ├── minimapa.zig
│   ├── map.zig
│   ├── Player.zig
│   ├── player.zig
│   ├── Raycaster.zig
│   ├── raycaster.zig
│   ├── Render.zig
│   ├── framebuffer.zig
│   ├── textures.zig
│   ├── colors.zig
│   ├── config.zig
│   ├── bufferReader.zig
│   └── root.zig
├── build.zig
├── build.zig.zon
└── zig-out/bin/raycasting_1CC20184020262
```

### Componentes y responsabilidades observadas

| Archivo | Responsabilidad actual | Dependencias relevantes | Observación |
| --- | --- | --- | --- |
| `main.zig` | Punto de entrada | `minimapa.zig` | Delegación mínima y correcta. |
| `minimapa.zig` | Composition root, carga, ventana, game loop, cambio de vista y render de cada frame | Todos los componentes principales y Raylib | Tiene demasiadas razones para cambiar y el nombre ya no representa la vista 3D que también controla. |
| `map.zig` | Define `CellType`, `Appearance`, `Cell`, `Map`; parsea texto; valida spawn; expone colisión y bloqueo de rayos | `std` | Mezcla tipos, modelo, reglas de navegación y formato de persistencia. |
| `player.zig` | Estado del jugador, entrada de teclado, movimiento y colisiones | `Map`, `Config`, Raylib | Mezcla entidad, control de entrada y sistema de movimiento. |
| `raycaster.zig` | DDA, tipos `HitSide`/`RayHit` y dibujo de rayos del minimapa | `Map`, `Player`, `Framebuffer`, `Config`, `Colors`, Raylib | El algoritmo central depende del adaptador gráfico. |
| `Render.zig` | Mapa 2D, jugador 2D, proyección 3D, textura de columnas, sombreado y mapeo de colores | Casi todos los módulos visuales y de dominio | Es el principal punto de concentración: 514 líneas y múltiples ejes de cambio. |
| `framebuffer.zig` | Imagen/texture Raylib y primitivas de rasterizado | Raylib, `std` | También declara `Vec2` y `Polygon`; `Polygon` no tiene consumidores fuera del archivo. |
| `textures.zig` | Carga y selección de imágenes de paredes | `Appearance`, Raylib | Tiene codificada la arena `frozen` y conoce rutas concretas. |
| `colors.zig` | Paleta global 2D/3D | Raylib | Útil como centralización, pero acoplada a un backend concreto. |
| `config.zig` | Constantes globales y conversiones | `std` | Centraliza números mágicos; no permite configuración por arena o ejecución sin recompilar. |
| `bufferReader.zig` | Lectura completa de un archivo | `std` | Infraestructura genérica con nombre no idiomático para Zig. |
| `root.zig` | Módulo de librería generado por plantilla y prueba de suma | `std` | No expone el juego; genera una falsa sensación de cobertura de tests. |

### Flujo de ejecución actual

```mermaid
flowchart TD
    Main[main.zig] --> Loop[minimapa.run]
    Loop --> Read[bufferReader]
    Read --> Parse[Map.init / parser]
    Loop --> Window[Raylib window/input]
    Loop --> Player[player.update]
    Player --> Map[Map queries]
    Loop --> Rays[Raycaster]
    Rays --> Map
    Rays --> FB[Framebuffer]
    Loop --> Renderer[Renderer]
    Renderer --> Rays
    Renderer --> Map
    Renderer --> Textures[Textures]
    Renderer --> FB
    FB --> Raylib[Raylib]
    Textures --> Raylib
```

Por frame, `minimapa.run` obtiene `delta_time`, consulta el cambio de modo, actualiza al jugador y elige uno de dos caminos:

1. Vista 2D: limpia el framebuffer, dibuja mapa, abanico de rayos y jugador.
2. Vista 3D: limpia el framebuffer, lanza un rayo DDA por columna y dibuja techo, suelo y paredes texturizadas o con color de respaldo.

### Modelo actual

`Map` conserva ancho, alto, un slice de `Cell` y el spawn del jugador. Cada `Cell` combina dos ejes:

- `CellType`: significado y comportamiento, como pared, río, piso o puerta.
- `Appearance`: material o representación, como pared primaria o secundaria.

Esta separación conceptual es buena. Permite que una pared siga comportándose como pared aunque cambie de material. El problema no es que ambos sean enums ni que convivan con structs en el mismo “nivel”; el problema es que `map.zig` es a la vez catálogo de conceptos, almacenamiento del nivel, parser del formato de texto y dueño de varias reglas.

### Assets actuales

La estructura expresa bien dos jerarquías:

- Arena → nivel, paredes y decoración.
- Entidad animada → personaje/enemigo → dirección → frames.

El repositorio contiene, entre otros grupos, 161 imágenes para `lava_hound`, 96 para `wich`, 44 para `ice_wizzard`, 28 sprites animados de enemigos y 20 archivos de la arena congelada. La intención es fácil de descubrir sin leer código.

Conviene conservar esta organización de alto nivel. Los ajustes recomendables son secundarios:

- Normalizar nombres (`ice_wizard`, `witch`) y usar `lower_snake_case`.
- Sustituir nombres de frames como `front_ (1).png` por `front_001.png` para permitir orden natural y automatización.
- Evitar duplicados `.jpg`/`.png` cuando no tengan un propósito documentado.
- Añadir un manifiesto por arena en lugar de codificar rutas en `textures.zig`.

## Hallazgos y riesgos

### 1. Colisiones por mayúsculas/minúsculas — prioridad crítica

Git contiene simultáneamente:

```text
src/Player.zig     src/player.zig
src/Raycaster.zig  src/raycaster.zig
```

En un filesystem insensible a mayúsculas, como el habitual en Windows, ambos pares apuntan al mismo nombre físico. La clonación deja `src/Player.zig` y `src/Raycaster.zig` marcados como modificados aunque el usuario no haya editado nada. También puede compilar una variante distinta según plataforma o herramienta.

La solución es elegir una sola variante, conservar la más reciente —las versiones en minúscula incluyen `Config` y la paleta— y eliminar la otra mediante un rename intermedio que Git pueda registrar. Todo archivo Zig debería usar `lower_snake_case`.

### 2. Fronteras de dependencia débiles — prioridad alta

- `Player` no debería consultar `rl.isKeyDown`; debería recibir una intención de movimiento independiente de Raylib.
- `Raycaster.castRay` es lógica pura, pero el mismo tipo también conoce `Framebuffer`, `Colors` y Raylib para dibujar el minimapa.
- `Renderer` conoce demasiados detalles del dominio y de recursos.
- `Textures` depende directamente del enum del mapa y de una ruta relativa fija.

Como resultado, probar movimiento o DDA obliga a compilar dependencias gráficas, y cambiar la forma de presentar el minimapa puede afectar un módulo algorítmico.

### 3. Archivos con múltiples conceptos públicos — prioridad alta

Los ejemplos más claros son:

- `map.zig`: dos enums, dos structs, parser y reglas.
- `raycaster.zig`: enum de cara, struct de resultado, algoritmo y renderer de depuración.
- `framebuffer.zig`: vector, polígono, framebuffer y rasterizador.

Separar por `enums/` y `structs/` no resolvería el problema: forzaría dependencias horizontales y alejaría conceptos relacionados. La separación debe hacerse por **propiedad y motivo de cambio**. Cada tipo público con identidad e invariantes propias puede vivir en su archivo, agrupado dentro del subsistema que lo posee.

Un tipo auxiliar privado puede seguir junto a su dueño. Por ejemplo, si la cara del impacto solo existe dentro de `RayHit`, puede ser `RayHit.Side` en vez de convertirse en un módulo global.

### 4. Orquestación concentrada — prioridad media

`minimapa.zig` carga archivos y texturas, calcula tamaños, crea la ventana, mantiene dos framebuffers, consulta input, actualiza gameplay y decide renderizado. Es un composition root razonable para un prototipo, pero el nombre y el volumen impedirán agregar escenas, menús, selección de arena o reinicio del nivel sin agrandarlo mucho más.

### 5. Recursos no empaquetados ni declarativos — prioridad media

La ruta `assets/arenas/frozen/...` está incrustada en código. La documentación afirma que cambiar de arena debería ser una selección de paquete visual, pero hoy requiere recompilar. Además, `build.zig.zon` publica `src` y archivos de build, no `assets`, y existe un binario generado dentro de `zig-out/` versionado.

Esto dificulta distribuir una build reproducible y ejecutar desde un directorio distinto al root del repositorio.

### 6. Cobertura y módulo público — prioridad alta

`root.zig` contiene la prueba de suma del template. No exporta `Map`, `Player` ni `Raycaster`. Los casos con más valor —parser, spawn, colisiones, bloqueo de rayos y DDA— no tienen tests. El build crea tests del módulo y del ejecutable, pero actualmente eso no equivale a probar el comportamiento del juego.

## Arquitectura mejorada propuesta

### Principios

1. **Organizar por subsistema, no por clase de tipo.** `world`, `player`, `raycast`, `render` y `resources` expresan mejor el cambio que `enums` y `structs`.
2. **Zig puro en el núcleo.** El gameplay no importa Raylib ni abre archivos.
3. **Un tipo público principal por archivo.** Se permiten helpers privados y tipos anidados cuando no tienen vida independiente.
4. **Dependencias hacia adentro.** Raylib adapta input, ventana e imágenes; no define el modelo del juego.
5. **Datos de arena declarativos.** Elegir arena cambia un manifiesto, no el código.
6. **Migración incremental.** No hace falta reescribir el juego ni introducir interfaces antes de tener dos implementaciones reales.

### Estructura objetivo

```text
src/
├── main.zig
├── app/
│   ├── game.zig                 # lifecycle y update/render de alto nivel
│   ├── game_state.zig           # estado vivo de una sesión
│   └── view_mode.zig            # minimapa o primera persona
├── core/
│   ├── world/
│   │   ├── cell_kind.zig        # comportamiento lógico
│   │   ├── appearance_id.zig    # identidad visual, sin rl.Color
│   │   ├── cell.zig
│   │   └── map.zig              # almacenamiento y consultas
│   ├── player/
│   │   ├── player.zig           # estado de la entidad
│   │   ├── player_command.zig   # intención por frame
│   │   └── movement.zig         # movimiento y colisiones
│   └── raycast/
│       ├── ray_hit.zig          # puede anidar Side si no se reutiliza
│       └── raycaster.zig        # DDA puro
├── resources/
│   ├── level_parser.zig         # bytes -> Map
│   ├── level_loader.zig         # archivo -> bytes -> Map
│   ├── arena_manifest.zig       # esquema del manifiesto
│   └── texture_catalog.zig      # carga/descarga de imágenes
├── render/
│   ├── framebuffer.zig
│   ├── minimap_renderer.zig
│   ├── first_person_renderer.zig
│   ├── wall_sampler.zig
│   └── palette.zig
├── platform/
│   └── raylib/
│       ├── input.zig            # teclas -> PlayerCommand
│       ├── window.zig
│       └── image_store.zig
├── config/
│   └── game_config.zig
└── lib.zig                      # API estable para tests y reutilización

tests/
├── level_parser_test.zig
├── map_test.zig
├── movement_test.zig
├── raycaster_test.zig
└── arena_manifest_test.zig
```

No todos los archivos necesitan crearse el primer día. Por ejemplo, `window.zig` e `image_store.zig` pueden esperar hasta que su extracción reduzca complejidad real. La división de `map`, movimiento, raycasting y renderizado sí produce valor inmediato.

### Dependencias objetivo

```mermaid
flowchart LR
    Main[main] --> App[app/Game]
    Input[platform/raylib/input] --> Command[core/player/PlayerCommand]
    App --> Input
    App --> Move[core/player/movement]
    Move --> Player[core/player/Player]
    Move --> World[core/world/Map]
    App --> Cast[core/raycast/Raycaster]
    Cast --> World
    App --> Mini[render/MinimapRenderer]
    App --> FP[render/FirstPersonRenderer]
    Mini --> World
    Mini --> Cast
    FP --> Cast
    FP --> Catalog[resources/TextureCatalog]
    Loader[resources/LevelLoader] --> Parser[resources/LevelParser]
    Parser --> World
    App --> Loader
```

Regla comprobable: ningún archivo bajo `src/core/` debe contener `@import("raylib")` ni rutas `assets/...`.

### API sugerida entre módulos

El game loop debe convertir input físico en una orden y después actualizar el mundo:

```zig
const command = input.readPlayerCommand();
movement.apply(&state.player, &state.map, command, delta_time);

switch (state.view_mode) {
    .minimap => minimap_renderer.render(&framebuffer, &state),
    .first_person => first_person_renderer.render(&framebuffer, &state, &textures),
}
```

`PlayerCommand` puede ser un struct pequeño de datos:

```zig
pub const PlayerCommand = struct {
    forward: f32 = 0,
    strafe: f32 = 0,
    turn: f32 = 0,
};
```

Así, una prueba puede simular input sin ventana. También evita que `Player` sea simultáneamente estado de dominio y driver de teclado.

`Raycaster.cast` debería recibir solo datos y devolver `RayHit`. Dibujar las líneas de depuración pertenece a `MinimapRenderer`. `RayHit` puede devolver también el `AppearanceId` o la celda golpeada para evitar que `FirstPersonRenderer` vuelva a consultar el mapa.

### Política para enums y structs

La propuesta aplica estas reglas prácticas:

- `CellKind` y `AppearanceId` merecen archivos propios porque representan ejes distintos y son usados por varios módulos.
- `Cell` merece archivo propio porque combina ambos ejes y puede adquirir estado, por ejemplo una puerta abierta.
- `Map` conserva almacenamiento y consultas; no parsea texto.
- `RayHit` merece archivo propio; `Side` puede estar anidado como `RayHit.Side` mientras no tenga otros consumidores conceptuales.
- `Vec2i` solo debe extraerse si es compartido. Si únicamente existe para la API privada del framebuffer, puede permanecer privado.
- `Polygon` debería eliminarse hasta que tenga un consumidor real o trasladarse a un módulo de geometría cuando ese consumidor aparezca.
- Un `root.zig` o `lib.zig` por subsistema puede reexportar su API para evitar imports largos, pero no debe convertirse otra vez en un contenedor de implementaciones.

Esto coloca structs y enums en el mismo subsistema sin fingir que tienen la misma responsabilidad. La abstracción la determina quién es dueño del concepto, no la sintaxis usada para declararlo.

## Assets en la arquitectura propuesta

Se recomienda mantener la organización de arena y animaciones, con cambios conservadores:

```text
assets/
├── arenas/
│   └── frozen/
│       ├── arena.zon
│       ├── level/
│       │   └── level_01.txt
│       ├── walls/
│       └── sprites_no_animated/
├── main_characters/
└── enemies_sprites_animated/
```

Un `arena.zon` puede declarar el nivel, la paleta y las texturas:

```zig
.{
    .id = "frozen",
    .level = "level/level_01.txt",
    .textures = .{
        .wall_primary = "walls/wall_primary.png",
        .wall_secondary = "walls/wall_secondary.png",
        .bridge_wall = "walls/muro_puente.png",
    },
}
```

Ventajas:

- `TextureCatalog` deja de conocer `frozen`.
- Agregar otra arena no requiere modificar un `switch` ni recompilar rutas.
- Un test puede recorrer el manifiesto y verificar que todos los archivos existan.
- Se conserva la estructura que ya es legible para artistas y desarrolladores.

No se recomienda renombrar cientos de frames en la misma entrega que refactoriza el código. Esa normalización debe ser un cambio mecánico separado y verificable.

## Mapeo de la arquitectura actual a la propuesta

| Actual | Destino propuesto |
| --- | --- |
| `minimapa.run` | `app/game.zig` más adaptadores Raylib |
| `map.zig: CellType` | `core/world/cell_kind.zig` |
| `map.zig: Appearance` | `core/world/appearance_id.zig` |
| `map.zig: Cell` | `core/world/cell.zig` |
| `map.zig: Map` y consultas | `core/world/map.zig` |
| `map.zig: cellFromChar` y validación de formato | `resources/level_parser.zig` |
| `bufferReader.zig` | `resources/level_loader.zig` o helper privado |
| `player.zig: estado` | `core/player/player.zig` |
| `player.zig: teclas` | `platform/raylib/input.zig` |
| `player.zig: movimiento/colisión` | `core/player/movement.zig` |
| `raycaster.zig: DDA` | `core/raycast/raycaster.zig` |
| `raycaster.zig: castAndRender` | `render/minimap_renderer.zig` |
| `Render.renderMap/renderPlayer` | `render/minimap_renderer.zig` |
| `Render.renderView3D` | `render/first_person_renderer.zig` |
| Muestreo y sombreado de pared | `render/wall_sampler.zig` |
| `textures.zig` | `resources/texture_catalog.zig` más manifiesto |
| `colors.zig` | `render/palette.zig` o datos del manifiesto |
| `root.zig` de plantilla | `lib.zig` con exports reales |

## Plan de migración recomendado

### Fase 0 — estabilizar el repositorio

1. Resolver `Player.zig`/`player.zig` y `Raycaster.zig`/`raycaster.zig` conservando una sola versión en minúscula.
2. Adoptar `lower_snake_case` para todos los archivos, incluido `Render.zig` → `renderer.zig` durante la transición.
3. Quitar `zig-out/` del índice y conservarlo en `.gitignore`.
4. Hacer que `lib.zig` exporte módulos reales y eliminar el código de ejemplo de `root.zig`.

Esta fase debe quedar aislada en un commit para que cualquier diferencia funcional posterior sea fácil de atribuir.

### Fase 1 — extraer el núcleo comprobable

1. Separar tipos y parser de `map.zig`.
2. Introducir `PlayerCommand` y sacar llamadas Raylib de `Player`.
3. Mover `castAndRender` fuera de `Raycaster`.
4. Añadir tests de parser, mapa, movimiento y DDA.

Resultado: `src/core/` compila y se prueba sin Raylib ni assets.

### Fase 2 — dividir presentación

1. Crear `MinimapRenderer` y `FirstPersonRenderer`.
2. Mover mapeo de colores y muestreo de columnas a helpers de render.
3. Dejar `Framebuffer` enfocado en buffer y primitivas que sí se usan.
4. Cambiar `minimapa.zig` por `Game`, dueño explícito del estado y ciclo de vida.

### Fase 3 — volver declarativos los recursos

1. Añadir `arena.zon` a `assets/arenas/frozen/`.
2. Cargar nivel, texturas y paleta mediante `ArenaManifest`.
3. Resolver rutas desde un asset root configurable, no desde el current working directory implícito.
4. Incluir assets en el proceso de instalación/distribución.
5. Añadir una prueba que valide las rutas del manifiesto.

### Fase 4 — higiene de assets

1. Normalizar nombres de personajes y frames mediante un script y un commit dedicado.
2. Documentar si los `.jpg` y `.png` duplicados tienen usos distintos.
3. Generar o validar secuencias de animación desde el manifiesto, evitando listas manuales.

## Pruebas mínimas de aceptación

La refactorización debería considerarse completa cuando se cumplan estas condiciones:

- Un clon en Windows y otro en Linux producen un árbol limpio.
- `zig build test` cubre al menos parser, spawn único, `isSolid`, `blocksRay`, movimiento con colisión y DDA.
- Ningún módulo en `src/core/` importa Raylib.
- `Raycaster` no recibe un framebuffer ni un color.
- `Player` no consulta teclas.
- Elegir otra arena no requiere editar `textures.zig` ni recompilar rutas codificadas.
- El minimapa y la vista 3D conservan el comportamiento visual actual.
- Los assets continúan agrupados por arena y entidad.

## Decisión recomendada

Adoptaría la arquitectura propuesta, pero en incrementos pequeños. La primera entrega debería limitarse a resolver los nombres incompatibles, crear un núcleo puro para mapa/movimiento/raycasting y añadir tests. La división de render y el manifiesto de arena vendrían después.

La mejora más importante no es tener más carpetas: es conseguir que las reglas del juego puedan ejecutarse y probarse sin Raylib. Una vez fijada esa frontera, separar tipos públicos en archivos y mantener los assets declarativos se vuelve sencillo y sostenible.
