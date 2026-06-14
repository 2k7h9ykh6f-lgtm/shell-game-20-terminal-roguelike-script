
# Terminal Roguelike Game 

A procedural dungeon crawler written entirely in Bash that runs directly inside a terminal window.

The game uses ANSI escape sequences, Bash arrays, and terminal input handling to implement a fully playable roguelike experience including enemies, items, leveling, and procedural dungeon generation.

------------------------------------------------------------
Project Overview
------------------------------------------------------------

This project explores the implementation of a terminal-based roguelike game using pure Bash scripting.

The game demonstrates how a complex interactive system can be built using only shell scripting and standard Unix terminal capabilities.

The system includes:

- procedural dungeon generation
- turn-based combat mechanics
- enemy AI
- inventory and item systems
- fog-of-war / field-of-view mechanics
- shops and equipment upgrades

The goal of the project is to explore systems programming concepts, terminal rendering, and game mechanics implemented using Bash.

## System Architecture

The game operates entirely inside the terminal and is structured around several core components:

| Component | Role |
|----------|------|
| Bash Script | Main game logic and game loop |
| ANSI Escape Codes | Terminal rendering and colors |
| Bash Arrays | Map, enemy, and inventory storage |
| Random Generation | Procedural dungeon creation |
| Terminal Input | Player controls and actions |

The game loop continuously renders the dungeon, processes player input, updates enemy behavior, and applies game mechanics such as combat and item interaction.

------------------------------------------------------------
Game Mechanics
------------------------------------------------------------

Combat occurs when the player moves into an enemy tile.

Features include:
- weapon-based damage
- random damage variation
- critical hits
- enemy knockback mechanics
- wall collision damage

------------------------------------------------------------
Leveling System
------------------------------------------------------------

The player gains experience points by defeating enemies.

Each level-up provides:
- increased maximum health
- increased base damage
- increased XP requirement for the next level

------------------------------------------------------------
Shops
------------------------------------------------------------

Every five dungeon levels the player encounters a merchant.

Available items include:
- Potions (healing)
- Magic Scrolls
- Weapon upgrades

------------------------------------------------------------
Field of View
------------------------------------------------------------

The game implements a radius-based field-of-view system.

The player can only see tiles within a certain distance.

Previously discovered tiles remain visible but appear dimmed, creating a fog-of-war effect.

## Controls

| Key | Action |
|-----|-------|
| W | Move Up |
| A | Move Left |
| S | Move Down |
| D | Move Right |
| P | Use Potion |
| M | Cast Magic Scroll |
| Q | Quit Game |

## Game Elements

| Symbol | Meaning |
|--------|--------|
| `@` | Player |
| `g` | Goblin |
| `O` | Ogre |
| `!` | Potion |
| `?` | Magic Scroll |
| `$` | Gold |
| `†` | Weapon |
| `>` | Stairs |
| `#` | Wall |
| `.` | Floor |

------------------------------------------------------------
Repository Structure
------------------------------------------------------------
```
terminal-roguelike-script/
├── README.md
├── LICENSE
├── .gitignore
│
├── src/
│   └── game.sh
│
└── assets/
    └── game.gif
```
------------------------------------------------------------
Installation
------------------------------------------------------------

Clone the repository:
```bash
git clone https://github.com/vladciolacu17/terminal-roguelike-bash.git
cd terminal-roguelike-bash
```
Make the script executable:
```bash
chmod +x src/game.sh
```
------------------------------------------------------------
Running the Project
------------------------------------------------------------

Start the game with:
```bash
./src/game.sh
```
The game will launch directly in the terminal.

------------------------------------------------------------
Demo
------------------------------------------------------------

Animated gameplay preview:

![Demo](assets/game.gif)

------------------------------------------------------------
Future Improvements
------------------------------------------------------------

Possible future improvements include:

- additional enemy types
- improved enemy AI
- larger procedural dungeon maps
- additional item types
- boss enemies
- sound support via terminal beeps
- save/load game functionality

------------------------------------------------------------
Author
------------------------------------------------------------

Vlad-Stefan Ciolacu<br>
GitHub: https://github.com/vladciolacu17

------------------------------------------------------------
License
------------------------------------------------------------

MIT License
