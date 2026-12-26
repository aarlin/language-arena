# Language Arena

![](./assets/screenshots/gameplay.png)

A multiplayer language learning game built with LÖVE and LÖVE Potion, playable on PC and Nintendo Switch.

## Description

A lane runner for learning Chinese. A word is spoken and shown, pictures come down a seven-lane railway. Two to four of them match the word; run into those and avoid the rest. Runners can share a lane and its pictures, or kick each other out of it, or into a train.

- 1 to 4 players on one screen; computer rivals fill the empty places
- Word catalogs: Animals, Colors, Everyday Items
- Right picture +10, wrong picture -5, hitting anything else -5 and a stumble
- Jump over striped barriers, logs and poop; roll under the hanging signs
- Go around trains. Oncoming ones flash a warning and sound a horn; parked ones with a ramp can be run over, with a bonus picture on the roof
- A race lasts 90 seconds and speeds up as it goes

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

| Action | Controller | Keyboard (PC) |
| --- | --- | --- |
| Change lane | D-pad or left stick | Left / Right |
| Jump (clears low barriers, logs, poop and pictures, and dodges kicks) | B, X or Up | Up or Space |
| Roll (clears hanging signs; in the air, drops straight down) | Down | Down |
| Kick left / right (3 second cooldown; the boot above each runner lights up when it is ready) | L or Y / R or A | Q / E |
| Hear the word again | - | Tab |
| Pause | + | Esc |
| How to play (from the title, the join screen or a paused race) | X | X |
| Menus: confirm / back | A / B | Enter / Backspace |

Other runners never block you: you can always move into their lane. A kick hits someone in your lane or the next one on that side, and knocks them one lane over. If a train is there, they crash. A landed kick also takes 3 of their points.

When a rival in reach can be kicked, the button to press appears at your feet, pointing at them. A blue bubble means they were just kicked and are safe for a moment.

## Development

This game is built using:
- LÖVE 12.0
- LÖVE Potion for Nintendo Switch support
- Lua programming language

### Project Structure
- `src/app.lua`: Input, screen scaling and scene switching
- `src/scenes/`: Title, how to play, word catalogs, joining, race, results
- `src/race/`: The rules (`match`, `runner`, `course`, `cpu`), which draw nothing, and `view`, `runner_view`, `kick_demo`, `trains`, `projection` and `hud`, which do
- `src/prompts.lua`: Which button does what, and the colored button badges
- `src/assets.lua`, `src/text.lua`, `src/sounds.lua`, `src/voice.lua`: Textures, baked text and audio
- `constants.lua`: Speeds, cooldowns and scores to tune
- `assets/packed/`, `src/data/`: Generated, do not edit

### Building

| Command | Does |
| --- | --- |
| `python tools/build_assets.py` | Packs textures, text and word lists (needs Pillow) |
| `python tools/build_sounds.py` | Synthesizes the sound effects |
| `powershell -ExecutionPolicy Bypass -File tools/build_voice.ps1` | Records the words with Windows' Mandarin voice (needs ffmpeg) |
| `python tools/package.py path/to/lovepotion.nro` | `dist/LanguageArena.nro`, from LÖVE Potion 3.0.2 |
| `lovec . --dev` | Checks the rules, then scripted players run a full race through the menus |

To add words or a catalog, edit `tools/catalogs.json` and run the asset, voice and package commands.

For speed on Switch, never call `love.graphics.newImage`, `newFont` or `print` while drawing: use `src/assets.lua` and `src/text.lua`.

## License

This project is open source and available under the MIT License.

## Credits

Created by [Your Name]

Word pictures in `assets/words/` are from [Noto Emoji](https://github.com/googlefonts/noto-emoji) (Apache License 2.0).

## Support

For issues and feature requests, please open an issue on the GitHub repository. 