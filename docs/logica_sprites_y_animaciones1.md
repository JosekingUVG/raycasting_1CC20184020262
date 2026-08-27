# Sprites, proyección y animaciones

Este documento explica cómo se representan los objetos visuales del mundo, cómo se cargan sus imágenes, cómo se actualizan las animaciones y cómo un sprite 2D se proyecta dentro de la vista en primera persona. También separa el comportamiento implementado actualmente de las estructuras que ya preparan sprites direccionales y acciones más avanzadas.

## Qué es un sprite en este proyecto

Un sprite es una imagen 2D colocada en una posición del mundo 3D simulado. No es una pared ni una celda del mapa: es un objeto que mantiene su forma de imagen, pero cambia de tamaño aparente según la distancia a la cámara.

El sistema usa tres niveles:

| Nivel | Tipo o archivo | Responsabilidad |
| --- | --- | --- |
| Recurso | `SpriteAssetDefinition` y catálogos `.zon` | Describe imágenes, frames, velocidad y tamaño lógico. |
| Instancia | `SpritePlacement` / `SpriteRuntimeInstance` | Coloca una definición en una coordenada concreta del mundo. |
| Render | `ProjectedSprite` | Guarda el rectángulo final en pantalla y el frame que se va a dibujar. |

La definición separa el tamaño visual del tamaño del archivo. Por ejemplo, `snow_tree` tiene `world_width = 1.5` y `world_height = 2.6`: esos valores determinan cuánto espacio ocupa en el mundo, aunque el PNG tenga otra resolución.

## Catálogos y colocación

Los sprites se declaran en catálogos y se colocan en un manifiesto de objetos. La arena `frozen` carga un catálogo local y uno compartido:

```text
arena.zon
├── sprites_no_animated/sprites.zon
├── ../../../enemies_sprites_animated/enemies.zon
└── level/objects.zon
```

Una definición estática usa una imagen única:

```zon
.{
    .id = "snow_tree",
    .image = "assets/arenas/frozen/sprites_no_animated/arbol_nevado.png",
    .frames = .{},
    .frames_per_second = 0.0,
    .world_width = 1.5,
    .world_height = 2.6,
}
```

Una instancia solo necesita referenciar el identificador y proporcionar una posición. Las coordenadas `x` e `y` se expresan en unidades de celda; por ejemplo, `(1.5, 1.5)` representa el centro de la celda `(1, 1)`. La coordenada `z` permite elevar un objeto, como ocurre con `mega_minion`.

El `kind` clasifica la instancia (`decoration`, `enemy`, etc.), pero actualmente los enemigos colocados son visuales: no tienen movimiento ni colisión propia. La colisión del jugador sigue dependiendo del mapa.

## Carga de recursos

`SpriteSystem.init` realiza este flujo:

1. Carga los catálogos `.zon` indicados por el manifiesto de la arena.
2. Verifica que no existan identificadores duplicados y que cada definición tenga una imagen o al menos un frame.
3. Carga todas las imágenes en memoria y calcula los límites de píxeles visibles de cada conjunto de frames.
4. Carga `objects.zon` y resuelve cada referencia `sprite` contra las definiciones cargadas.
5. Crea una `SpriteRuntimeInstance` por objeto y reserva los sprites proyectados y el buffer de oclusión.

El sistema falla de forma explícita si falta el manifiesto, existe una referencia desconocida o hay una definición duplicada. Al cerrar el juego libera las imágenes, catálogos, instancias y buffers.

## Actualización temporal de una animación

Cada instancia tiene un `AnimationState` con:

- `action`: acción actual, inicialmente `idle`.
- `elapsed`: segundos acumulados desde el inicio de la acción.
- `playing`: permite pausar el avance.

En cada frame, `Game.update` llama a `SpriteSystem.update(delta_time)`. Si la animación está activa:

$$
t \leftarrow t + \max(\Delta t, 0)
$$

Para un clip con `fps` frames por segundo, el frame avanzado es:

