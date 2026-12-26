# Language Arena

![](./assets/screenshots/gameplay.png)

A multiplayer language learning game built with LÖVE and LÖVE Potion, playable on PC and Nintendo Switch.

## Description

Language Arena is a competitive multiplayer game where players learn Chinese or Japanese characters while battling it out in an arena. Players can:
- Choose between Chinese or Japanese characters
- Move around the arena using controller input
- Collect boxes containing character meanings
- Punch other players to knock them back
- Score points by collecting boxes

## Requirements

### For PC (LÖVE):
- [LÖVE 12.0](https://love2d.org/) or later
- A game controller (Xbox, PlayStation, or Switch Pro Controller recommended)

### For Nintendo Switch (LÖVE Potion):
- [LÖVE Potion](https://lovebrew.org/)
- A Nintendo Switch with homebrew access
- A game controller (Switch Pro Controller recommended)

## Installation

### PC Version:
1. Download and install LÖVE 12.0 from [love2d.org](https://love2d.org/)
2. Clone this repository
3. Run the game by dragging the project folder onto the LÖVE executable

### Nintendo Switch Version:
1. Copy `dist/LanguageArena.nro` to `/switch/` on the SD card
2. Open the Homebrew Menu in full-memory mode: hold **R** while launching any installed game (LÖVE Potion will not start from the Album)
3. Connect the controllers, then pick Language Arena

## Controls

- **Left Analog Stick**: Move character (works with both Joy-Cons and Pro Controller)
- **A Button**: Jump
- **B Button (hold)**: Run
- **L Button**: Kick
- **Y Button**: Hear the word again
- **Start Button**: Back to the title (on the title: quit)
- **D-pad, A, B (Menus)**: Choose, confirm, back

### Controller Support
- Nintendo Switch Pro Controller
- Joy-Cons (attached or detached)
- Xbox Controller
- PlayStation Controller

Note: When using Joy-Cons, the left Joy-Con's analog stick controls movement. The game automatically detects whether you're using Joy-Cons or a Pro Controller and adjusts the controls accordingly.

## Game Features

- Multiplayer support for up to 4 players
- Dynamic character spawning
- Physics-based movement and combat
- Score tracking
- Colorful arena environment
- Character display billboard

## Development

This game is built using:
- LÖVE 12.0
- LÖVE Potion for Nintendo Switch support
- Lua programming language

### Project Structure
- `main.lua`: Entry point, game states and input
- `src/round.lua`, `src/hud.lua`, `src/voice.lua`: The word hunt, its display and its speech
- `src/systems/`, `src/components/`: The arena (Concord ECS)
- `src/assets.lua`, `src/text.lua`: Textures and baked text
- `assets/packed/`, `src/data/`: Generated, do not edit

### Building

| Command | Does |
| --- | --- |
| `python tools/build_assets.py` | Packs textures, text and word lists (needs Pillow) |
| `powershell -ExecutionPolicy Bypass -File tools/build_voice.ps1` | Records the words with Windows' Mandarin voice (needs ffmpeg) |
| `python tools/package.py path/to/lovepotion.nro` | `dist/LanguageArena.nro`, from LÖVE Potion 3.0.2 |
| `lovec . --dev` | Four scripted players play a minute, then performance and rules are checked |

To add words or a catalog, edit `tools/catalogs.json` and run all three build commands.

For speed on Switch, never call `love.graphics.newImage`, `newFont` or `print` while drawing: use `src/assets.lua` and `src/text.lua`.

## License

This project is open source and available under the MIT License.

## Credits

Created by [Your Name]

Word pictures in `assets/words/` are from [Noto Emoji](https://github.com/googlefonts/noto-emoji) (Apache License 2.0).

## Support

For issues and feature requests, please open an issue on the GitHub repository. 