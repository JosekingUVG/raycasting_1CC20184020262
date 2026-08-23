# = L3_white_wall
R = L3_red_wall
A = L3_redwhite_wall
V = L3_whitered_wall
I = L3_index_wall

B = L3_bib_wall
L = L3_liot_wall
C = L3_eca_wall

G = L3_window
D = L3_door
E = elevador

. = L3_floor
P = spawn
  = nada / exterior


                 ┌─────────┐ ┌─────────┐ ┌─────────┐
                 │ SALÓN 1 │ │ SALÓN 2 │ │ SALÓN 3 │
                 │         │ │         │ │         │
                 └────D────┘ └────D────┘ └────D────┘
                       
     ┌──────────────┐
     │              │
     │  BIBLIOTECA  │
     │              │
     └──────D───────┘
                       ╔══════════════════════════════╗
                       ║                              ║
                       ║      PASILLO HORIZONTAL      ║
                       ║                              ║
     ┌──────────────┐  ╚══════════════════╤═══════════╝
     │              │                     │
     │   SALÓN 4    │                     │
     │              │                     │
     └──────D───────┘                     │
                                          │
                  ┌────────────────┐      │
                  │                │      │
                  │     BALCÓN     │      │
                  │    CERRADO     │      │
                  │                │      │
                  └───────D────────┘      │
                                          │
                                  ╔═══════╧═══════╗
                                  ║               ║
                                  ║    PASILLO    ║
                                  ║   VERTICAL    ║
                                  ║               ║
             ┌────────────────┐   ║               ║
             │                │   ║               ║
             │   ELEVADORES   │ D ║               ║
             │                │   ║      P        ║
             └────────────────┘   ║               ║
                                  ║               ║
                                  ║               ║ ┌────────────────┐
                                  ║               ║ │                │
                                  ║               ║D│    SALÓN 5     │
                                  ║               ║ │                │
                                  ║               ║ └────────────────┘
                                  ║               ║
                                  ╚═══════════════╝
