const rl = @import("raylib");

const map_module = @import("map.zig");
const Appearance = map_module.Appearance;

/// Configuración centralizada de las texturas de la arena actual.
///
/// Sigue el mismo espíritu que `config.zig` y `colors.zig`: un
/// solo lugar donde está todo lo que hace falta tocar para
/// cambiar de arena (o para agregar texturas nuevas), separado de
/// la lógica de dibujado en `Render.zig`.
///
/// Por ahora solo carga texturas de **pared** (lo que pinta la
/// vista 3D). Más adelante este mismo archivo puede crecer para
/// incluir suelo, cielo, puente, río y sprites.
pub const Textures = struct {
    // -----------------------------------------------------------
    // Rutas de los archivos, por arena
    // -----------------------------------------------------------
    // Cambiar de arena (por ejemplo a una volcánica) debería ser
    // tan simple como cambiar este prefijo.

    const arena_path = "assets/arenas/frozen/walls/";

    // -----------------------------------------------------------
    // Imágenes cargadas en memoria (CPU), una por apariencia con
    // arte propio.
    // -----------------------------------------------------------
    // Se cargan como `rl.Image` (no como `rl.Texture`) porque el
    // framebuffer actual dibuja pixel a pixel sobre una imagen en
    // CPU, y necesitamos poder leer colores individuales de la
    // textura con `image.getColor(x, y)`.

    wall_primary: rl.Image,
    wall_secondary: rl.Image,
    bridge_wall: rl.Image,

    /// Textura del techo (cielo) de la vista 3D. Se usa con
    /// "floor casting" en `Render.zig`, igual que `river` pero
    /// por encima del horizonte.
    sky: rl.Image,

    /// Textura del suelo (río) de la vista 3D.
    river: rl.Image,

    /// Cargar todas las texturas de pared de la arena actual.
    pub fn init() !Textures {
        return .{
            .wall_primary = try rl.loadImage(
                arena_path ++ "wall_primary.png",
            ),
            .wall_secondary = try rl.loadImage(
                arena_path ++ "wall_secondary.png",
            ),
            .bridge_wall = try rl.loadImage(
                arena_path ++ "muro_puente.png",
            ),
            .sky = try rl.loadImage(
                arena_path ++ "sky.png",
            ),
            .river = try rl.loadImage(
                arena_path ++ "river.png",
            ),
        };
    }

    /// Liberar la memoria de todas las texturas cargadas.
    pub fn deinit(self: *Textures) void {
        rl.unloadImage(self.wall_primary);
        rl.unloadImage(self.wall_secondary);
        rl.unloadImage(self.bridge_wall);
        rl.unloadImage(self.sky);
        rl.unloadImage(self.river);
    }

    /// Elegir qué imagen le corresponde a una apariencia de celda.
    ///
    /// Retorna `null` cuando la apariencia todavía no tiene arte
    /// propio (por ejemplo `door`), para que quien la llame pueda
    /// caer de vuelta a un color plano en vez de romperse.
    pub fn imageFor(
        self: *const Textures,
        appearance: Appearance,
    ) ?rl.Image {
        return switch (appearance) {
            .wall_primary => self.wall_primary,
            .wall_secondary => self.wall_secondary,
            .bridge_wall => self.bridge_wall,

            // `wall_extra_primary`/`wall_extra_secondary` todavía
            // no tienen arte propio (ver docs/nomenclatura.md).
            // Mientras tanto reutilizan una pared existente, tal
            // como sugiere la documentación, para no romper el
            // renderizado si algún mapa llega a usar 'A' o 'V'.
            .wall_extra_primary => self.wall_primary,
            .wall_extra_secondary => self.wall_secondary,

            .sky => self.sky,
            .river => self.river,

            // Sin arte propio todavía: quien llame debe usar su
            // color de respaldo (ver Colors en colors.zig).
            .door, .bridge_floor, .floor, .none => null,
        };
    }
};
