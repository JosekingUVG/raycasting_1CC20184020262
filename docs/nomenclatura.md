# Nomenclatura general para arenas

Esta nomenclatura describe la función de cada celda del mapa sin depender del tema visual de la arena. El mismo carácter puede representar hielo, piedra, madera, lava u otro material según el paquete de texturas cargado.

## Principio de diseño

El archivo `.txt` define la geometría y el comportamiento del escenario. La arena seleccionada define la apariencia concreta de cada elemento.

Por ejemplo, `wall_primary` puede verse de distintas maneras:

- Arena congelada: roca oscura cubierta de nieve.
- Arena volcánica: roca negra.
- Arena selvática: piedra con musgo.
- Arena desértica: bloque de arenisca.

El parser y el mapa no necesitan cambiar al cambiar de arena.

## Caracteres del mapa

| Carácter | Tipo conceptual | Apariencia | Transitable | Colisión con rayos | Descripción |
| --- | --- | --- | ---: | ---: | --- |
| `#` | `wall` | `wall_primary` | No | Sí | Pared principal y límite habitual del nivel. |
| `R` | `wall` | `wall_secondary` | No | Sí | Segunda pared del tema, usada para contraste. |
| `A` | `wall` | `wall_extra_primary` | No | Sí | Primera pared adicional o provisional. |
| `V` | `wall` | `wall_extra_secondary` | No | Sí | Segunda pared adicional o provisional. |
| `B` | `bridge_wall` | `bridge_wall` | No | Sí | Baranda, borde o pared lateral del puente. |
| `=` | `bridge_floor` | `bridge_floor` | Sí | No | Superficie transitable del puente. |
| `~` | `river` | `river` | No | No | Agua, hielo quebrado, lava u otro cauce no transitable. |
| `T` | `wall` | `torch` | No | Sí | Antorcha integrada en una celda sólida de pared. |
| `C` | `wall` | `waterfall` | No | Sí | Cascada integrada en una celda sólida de pared. |
| `D` | `door` | `door` | Depende del estado | Sí cuando está cerrada | Puerta o portón interactivo. |
| `.` | `floor` | `floor` | Sí | No | Piso normal de la arena. |
| `P` | `player_spawn` | `none` | Sí | No | Posición inicial del jugador; debajo se considera piso. |
| espacio | `empty` | `none` | No | No | Zona exterior que no forma parte del escenario. |

## Superficies globales

Estas apariencias pertenecen a la arena, pero no necesitan un carácter dentro del mapa.

| Apariencia | Uso |
| --- | --- |
| `sky` | Fondo superior o panorama que se dibuja detrás de las paredes. |
| `floor` | Textura del suelo normal correspondiente a `.`. |
| `river` | Textura o animación del cauce correspondiente a `~`. |
| `bridge_floor` | Textura horizontal correspondiente a `=`. |

`sky` no ocupa una celda: el renderer lo dibuja como fondo antes de renderizar paredes y sprites.

## Paredes adicionales

`A` y `V` son ranuras reservadas para materiales que todavía no tienen un propósito definitivo. Sus nombres deben seguir siendo generales aunque inicialmente utilicen texturas provisionales.

| Apariencia | Posible uso en arena congelada | Posible uso en otra arena |
| --- | --- | --- |
| `wall_extra_primary` | Madera roja | Muro metálico o arenisca |
| `wall_extra_secondary` | Bloques de hielo brillante | Cristal mágico o lava sólida |

Si en el futuro hacen falta más paredes, se pueden reservar nuevos caracteres:

| Carácter reservado | Apariencia sugerida |
| --- | --- |
| `W` | `wall_extra_tertiary` |
| `Y` | `wall_extra_quaternary` |

No es recomendable añadir estas variantes al código hasta que realmente sean necesarias.

## Ejemplo de arena

