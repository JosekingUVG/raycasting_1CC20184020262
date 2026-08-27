# Lógica del raycasting y cálculo de distancias

Este documento explica el núcleo del motor 3D del proyecto: cómo se lanzan los rayos, cómo se detecta la pared más cercana y cómo se calcula la distancia para proyectar la pared en pantalla.

## 1. Qué es el raycasting

El raycasting consiste en lanzar varios rayos desde la posición del jugador hacia distintas direcciones dentro del campo de visión. Cada rayo recorre el mapa hasta encontrar una celda que bloquee la visión.

La idea central es:

- cada rayo representa una dirección del campo visual,
- la primera pared encontrada define la distancia visible en esa dirección,
- esa distancia se usa para calcular la altura de la pared en pantalla.

La implementación principal está en [../src/core/raycast/raycaster.zig](../src/core/raycast/raycaster.zig).

## 2. Estructura del resultado del rayo

El resultado del raycasting se guarda en [../src/core/raycast/ray_hit.zig](../src/core/raycast/ray_hit.zig):

```zig
pub const RayHit = struct {
    hit: bool,
    distance: f32,
    map_x: i32,
    map_y: i32,
    hit_x: f32,
    hit_y: f32,
    side: HitSide,
    cell_kind: CellKind,
};
```

Esto permite poder dibujar:

- la distancia real del impacto,
- la posición exacta del impacto (`hit_x`, `hit_y`),
- si la pared fue impactada vertical u horizontalmente,
- qué tipo de celda fue golpeada.

## 3. Dirección del rayo

Cada rayo se define por un ángulo:

```zig
const dir_x = @cos(angle);
const dir_y = @sin(angle);
```

Esto convierte un ángulo en un vector dirección unitario:

$$
\vec d = (\cos(\theta), \sin(\theta))
$$

Ese vector marca la dirección del rayo sobre el plano 2D.

## 4. Algoritmo de avance: DDA o stepping por celda

El motor no recorre todos los píxeles; recorre celdas del mapa de forma incremental. El código define:

```zig
var map_x: i32 = @intFromFloat(@floor(origin_x / tile));
var map_y: i32 = @intFromFloat(@floor(origin_y / tile));
```

Es decir, la posición del jugador se convierte en coordenadas de celda del mapa.

Luego se calculan las distancias hasta la siguiente línea vertical y horizontal del grid:

```zig
const delta_x = if (dir_x == 0.0) std.math.inf(f32) else @abs(tile / dir_x);
const delta_y = if (dir_y == 0.0) std.math.inf(f32) else @abs(tile / dir_y);
```

Esto representa cuánto se debe avanzar para cruzar la siguiente frontera vertical u horizontal.

La implementación usa los valores `side_x` y `side_y` para saber cuál frontera se cruza antes:

```zig
if (side_x < side_y) {
    distance = side_x;
    side_x += delta_x;
    map_x += step_x;
    side = .vertical;
} else {
    distance = side_y;
    side_y += delta_y;
    map_y += step_y;
    side = .horizontal;
}
```

### Intuición matemática

El algoritmo avanza la menor distancia hasta la siguiente intersección del rayo con un borde de celda. Esto permite recorrer el mapa sin explorar cada píxel individualmente.

Es una versión clásica del algoritmo DDA (Digital Differential Analyzer):

- se suma una distancia acumulada,
- se mueve a la siguiente celda en dirección del rayo,
- se repite hasta que el rayo impacta una celda bloqueante.

## 5. Detección de colisión con el mapa

Cuando el rayo entra en una celda nueva, se pregunta si bloquea la línea de visión:

```zig
if (map.blocksRay(map_x, map_y)) {
    hit = true;
    break;
}
```

La semántica de `blocksRay` está definida en [../src/core/world/cell_kind.zig](../src/core/world/cell_kind.zig):

- `wall`, `bridge_wall`, `door` bloquean el rayo
- suelo, río, vacío y spawn no bloquean el rayo

Esto asegura que se detecten sólo las paredes que deberían interferir con la vista.

## 6. Distancia real del impacto

Cuando el rayo termina, el valor devuelto es:

```zig
.distance = distance,
.hit_x = origin_x + dir_x * distance,
.hit_y = origin_y + dir_y * distance,
```

Esto dice que el punto del impacto es:

$$
P = O + d \cdot \vec d
$$

Donde:

- $O$ es el origen del rayo (posición del jugador),
- $d$ es la distancia recorrida,
- $\vec d$ es la dirección unitaria.

Es decir, la distancia se usa no solo para saber qué tan lejos está la pared, sino también para construir la coordenada exacta de intersección.

## 7. Corrección del efecto fish-eye

En la vista 3D, se corrige la distancia para evitar que las paredes laterales parezcan más altas o más bajas simplemente por el ángulo del rayo:

```zig
const corrected_distance = hit.distance * @cos(ray_angle - player.angle);
const safe_distance = @max(corrected_distance, 0.001);
```

La corrección se hace con la coseno del ángulo respecto a la dirección que mira el jugador:

$$
D_{correcta} = D_{real} \cdot \cos(\theta_{rayo} - \theta_{jugador})
$$

Esto elimina el efecto de distorsión de “ojo de pez”.

## 8. Cálculo de la altura de la pared

La altura en pantalla se calcula así:

```zig
var wall_height = (projection * tile) / safe_distance;
```

`projection` se deriva del ancho de la pantalla y del FOV:

```zig
const projection = (@as(f32, @floatFromInt(width)) / 2.0) / @tan(player.fov / 2.0);
```

Esto aproxima la distancia focal de la cámara. La fórmula es la típica de proyección perspectiva:

$$
H_{pared} = \frac{P \cdot T}{D_{correcta}}
$$

Donde:

- $P$ es la distancia de proyección,
- $T$ es el tamaño de la celda/azulejo,
- $D_{correcta}$ es la distancia corregida.

Como la distancia aumenta, la pared se vuelve más pequeña; como la distancia disminuye, la pared se vuelve más alta.

## 9. ¿Por qué `safe_distance`?

Se usa un mínimo para evitar divisiones por cero:

```zig
const safe_distance = @max(corrected_distance, 0.001);
```

Esto impide que el cálculo falle cuando la pared está sumamente cercana al jugador o cuando el coseno se hace casi cero.

## 10. Resumen del algoritmo

El flujo del raycasting es:

```text
para cada columna de pantalla:
    calcular el ángulo del rayo
    lanzar rayo desde el jugador
    avanzar por celdas del mapa
    si llega a una pared, guardar distancia e impacto
    corregir la distancia por fish-eye
    proyectar la altura de la pared
    dibujar la columna
```

En resumen, el proyecto combina:

- geometría vectorial,
- stepping por celdas,
- proyección perspectiva,
- corrección angular,
- render de columnas para simular un mundo 3D.

Esto es exactamente la esencia del raycasting clásico.
