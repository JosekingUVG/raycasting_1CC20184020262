const std = @import("std");

/// Configuración central del juego.
///
/// Todos los valores "ajustables" (FOV, velocidades, tamaños...)
/// viven aquí, en un solo lugar, en vez de estar dispersos como
/// números mágicos por varios archivos. Para afinar el gameplay
/// solo hace falta tocar esta constante.
pub const Config = struct {
    // -----------------------------------------------------------
    // Mapa / escala general
    // -----------------------------------------------------------

    /// Tamaño en píxeles de una celda del mapa.
    ///
    /// Subir este número agranda todo el juego de una sola vez:
    /// el mapa dibujado, el jugador, su radio de colisión, y su
    /// velocidad de movimiento (porque esta última está expresada
    /// en celdas por segundo, no en píxeles por segundo).
    pub const tile_size: i32 = 12;

    // -----------------------------------------------------------
    // Ventana / FPS
    // -----------------------------------------------------------

    /// FPS objetivo del juego.
    ///
    /// Bajarlo (por ejemplo a 30) sirve para probar que el juego
    /// se sigue sintiendo igual de rápido: como el movimiento se
    /// multiplica por delta_time, la velocidad real (celdas por
    /// segundo) no cambia con el FPS, solo la suavidad visual.
    pub const target_fps: i32 = 60;

    /// Cuántas veces más grande es la ventana en modo 3D respecto
    /// a la ventana del minimapa 2D. 2 = el doble de ancho y alto.
    pub const view3d_scale: i32 = 3;

    // -----------------------------------------------------------
    // Cámara / campo de visión
    // -----------------------------------------------------------

    /// Campo de visión (FOV) del jugador, en grados.
    ///
    /// Un valor más chico angosta el "cono" de visión, tanto en
    /// el abanico de rayos del minimapa como en cuánto se alcanza
    /// a ver a los costados en la vista 3D.
    pub const fov_degrees: f32 = 90.0;

    /// Distancia máxima que puede recorrer un rayo, en celdas del
    /// mapa (no en píxeles, para que no dependa de `tile_size`).
    ///
    /// Bajar este valor reduce cuánto "ve" el jugador: los rayos
    /// se rinden antes y las paredes lejanas dejan de dibujarse,
    /// como una niebla que corta la visión.
    pub const ray_max_distance_tiles: f32 = 10.0;

    /// Cantidad de rayos dibujados sobre el minimapa 2D.
    ///
    /// No afecta a la vista 3D: ahí siempre se lanza un rayo por
    /// cada columna de la pantalla.
    pub const minimap_ray_count: usize = 60;

    // -----------------------------------------------------------
    // Movimiento del jugador
    // -----------------------------------------------------------

    /// Velocidad de movimiento, en celdas del mapa por segundo.
    pub const player_move_speed_tiles_per_second: f32 = 3.0;

    /// Velocidad de rotación, en grados por segundo.
    pub const player_rot_speed_degrees_per_second: f32 = 120.0;

    /// Radio de colisión del jugador, como fracción del tamaño de
    /// una celda (0.3 = 30% de una celda).
    pub const player_radius_ratio: f32 = 0.3;

    // -----------------------------------------------------------
    // Vista 3D
    // -----------------------------------------------------------

    /// Fracción máxima de la altura de pantalla que puede llegar
    /// a ocupar una pared, incluso si el jugador está pegado a
    /// ella.
    ///
    /// 0.8 = como mucho 80% pared, dejando siempre al menos un
    /// 20% repartido entre techo y suelo (10% arriba, 10% abajo).
    pub const max_wall_height_ratio: f32 = 0.8;

    // -----------------------------------------------------------
    // Helpers
    // -----------------------------------------------------------

    /// FOV del jugador, convertido a radianes.
    pub fn fovRadians() f32 {
        return degreesToRadians(fov_degrees);
    }

    /// Velocidad de rotación del jugador, convertida a radianes
    /// por segundo.
    pub fn rotSpeedRadians() f32 {
        return degreesToRadians(player_rot_speed_degrees_per_second);
    }

    fn degreesToRadians(degrees: f32) f32 {
        return degrees * std.math.pi / 180.0;
    }
};