```text
#########################
#.......................#
#..RRRRRRR.....RRRRRRR..#
#..R.................R..#
#..R.................R..#
#..R....BBBBBBBBB....R..#
#..R....B=======B....R..#
#..R~~~~B=======B~~~~R..#
#..R~~~~B=======B~~~~R..#
#..R~~~~B=======B~~~~R..#
#..R....B=======B....R..#
#..R....BBBBDBBBB....R..#
#..R.................R..#
#..RRRRRRR.....RRRRRRR..#
#...........P...........#
#########################
```

### Lectura del ejemplo

- `#` construye el perímetro con la pared principal.
- `R` construye las paredes interiores con el material secundario.
- `~` representa el río no transitable.
- `B` forma los bordes sólidos del puente.
- `=` forma la superficie transitable del puente.
- `D` coloca un portón en uno de los extremos.
- `P` indica la aparición del jugador.

## Tipos sugeridos en Zig

```zig
pub const CellType = enum {
    wall,
    bridge_wall,
    door,
    floor,
    bridge_floor,
    river,
    player_spawn,
    empty,
};

pub const Appearance = enum {
    wall_primary,
    wall_secondary,
    wall_extra_primary,
    wall_extra_secondary,
    bridge_wall,
    bridge_floor,
    river,
    torch,
    waterfall,
    door,
    floor,
    sky,
    none,
};
```

Aunque `sky` aparezca dentro de `Appearance`, no se obtiene leyendo una celda. Se selecciona al cargar la configuración visual de la arena.

## Conversión de caracteres

```zig
pub fn cellFromChar(char: u8) !Cell {
    return switch (char) {
        '#' => .{ .cell_type = .wall, .appearance = .wall_primary },
        'R' => .{ .cell_type = .wall, .appearance = .wall_secondary },
        'A' => .{ .cell_type = .wall, .appearance = .wall_extra_primary },
        'V' => .{ .cell_type = .wall, .appearance = .wall_extra_secondary },
        'B' => .{ .cell_type = .bridge_wall, .appearance = .bridge_wall },
        '=' => .{ .cell_type = .bridge_floor, .appearance = .bridge_floor },
        '~' => .{ .cell_type = .river, .appearance = .river },
        'T' => .{ .cell_type = .wall, .appearance = .torch },
        'C' => .{ .cell_type = .wall, .appearance = .waterfall },
        'D' => .{ .cell_type = .door, .appearance = .door },
        '.' => .{ .cell_type = .floor, .appearance = .floor },
        'P' => .{ .cell_type = .player_spawn, .appearance = .none },
        ' ' => .{ .cell_type = .empty, .appearance = .none },
        else => error.InvalidMapCharacter,
    };
}
```

## Archivos esperados por arena

Cada tema debe conservar los mismos nombres internos:

```text
assets/arenas/<arena>/
├── wall_primary.png
├── wall_secondary.png
├── wall_extra_primary.png
├── wall_extra_secondary.png
├── bridge_wall.png
├── bridge_floor.png
├── river.png
├── door.png
├── floor.png
└── sky.png
```

Las texturas `wall_extra_primary.png` y `wall_extra_secondary.png` pueden ser copias temporales de una pared existente mientras no tengan arte definitivo. Esto permite que la nomenclatura y el código permanezcan estables.

## Reglas de implementación

1. Todas las filas del mapa deben tener el mismo ancho.
2. Debe existir exactamente un `P` por mapa.
3. El perímetro transitable debe estar cerrado por elementos con colisión.
4. `~` no bloquea el rayo visual, pero sí debe impedir el movimiento del jugador.
5. `=` debe permitir movimiento y representar siempre una superficie situada sobre el río.
6. `B` se renderiza como pared y bloquea el movimiento.
7. `D` bloquea mientras está cerrada y libera la celda cuando está abierta.
8. Las apariencias describen materiales; los tipos conceptuales describen comportamiento.

## Símbolos temporales del nivel actual

El nivel congelado también contiene `1`, `2`, `3`, `4`, `M` y `X` para
señalizar objetos decorativos, enemigos y el objetivo central. Como todavía
no tienen un tipo de entidad ni un renderer propio, el parser los trata como
`floor`; así no introducen colisiones ni cambian la geometría del nivel.

