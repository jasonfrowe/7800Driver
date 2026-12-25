# Handoff

2026-12-25. The game is complete, from the title to the high scores: five stages, music, a SaveKey. Now it's being tuned, by what Jason says after
playing it:

1. One paddle steered and the other's button was the gas. Now the wheel that's turned steers, and either button is the gas.
2. The music didn't suit a racing game; the paddle took too much turning; passing in a bend was next to impossible. New player and songs, full lock in 21 lines,
   gentler bends. Then: "paddle feels much better", "overall this is very good".
3. More steering to the right than the left; too easy; cars never changed lanes; a second car appeared beside one that was hit; the sky's edges flickered. **Jason hasn't
   tried the answers to these yet**: any paddle position from 49 to 136 lines can be the centre (it was 78 to 122, and beyond that the car pulled to one side: the
   likely cause, not one seen on Jason's paddle); the tyres slide over `GRIP`; `change`; passed cars don't come back; `SKYWAIT`. `docs/ENGINE.md` explains them.

## What has been checked, in the emulator

- `tests/drive.py`: the bot gets home on every stage, and with `--hands human` (sees 9 frames late, turns 2 lines a frame, half expects the
  bends) with 5 to 9 seconds left and never off the road. 22 to 65 cars change lanes in a stage.
- `--how flat`: never lifting off the gas goes off the road on every stage, with crashes on Red Mesa and Neon City. It's no quicker than lifting, but on Palm Coast,
  the easy one.
- `tests/balance.py`: the wheel is worth the same both ways, to a pixel, from four places the paddle might be when a game starts.
- The title's sky, over 80 frames in a row: no line of it changes.
- Late pictures (more than two frames): Palm Coast 10%, Red Mesa 5%, Pine Pass 11%, Night Drive 4%, Neon City 10%. The game keeps its speed when one is late.
- `--how off`: driving off the road crashes. `--how ram`: running into cars costs speed.
- `tests/flow.py`: title, a race, game over, a name, the score still there after a restart, with a paddle and with a joystick; SELECT; all
  five stages and on into the sixth, where they start again.
- `tests/paddles.py`: either wheel, or neither, turned, with either button: that wheel steers and the car goes.
- The paddle, turned slowly by the emulator from end to end: the count follows it evenly, and full lock is within reach both ways.

## What hasn't

- **The paddle on a real console**: its direction, its range, how steady it is. By the circuit, clockwise charges sooner, and the game takes
  that as right. The emulator's own paddle goes the other way, so `tools/play.sh` reverses it, in a `cfg/` of its own. SELECT swaps it
  if that's wrong.
- **How it feels now**: the numbers are `LOCK`, `GRIP` and `VMAX` (`src/game.asm`), how often cars change lanes (`.steady` there), and `time` in `tools/stages.py`.
- **How the music sounds to a person.** It was recorded from the emulator and measured: the bass is in tune, and under 1% of it clips.
- The SaveKey on a real console. `$7A80-$7A9C` isn't reserved in AtariAge's list.
- PAL. The header says NTSC.

## Next

- Neon City's late pictures: profile it (`A7800_PROFILE`). `road` itself is the biggest part, then `sprite`.
- A browser version, like Mega Racer 7800's. js7800 has no paddle as far as this was looked into, so it would be the joystick's.
- About 530 bytes are left in the fixed bank.
