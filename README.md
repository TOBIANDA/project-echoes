# PROJEKT: EKHOS

> "If the world lost its voice, would you give everything you have in return for the First Voice?"

Welcome to the year 3XXX. Civilization is toast, money has lost all meaning, and no one remembers how to talk properly. To survive (and maybe track down the legendary First Voice), you have to go back to basics: trade scrap and negotiate to the beat.

Built in Godot 4.7 for **Gamevidia by Arkavidia 11.0** (Theme: *Back to Basic*).

**Play on itch.io:** https://diznuths.itch.io/projekt-ekhos  
*(Available on Windows and HTML5. The downloadable Windows build is recommended for tighter audio timing.)*

## Features

- 4 distinct NPCs to barter with, each with their own personality and reactions.
- 5 collectible trade items along the road to the First Voice.
- Comic-strip intro and ending storytelling.
- Bold Haggle Mode for players who beat the game and want tougher, harder-to-please traders.
- Original voice acting recorded directly by the development team for every NPC.

## How to Play

1. **Tap on the beat:** Match the vocal rhythm during negotiations to build trust and swing the haggle bar in your favor.
2. **Seal the deal:** Reach the deal threshold before the track ends, or walk away empty-handed.
3. **Learn in-game:** A full interactive tutorial walks you through the mechanics on your first run.

### Controls

| Input | Action |
| :--- | :--- |
| `A`, `S`, `D`, `F` | Match vocal beat notes during negotiation |
| `R` | Instant retry |
| Mouse | Navigate the marketplace and select traders |

## Running Locally

### Requirements

- [Godot Engine 4.7](https://godotengine.org/) (GL Compatibility renderer)

### Quick Launch (Windows)

```bash
git clone https://github.com/TOBIANDA/project-echoes.git
cd project-echoes
```

- Double-click `Play Echoes.cmd` to launch the game directly.
- Double-click `Open Editor.cmd` to open the project in Godot Editor.
- Or import `project.godot` manually in Godot 4.7 and press `F5` (main scene: `res://scenes/main.tscn`).

## Project Structure

```text
project-echoes/
├── scenes/        # Main Godot scene (main.tscn)
├── scripts/       # Core GDScript systems (rhythm clock, input evaluator, negotiation, UI widgets)
├── data/          # NPC and negotiation definitions (npcs.json)
├── assets/        # Art, audio, comic panels, and UI assets
├── tools/         # Helper launcher and audio/asset utilities
└── project.godot  # Godot 4.7 project configuration
```

## Credits

### Development Team

- **Muhammad Fatih Alhakim** - Artist
- **Raiva Nadia Hanny Handoko** - Artist
- **Aurelia Callysta Mamahit** - Designer
- **Dave Carnegie Ongsah** - Designer
- **Tobias Andra Valentino** - Engineer

Every NPC is voiced directly by the development team.

### Audio Credits

- *"Fanfare for Space"* by Kevin MacLeod (incompetech.com), licensed under Creative Commons: By Attribution 4.0 License.
- Additional background music and sound effects from Pixabay.
- Additional sound effects from Zapsplat.
