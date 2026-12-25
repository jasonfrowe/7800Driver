# Handoff

2026-12-24. The game is complete, from the title to the high scores: five stages, music, a SaveKey. Jason has played it twice, and what they said was:

1. One paddle steered and the other's button was the gas. Now the wheel that's turned steers, and either button is the gas.
2. The music was bad and didn't suit a racing game; the paddle took too much turning; getting round cars in a bend was next to impossible. Now there's a
   new player with new instruments and new songs, full lock takes 21 lines and not 45, and bends push three eighths as hard. **Jason hasn't tried
   this version yet.**

## What has been checked, in the emulator

- `tests/drive.py`: the bot gets home on every stage, and with `--hands human` (sees 9 frames late, turns 2 lines a frame, half expects the
  bends) with 10 to 17 seconds left, never off the road, and 16 bumps in all. With the old steering and bends it had 36.
- Late pictures (more than two frames) with that: Palm Coast 11%, Red Mesa 8%, Pine Pass 10%, Night Drive 4%, Neon City 12%. The game keeps its
  speed when one is late.
- `--how off`: driving off the road crashes. `--how ram`: running into cars costs speed.
- `tests/flow.py`: title, a race, game over, a name, the score still there after a restart, with a paddle and with a joystick; SELECT; all
  five stages and on into the sixth, where they start again.
- `tests/paddles.py`: either wheel, or neither, turned, with either button: that wheel steers and the car goes.
- The paddle, turned slowly by the emulator from end to end: the count follows it evenly, and full lock is within reach both ways.

## What hasn't

- **The paddle on a real console**: its direction, its range, how steady it is. By the circuit, clockwise charges sooner, and the game takes
  that as right. The emulator's own paddle goes the other way, so `tools/play.sh` reverses it, in a `cfg/` of its own. SELECT swaps it
  if that's wrong.
- **How it feels now**: the numbers are `LOCK` and the push in `drive` (`src/game.asm`), and `time` in `tools/stages.py`.
- **How the music sounds to a person.** It was recorded from the emulator and measured: the bass is in tune, and under 1% of it clips.
- The SaveKey on a real console. `$7A80-$7A9C` isn't reserved in AtariAge's list.
- PAL. The header says NTSC.

## Next

- Neon City's late pictures: profile it (`A7800_PROFILE`). `road` itself is the biggest part, then `sprite`.
- A browser version, like Mega Racer 7800's. js7800 has no paddle as far as this was looked into, so it would be the joystick's.
- About 750 bytes are left in the fixed bank.
