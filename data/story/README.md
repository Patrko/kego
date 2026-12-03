# Story script format

One file per chapter. Lines are run top to bottom.

```
// comment
kego: Normal line of dialogue.
kego(angry): Line with an expression (normal, angry, sad, happy, hurt, shout, closed).
A line with no "speaker:" is narration.
```

Speakers are ids from `data/characters.json` or `data/fighters.json`.
Use plain ASCII only: letters, numbers and `. , ! ? ' " : ; - + / ( ) % * = < > # &`. The self-test reports any missing glyphs.

## Commands

| Command | Meaning |
|---|---|
| `@chapter 3 \| Title` | Chapter title card |
| `@bg gym` | Background (see `Art.BACKGROUNDS`) |
| `@music fight` / `@stopmusic` | Music (see `Sfx.SONGS`) |
| `@show id left [pose] [left/right]` | Show a character. Positions: farleft, left, center, right, farright, or a number |
| `@hide id` / `@hide all` | Remove a character |
| `@pose id pose` | Change pose (idle, stand, talk, arms_crossed, sad, kneel, down, victory, point, ...) |
| `@move id right [speed]` | Walk to a position. Speed over 110 uses the run pose |
| `@letterbox on` / `@letterbox off` | Cinema bars for cutscenes |
| `@anim id kind` / `@stopanim [id]` | Loop an animation: bag, shadow, rope, run, pushup, mitts, sweep, lift, carry, cheer, wrap, paint, slip, guard, combo, cane, think |
| `@prop id name` / `@prop id none` | Give a character a prop: bag, rope, broom, barbell, beam, cane, tape, paint |
| `@scroll 40` / `@scroll 0` | Scroll the background (for running scenes) |
| `@face id left` | Turn around |
| `@title TEXT` | Big caption for 2.6 seconds |
| `@wait 1.5` | Pause |
| `@shake 4` / `@flash #ff0000` / `@sfx bell` | Effects |
| `@fight enemy_id [rounds=3] [loss_ok] [scripted] [loss_time=40] [tutorial] [player=daro] [bg=x] [music=y]` | Fight. `loss_ok`: the story continues even if you lose. `scripted`: a fight you're meant to lose |
| `@training bag/rope/mitts` | Training minigame |
| `@choice` then `> Option text \| label` lines | Player choice; jumps to `@label label` |
| `@label name` / `@goto name` | Jump |
| `@flag name` / `@unflag name` / `@if name label` / `@ifnot name label` | Flags. Fights set `won_<id>` or `lost_<id>` |
| `@reward gp 100` | Give Grit Points |
| `@unlock tech counter` | Unlock a technique (see `Game.TECH_INFO`) |
| `@end` | Chapter complete, go to the gym |
| `@credits` | Roll the ending |

## Side stories

Side story files (`side_*.txt`) are listed under `"side"` in `data/chapters.json` with the chapter they unlock after. They play from the gym menu and give 60 GP once.

## Arabic

Each story file can have a translation in `ar/` with the same name. It lists, in the same order as the English file: every dialogue line (`speaker: text`), every narration line, every `> option` text, and every `@chapter` / `@title` line. Commands stay out of it. The self-test checks the counts and speakers.