$$
n = \left\lfloor t \cdot fps \right\rfloor
$$

Si el clip se repite, el índice relativo es:

$$
i = n \bmod N
$$

donde $N$ es la cantidad de frames. El índice absoluto de la imagen es `first_frame + i`. En una animación no repetitiva se usa $\min(n, N - 1)$, por lo que el último frame queda retenido.

El cálculo depende del tiempo, no de la cantidad de frames por segundo del monitor: una misma duración produce la misma secuencia aunque cambie la tasa de refresco.

## Orientación del sprite hacia la cámara

El código incluye cuatro orientaciones: `front`, `back`, `left` y `right`. La función `selectForCamera` compara dos productos punto:

- **Frontness**: cuánto apunta la entidad hacia la cámara.
- **Sideness**: cuánto apunta la entidad hacia la derecha de la cámara.

Si $\mathbf{e}$ es el vector frontal de la entidad y $\mathbf{c}$ el vector hacia la cámara:

$$
frontness = \mathbf{e} \cdot \mathbf{c}
$$

Para el eje horizontal de la cámara $\mathbf{r}$:

$$
sideness = \mathbf{e} \cdot \mathbf{r}
$$

Se escoge el eje de mayor valor absoluto. El signo decide el sentido: front/back para `frontness`, right/left para `sideness`. La estructura `DirectionalAnimation` conserva un `AnimationClip` por orientación y `clipFor` selecciona el clip correspondiente.

En el flujo actual de `SpriteSystem`, la proyección ya selecciona el frame de la instancia, pero todavía no conecta esta selección direccional con la definición cargada. Es una base preparada para catálogos con vistas por dirección, no una capacidad que los objetos actuales estén usando automáticamente.

## Proyección matemática en primera persona

La cámara usa el ángulo del jugador y construye dos ejes ortogonales:

$$
\mathbf{f} = (\cos\theta, \sin\theta)
$$

$$
\mathbf{r} = (-\sin\theta, \cos\theta)
$$

Para una instancia en $(x_s, y_s)$ y el jugador en $(x_p, y_p)$, el desplazamiento en el plano es:

$$
\Delta = (x_s - x_p, y_s - y_p)
$$

La profundidad de cámara se obtiene proyectando sobre el eje frontal:

$$
d = \Delta \cdot \mathbf{f}
$$

La coordenada lateral se obtiene proyectando sobre el eje derecho:

$$
\ell = \Delta \cdot \mathbf{r}
$$

Los sprites con $d \leq d_{near}$ se descartan porque están detrás de la cámara o demasiado cerca para proyectarse de manera estable. La distancia focal es:

$$
projection = \frac{screen\_width / 2}{\tan(FOV / 2)}
$$

El centro horizontal del sprite es:

$$
x_c = \frac{screen\_width}{2} + \frac{\ell \cdot projection}{d}
$$

Su tamaño proyectado se calcula con perspectiva:

$$
width_s = \frac{world\_width \cdot tile\_size \cdot projection}{d}
$$

La coordenada vertical usa un plano de cámara a media celda. Para una base `base_z` y una altura lógica `world_height`:

$$
y_{top} = horizon - \frac{(base_z + world\_height \cdot tile\_size - camera_z) \cdot projection}{d}
$$

$$
y_{bottom} = horizon - \frac{(base_z - camera_z) \cdot projection}{d}
$$

El rectángulo resultante (`left`, `right`, `top`, `bottom`) se recorta contra la pantalla. El ancla declarada puede ser `bottom_center` o `center`; conceptualmente controla qué punto de la imagen coincide con la posición del mundo. La ruta de proyección actual usa la base y altura del objeto, por lo que la integración completa de `anchor` queda pendiente.

## Orden de dibujado y oclusión

El raycast de paredes se ejecuta por cada columna de pantalla. Para cada columna, el renderizador registra en `OcclusionBuffer` la profundidad corregida de la pared y sus límites superior e inferior.

