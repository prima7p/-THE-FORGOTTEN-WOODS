# Changelog — FORESTBOUND: THE FORGOTTEN WOODS

## [1.0.0] - 2026-12-26
### Added
- **Phase 1 — Project Setup**: Configured Godot 4.4 project (1280×720, 60 FPS, GL Compatibility), modular folder architecture, `GameManager`, `AudioManager`, `SaveManager`, `DataRegistry`, and animated 3D Main Menu with Settings modal.
- **Phase 2 — Characters & Forgotten Woods**: Built procedural 3D low-poly chibi character rigs & keyframe/tween animator (`idle`, `walk`, `attack`, `skill`, `hit`, `death`) for Mira, Elowen, Rowan, Mushroom Slime, Forest Goblin, Shadow Cat, and Ancient Mushroom Boss. Built 6-area 3D Forgotten Woods map with river shader, Wooden Bridge, glowing mushrooms, fireflies, Forest Shrine, treasure chests, roaming encounters, and 45° Isometric 3D Camera.
- **Phase 3 — 15×15 Grid System**: Implemented `GridManager`, `GridTile` with pulsing shader highlights, and `AStarPathfinder` supporting obstacle detection, unit occupancy blocking, movement/attack range calculation, AoE previews, and live path preview before confirmation.
- **Phase 4 — Turn-Based Combat & Skills**: Implemented `BattleManager`, `TurnManager`, `ActionManager` (Move, Attack, Skill, Item, Wait, Undo, End Turn), `CombatSystem`, `DamageCalculator` (`max(1, Attack - Defense)` + crits + shield mitigation), `StatusEffect`, and all character & enemy skills.
- **Phase 5 — Enemy AI**: Built Finite State Machine (`EnemyAI`) with archetype-specific targeting, A* pathing, skill selection, and multi-pattern Boss behavior (`Spore Nova`, `Root Bind`, `Mycelium Regen`).
- **Phase 6 — UI & Progression**: Implemented full Battle HUD (Character Panel, Turn Order, Action Bar, Skill & Item Menus, Enemy Inspector, Battle Log, Victory/Defeat Result screen), Exploration HUD & Equipment/Quest modal, EXP/Level-Up/Skill Unlock system, and JSON Save/Load.
- **Phase 7 — Polish**: Synthesized 14 custom WAV audio tracks (Menu/Forest/Battle/Boss BGM, Forest Ambient, footsteps, attacks, magic, damage, heal, UI, level up, victory, defeat) and 3D VFX (fireball, healing pillar, slash arcs, shield domes, spore nova, floating 3D damage numbers).
- **Phase 8 — Testing & Export**: Added automated headless Godot verification suite (`tests/run_tests.gd`) covering all core systems and configured Windows 64-bit export.
