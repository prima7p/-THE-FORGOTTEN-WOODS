# FORESTBOUND: THE FORGOTTEN WOODS

**FORESTBOUND: THE FORGOTTEN WOODS** is a playable 3D Low-Poly Chibi Tactical RPG built in **Godot Engine 4.4** (GDScript) for Windows 64-bit (1280×720, 60 FPS).

Explore the six atmospheric regions of the Forgotten Woods with **Mira**, **Elowen**, and **Rowan**, encounter roaming woodland foes and the **Ancient Mushroom Boss**, and engage in strategic **15×15 Turn-Based Tactical Grid Combat** powered by A* pathfinding, status effects, Finite State Machine AI, character progression, equipment, quests, procedural audio, and JSON save/load persistence.

---

## Features

- **3 Playable Low-Poly 3D Chibi Heroes** (with idle, walk, attack, skill, hit & death animations):
  - **Mira — The Wanderer** (Lv.6, HP 24, MP 12, ATK 6, DEF 3, MOV 4) — *Power Slash*, *Quick Step*, unlockable *Whirlwind Cut*
  - **Elowen — The Forest Mage** (Ranged Mage & Support) — *Fireball* (AoE + Burn), *Healing* (HP + Cleanse), unlockable *Forest Blessing*
  - **Rowan — The Guardian** (Tank & Protector) — *Shield Bash* (Damage + Stun), *Guardian Shield* (+4 DEF & 35% mitigation), unlockable *Iron Bastion*
- **4 Enemy Archetypes with Finite State Machine (FSM) AI**:
  - **Mushroom Slime** (*Spore Splash* — Slow)
  - **Forest Goblin** (*Goblin Slash* — Poison flanker)
  - **Shadow Cat** (*Shadow Pounce* — High-mobility assassin)
  - **Ancient Mushroom — Boss** (*Spore Nova* AoE Poison, *Root Bind*, *Mycelium Regen* self-heal below 55% HP)
- **3D Exploration World (Forgotten Woods)** with 6 interconnected areas:
  - *Forest Entrance*, *Mushroom Garden*, *Wooden Bridge*, *River Side*, *Ancient Ruins*, and *Dark Forest*
  - Animated river water shader, glowing mushrooms, low-poly trees, weathered ruin pillars, fireflies, treasure chests, and a healing/save Forest Shrine.
- **Isometric 3D Camera**: ~45° isometric angle, smooth follow, target focus, zoom in/out, pan & yaw rotation, and map boundary clamping.
- **15×15 Tactical Grid & Turn-Based Combat**:
  - Custom A* pathfinding with obstacle & unit occupancy blocking + live golden path preview before confirming moves
  - Full action suite: **Move**, **Attack**, **Skill**, **Item**, **Wait**, **Undo**, **End Turn**
  - Centralized damage calculation (`Damage = max(1, Attack - Defense)`), Critical Hits, Buffs, Debuffs, Status Effects, VFX, and floating 3D damage numbers.
- **Progression & Persistence**: EXP, Level Up with stat growth & skill unlocks, Inventory, Equipment, Quests, and JSON Save/Load (`user://forestbound_save.json`).
- **Procedural Audio**: Custom synthesized BGM (Main Menu, Forest, Battle, Boss), Forest Ambient, and full combat/UI SFX in `assets/audio/`.

---

## Controls

### Exploration (Forgotten Woods)
| Input | Action |
|---|---|
| `W A S D` / Arrow Keys | Move Party (Mira leads, Elowen & Rowan follow) |
| `E` / `Enter` | Interact with Shrine / Treasure Chest / Engage Nearby Enemy |
| `I` / `Tab` | Open Party, Inventory, Equipment & Quest Menu |
| `F5` | Quick Save |
| Mouse Wheel / `+` `-` | Camera Zoom In / Out |
| Right-Drag / `Q` `R` | Pan / Rotate Isometric Camera |

### Tactical Battle (15×15 Grid)
| Input | Action |
|---|---|
| Left Click | Select Hero / Confirm Tile, Move, Attack, Skill, or Item |
| Right Click / `Esc` | Cancel Current Action Mode |
| `1` / `2` / `5` | Move / Attack / Wait |
| `Z` | Undo Uncommitted Movement |
| `Space` | End Player Phase Turn |
| `W A S D` / Right-Drag / Scroll / `Q` `R` | Pan, Zoom & Rotate Battle Camera |

---

## Running & Testing

1. Open `project.godot` in **Godot Engine 4.4+** and press **F5** to play.
2. Or run the automated headless test suite from CLI:
   ```powershell
   godot_console --headless --path . res://tests/test_runner.tscn
   ```
3. Windows 64-bit export build is configured in `export_presets.cfg` and output to `builds/`.
