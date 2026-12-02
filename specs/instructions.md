
# Project: Ashen Kingdom

A third-person Souls-like action RPG built in Godot 4.

## Technology
- Godot 4.7.x (standard build, not .NET)
- GDScript
- 3D
- Compatibility renderer (OpenGL 3.3)
- Windows PC
- Target hardware: AMD Ryzen 3 5300U, integrated Radeon graphics, 16 GB RAM

## Game direction
Inspired by the mechanics of Dark Souls Remastered.
All names, characters, levels, story and art are original. Do not copy them from any existing game.

Core mechanics:
- Third-person movement
- Lock-on targeting
- Stamina-based combat
- Dodge rolling
- Blocking
- Sword combat
- Enemy AI
- Bonfires and checkpoints
- Souls currency
- Boss encounters

## Build order
Build one feature at a time, in this order. Do not start a feature until the previous one is done.

1. Player movement and third-person camera
2. Lock-on targeting
3. Stamina component
4. Dodge roll
5. Sword attack (light attack first)
6. Health component and damage (hitbox / hurtbox)
7. Blocking
8. Basic enemy AI
9. Death and respawn
10. Bonfires and checkpoints
11. Souls currency (drop on death, recover)
12. Boss encounter

## Assets
- No character models or animations yet.
- Use placeholder meshes (capsules, boxes) until real assets exist.
- Drive combat timing (attack windows, roll i-frames) with exported timer values, not animation events, until animations exist.

## Conventions

Folder layout:
```
res://
  scenes/      # .tscn files, grouped by feature (player/, enemies/, world/, ui/)
  scripts/     # .gd files, mirroring scenes/
  components/  # reusable component scenes and scripts (health, stamina, hitbox)
  resources/   # custom Resource scripts and .tres data
  assets/      # models, textures, audio
  tests/       # manual test scenes
```

Naming:
- Files and folders: snake_case (`stamina_component.gd`)
- Classes: PascalCase via `class_name`
- Signals: past tense snake_case (`stamina_depleted`, `died`)

Input actions (Project Settings > Input Map):
- `move_forward`, `move_back`, `move_left`, `move_right`
- `camera_left`, `camera_right`, `camera_up`, `camera_down` (gamepad right stick); mouse handled in code
- `lock_on`, `dodge` (tap = roll, hold = sprint), `attack_light`, `attack_heavy`, `block`, `interact`

Physics layers:
1. world
2. player
3. enemy
4. player_hitbox
5. enemy_hitbox
6. interactable

## Architecture rules

1. Use modular, component-oriented architecture.
2. Keep player movement separate from combat.
3. Use signals for loosely coupled communication.
4. Use custom Resources for reusable game data.
5. Avoid unnecessary global state.
6. Use typed GDScript wherever practical.
7. Prefer composition over deep inheritance.
8. Keep scenes reusable.
9. Avoid unnecessary abstractions.
10. Do not introduce dependencies without justification.

## AI development rules

Before implementing a new feature:
1. Explain the intended implementation.
2. List required scenes, nodes and scripts to create or modify.
3. Provide complete, compatible code.

After implementing a feature:
1. Explain how to test it.
2. List edge cases and any known limits.
3. Never silently change unrelated systems.

For small changes and bug fixes, skip the plan and give a short summary plus test steps.

## Definition of done
A feature is done when:
- It runs without errors or warnings in the Godot debugger.
- It has a manual test scene in `res://tests/` or works in the main test level.
- The test steps given after implementation pass.

## Important

Do not build multiple features simultaneously.

Do not assume node paths or animations exist.
Ask for the actual scene hierarchy when necessary.

Prioritize working, understandable code
over premature optimization.
