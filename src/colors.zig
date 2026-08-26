const rl = @import("raylib");

/// Configuración centralizada de colores (y, más adelante,
/// texturas) usados tanto en el minimapa 2D como en la vista 3D.
///
/// Todo lo relacionado a "cómo se ve" cada tipo de celda vive
/// acá, separado de la lógica de dibujado que está en
/// `Render.zig`. Para cambiar una paleta de colores solo hace
/// falta tocar este archivo.
pub const Colors = struct {
    // -----------------------------------------------------------
    // Minimapa 2D — colores por apariencia de celda (Appearance)
    // -----------------------------------------------------------
    // Estos son los que usa `renderMap` a través de `Appearance`.

    /// Pared "principal" (el estilo de pared por defecto).
    pub const wall_primary_2d = rl.Color.white;

    pub const wall_secondary_2d = rl.Color.red;
    pub const wall_extra_primary_2d = rl.Color.maroon;
    pub const wall_extra_secondary_2d = rl.Color.sky_blue;
    pub const bridge_wall_2d = rl.Color.gray;
    pub const bridge_floor_2d = rl.Color.light_gray;
    pub const river_2d = rl.Color.blue;
    pub const door_2d = rl.Color.brown;
    pub const floor_2d = rl.Color.light_gray;

    /// Punto de aparición del jugador, dibujado sobre el mapa.
    pub const player_spawn_2d = rl.Color.green;

    // -----------------------------------------------------------
    // Minimapa 2D — jugador y rayos
    // -----------------------------------------------------------

    /// Cuerpo del jugador.
    pub const player_body_2d = rl.Color.blue;

    /// Línea que indica hacia dónde mira el jugador.
    pub const player_direction_2d = rl.Color.red;

    /// Rayos del abanico de visión dibujados sobre el minimapa.
    pub const ray_2d = rl.Color.yellow;

    // -----------------------------------------------------------
    // Vista 3D — techo y suelo
    // -----------------------------------------------------------

    pub const ceiling_3d = rl.Color.dark_blue;
    pub const floor_3d = rl.Color.dark_brown;

    // -----------------------------------------------------------
    // Vista 3D — colores base por tipo de celda (CellType)
    // -----------------------------------------------------------
    // A diferencia del minimapa, la vista 3D solo conoce el
    // `CellType` de la celda golpeada, así que acá hay un color por
    // tipo, no por apariencia.

    pub const wall_3d = rl.Color.white;
    pub const bridge_wall_3d = rl.Color.gray;
    pub const river_3d = rl.Color.blue;
    pub const door_3d = rl.Color.brown;

    /// Color de respaldo para la vista 3D, usado si un rayo
    /// llegara a golpear una celda que en teoría no debería ser
    /// sólida (no debería pasar nunca, pero cubre el caso).
    pub const fallback_3d = rl.Color.magenta;

    /// Qué tan oscura se dibuja la cara "horizontal" de una pared
    /// respecto a su cara "vertical" en la vista 3D.
    ///
    /// 1.0 = sin oscurecer (mismo color en ambas caras).
    /// 0.5 = mitad de brillo.
    /// 0.0 = negro total.
    pub const horizontal_face_shade: f32 = 0.5;
};
