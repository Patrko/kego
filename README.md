# KEGO

**No Spark. Just fists.**

A 2D pixel art boxing game with a full story, made in Godot 4.

Thirty years ago the Flare gave nine out of ten people a superpower, called a Spark. Kego got nothing. He's a "Blank." All he wants is to be a pro boxer like his father, Daro "The Lantern", in a world where every ring belongs to the super-powered Arc League.

Game by **Patrko**.

## Play

- **Windows:** download `Kego.exe` from the [latest release](https://github.com/Patrko/kego/releases/latest) and run it.
- **Android:** download `Kego.apk` from the release and install it (allow "install unknown apps").
- **Browser:** play at [patrko.github.io/kego](https://patrko.github.io/kego/).
- **From source:** install [Godot 4.7](https://godotengine.org/download) (standard, not .NET), import `project.godot`, press **F5**.

The game has English and Arabic (Settings > Language).

## Controls

| Action | Keyboard | Gamepad |
|---|---|---|
| Move | A / D or arrows | D-pad / left stick |
| Guard | Hold **back** (away from enemy) | Hold back |
| Low guard | Back + Down | Back + Down |
| Duck | Hold Down | Down |
| Jab / Cross / Hook | J / K / L | X / Y / B |
| Uppercut | Up + L | Up + B |
| Body blow | Down + K | Down + Y |
| Overhand | Up + K | Up + Y |
| Liver shot | Down + L | Down + B |
| Slip dash (dodge) | Space | A |
| Special (Lantern Rush / Father's Cross) | I | RB |
| Iron Focus | O | LB |
| Pause | Esc | Start |
| Skip dialogue | Hold Tab | RB |
| Fullscreen | F11 or Alt+Enter | |

On phones and tablets, touch buttons show up in fights (stick on the left, punches on the right).

**Parry:** guard just before a punch lands. Your next punch does 1.8x damage.

**Combos:** chain punches in the right order for bonus damage. The Combo Book in the gym lists every route. Spamming one punch loses damage, and the CPU starts blocking it.

## What's in the game

- **Story mode:** a prologue, 12 chapters and an epilogue, with story choices and training montages. The ending is bittersweet: good, but not happy.
- **Side stories:** 6 short stories about Tess, Tomo, Rook, Mina, Nori and Bram. They unlock as the story goes on.
- **Fighting:** rounds, stamina, guard/parry/duck/slip, combo routes, specials, knockdowns. Enemies use Sparks: fire, ice, lightning, teleport, gravity, clones, stone skin, healing, booster surges.
- **Gym (between chapters):** 3 training minigames, a gear shop (heavy bag rhythm, jump rope, mitt drills), 5 upgradeable stats, a sparring board with 31 rematches.
- **BOT FIGHT:** Versus (you vs a bot), Watch (bot vs bot), Survival (how many in a row?) and Training. Kego, Patrko and Alien are playable from the start. Fighters you beat in the story join the roster.
- **Gear Shop:** buy glove and shorts sets for Kego with GP. Each set gives a small bonus.
- **Jukebox:** play any song from the title screen.
- **Difficulty:** Easy / Normal / Hard, and an optional Assist retry after a loss.
- **Languages:** English and Arabic.
- Everything (art, music, sound effects) is generated in code. There are no image or audio files.

**How long it takes:** the main story is about 3.5 to 4 hours on Normal, including retries and training. Doing everything (all sparring wins, maxing stats, Versus) takes 5 hours or more.

## Updating the game (for developers)

The game is data-driven, so most updates don't need engine code:

| Want to... | Edit |
|---|---|
| Add or change story lines | `data/story/*.txt` (format: `data/story/README.md`) |
| Add a chapter | Write a new `.txt` and add it to `data/chapters.json` |
| Add or rebalance a fighter | `data/fighters.json` (looks, stats, AI, powers) |
| Add a dialogue character | `data/characters.json` |
| Add a sparring rematch | `"sparring"` in `data/chapters.json` |
| Add music | `SONGS` in `scripts/autoload/audio.gd` |
| Add a background | `draw_bg()` in `scripts/autoload/art.gd` |

**Save files** have a version number. `Game.migrate()` in `scripts/autoload/game.gd` upgrades old saves, so players keep their progress after an update.

**Update notice:** set `github_repo` in `data/config.json` (for example `"owner/kego"`). When you publish a GitHub Release with a newer tag (for example `v1.1.0`), the title screen tells players an update is available.

**Release checklist:**
1. Bump `VERSION` in `scripts/autoload/game.gd` and `config/version` in `project.godot`.
2. Add a line to `CHANGELOG.md`.
3. Run the self-test (below).
4. Commit, tag `vX.Y.Z`, push, and create a GitHub Release.

### Self-test

```
Godot_console.exe --headless --path . -- --selftest
```

This checks every story script (speakers, fights, labels, missing font glyphs, text overflow) and simulates CPU-vs-CPU fights against every fighter, as a balance check.

```
Godot.exe --path . -- --shots <folder>
```

This saves screenshots of the main screens.

### Building

```
Godot_console.exe --headless --path . --export-release "Windows Desktop" builds/windows/Kego.exe
Godot_console.exe --headless --path . --export-release "Web" builds/web/index.html
Godot_console.exe --headless --path . --export-debug "Android" builds/android/Kego.apk
```

Android needs the Android SDK path set in Godot's Editor Settings.

### Arabic

UI strings live in `data/lang/ar.json`. Story translations live in `data/story/ar/`, one file per English story file, with the same lines in the same order. The self-test checks that the order and speakers match.

## Credits

- Game by **Patrko**
- Built with [Godot](https://godotengine.org/), with coding help from Claude
- Arabic font: Noto Sans Arabic (SIL Open Font License, `fonts/OFL.txt`)

## Project layout

```
scenes/Main.tscn          root scene
scripts/main.gd           screen switching + fades
scripts/autoload/         Art (pixel renderer), Data (content), Sfx (synth), Game (state/saves)
scripts/fight/            fighter.gd (combat rules), ai.gd (CPU brain)
scripts/screens/          title, story, fight, hub, training, versus, settings, ending
data/                     all content (JSON + story scripts)
```