Después se proyectan y ordenan los sprites de atrás hacia delante. Al dibujar cada píxel del sprite, se consulta la columna correspondiente. Un píxel queda oculto si la pared está a igual o menor distancia y el píxel está dentro de su intervalo vertical:

$$
ocluido \iff d_{sprite} \geq d_{wall}
\land y_{top} \leq y < y_{bottom}
$$

Esta prueba por columna permite que una pared tape solo la parte que realmente ocupa, en lugar de eliminar el sprite completo. Los píxeles se envían mediante `drawPixelAlpha`, así que el canal alfa del PNG conserva la silueta del objeto.

## Flujo completo por frame

```mermaid
flowchart TD
    A[delta_time] --> B[AnimationSystem.update]
    B --> C[Seleccionar frame actual]
    D[Posicion del objeto] --> E[Transformar al espacio de camara]
    E --> F[Profundidad y lateralidad]
    F --> G[Proyectar rectangulo]
    H[Raycast por columna] --> I[OcclusionBuffer]
    C --> J[ProjectedSprite]
    G --> J
    I --> K[Comprobar cada pixel]
    J --> K
    K --> L[Framebuffer.drawPixelAlpha]
```

El `Game` actualiza primero el tiempo de las animaciones. Durante el render de primera persona, el sistema limpia el buffer de oclusión, el raycast registra las paredes, cada objeto se transforma y proyecta, se ordenan los resultados y finalmente se rasterizan sus píxeles visibles.

## Diferencia entre sprites estáticos y animados

Un sprite estático tiene `.image` y una velocidad de `0.0`; su clip contiene una sola imagen. Un sprite animado usa `.frames` y un valor positivo de `frames_per_second`. La geometría de ambos es idéntica: solo cambia el índice de imagen que se consulta al rasterizar.

Por eso la animación no altera la posición, profundidad ni tamaño proyectado. El frame cambia el contenido visual, mientras que `world_width` y `world_height` mantienen estable el rectángulo en pantalla y evitan que la resolución o los bordes transparentes del PNG cambien la escala lógica.

## Límites actuales y evolución prevista

- Los objetos se actualizan visualmente, pero no tienen sistema de movimiento, IA ni colisiones.
- La definición cargada por `SpriteSystem` representa actualmente un clip lineal; las acciones y direcciones existen como tipos reutilizables, pero no están conectadas al catálogo `.zon` mostrado.
- `ImageBounds` calcula los límites comunes de píxeles de los frames para evitar que transparencias excesivas alteren el muestreo.
- El ancla `bottom_center`/`center` está modelada, pero la proyección actual toma la base del objeto como referencia.
- La selección de orientación podrá conectarse cuando una entidad tenga un ángulo propio y el catálogo proporcione clips por dirección.

La extensión natural es añadir al estado runtime un ángulo y una acción de entidad, seleccionar `DirectionalAnimation.clipFor(...)` antes de llamar a `currentFrame`, y conservar la misma proyección y oclusión. De ese modo, la lógica visual cambia de frame sin duplicar el cálculo geométrico.

## Archivos relacionados

- [../src/sprite/sprite_system.zig](../src/sprite/sprite_system.zig): carga, actualización, proyección, orden y rasterizado.
- [../src/sprite/animation_clip.zig](../src/sprite/animation_clip.zig): cálculo temporal del frame.
- [../src/sprite/animation_system.zig](../src/sprite/animation_system.zig): avance y cambio de acción.
- [../src/sprite/sprite_facing.zig](../src/sprite/sprite_facing.zig): orientación relativa a la cámara.
- [../src/sprite/occlusion_buffer.zig](../src/sprite/occlusion_buffer.zig): oclusión por columna y profundidad.
- [../assets/arenas/frozen/arena.zon](../assets/arenas/frozen/arena.zon): fuentes de catálogos y colocaciones.
- [../assets/arenas/frozen/level/objects.zon](../assets/arenas/frozen/level/objects.zon): instancias de objetos de la arena.