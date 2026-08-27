# Raycasting Engine - Zig

A raycasting engine and visualizer written in Zig that renders a 3D first-person view and 2D minimap of a dungeon-like arena. It implements classic raycasting rendering (similar to Wolfenstein 3D) with texture mapping, player movement, and dual viewing modes.

## Demo


- [Enlace_de_youtube](https://youtu.be/cgd9FO5qfwo)
- [Video del funcionamiento](docs/Grabación%20de%20pantalla%202026-08-27%20142713.mp4)
<p align="center">
  <img src="docs/Grabación de pantalla 2026-08-27 142713.mp4" width="700">
</p>

---


## Getting Started

### Prerequisites

- Zig 0.16.0 or later
- Raylib dependencies (automatically handled by build system)

### Installation

1. Clone the repository:
   ```bash
   git clone https://github.com/JosekingUVG/raycasting_1CC20184020262.git
   cd raycasting_1CC20184020262

   zig build --fetch

   zig build run
   ```

## Features

- **Raycasting Renderer**: DDA-based ray casting algorithm for real-time 3D rendering
- **Dual View Modes**: 
  - First-person 3D perspective with textured walls, floors, and ceilings
  - 2D minimap with player position and ray visualization
- **Texture Mapping**: Walls, floors, and ceilings are textured with image support
- **Player Movement**: Smooth keyboard-controlled movement and rotation
- **Arena System**: Modular arena/level loading from manifest files
- **Sprite Animation**: Animation system with directional support
- **Cross-Platform**: Built with Raylib for portability

## Technology Stack

- **Language**: Zig (100%)
- **Graphics & Window**: Raylib (via raylib-zig)
- **Build System**: Zig build system
- **Dependencies**: raylib-zig

## Documentation

You can see the complete guide to read documentation:
´´´
[Guide](docs/00_indice_documentacion.md)
´´´


For detailed information, see the documentation folder:


- [Architecture Overview](docs/Arquitectura_final.md) - System design and component breakdown
- [Raycasting Algorithm](docs/logica_raycast_y_distancias.md) - How the ray casting engine works
- [Rendering Pipeline](docs/logica_render_y_mapa.md) - Details on first-person and minimap rendering
- [Asset System](docs/nomenclatura.md) - Loading and managing arenas, levels, and textures
- [Animation System](docs/logica_sprites_y_animaciones.md) - Sprite animation and state management
- [Player](docs/logica_jugador_y_movimiento.md) - How works the player in 2D and 3D
