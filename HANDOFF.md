# Handoff

2026-12-24. The game is complete, from the title to the high scores: five stages, music, a SaveKey. **It has only been run in the
a7800 emulator, by scripts and a bot, but for one try by hand.** That one couldn't be played: one paddle steered and the other's button
was the gas. Now the wheel that's turned steers, and either button is the gas. That fix has yet to be tried by hand.

## What has been checked, in the emulator

- `tests/drive.py`: the bot gets home on every stage, with 11 to 16 seconds left. No line of the screen runs out of DMA time.
- Late pictures (more than two frames), of about 1,600 a stage: Palm Coast 9%, Red Mesa 6%, Pine Pass 8%, Night Drive 4%, Neon City 16%. The
  game keeps its speed when one is late.
- `--how off`: driving off the road crashes. `--how ram`: running into cars costs speed.
- `tests/flow.py`: title, a race, game over, a name, the score still there after a restart, with a paddle and with a joystick; SELECT; all
  five stages and on into the sixth, where they start again.
- `tests/paddles.py`: either wheel, or neither, turned, with either button: that wheel steers and the car goes.
- The paddle, turned slowly by the emulator from end to end: the count follows it evenly, and full lock is within reach both ways.

## What hasn't

- **The paddle on a real console**: its direction, its range, how steady it is. By the circuit, clockwise charges sooner, and the game takes
  that as right. The emulator's own paddle goes the other way, so `tools/play.sh` reverses it, in a `cfg/` of its own. SELECT swaps it
  if that's wrong.
- **How it feels.** The times, the push in bends, the traffic and the steering's 1.5 are guesses that a bot is happy with. The bot sees the
  bend's exact size and never tires, so people may want more time.
- How the music and effects sound: no one has listened to them.
- The SaveKey on a real console. `$7A80-$7A9C` isn't reserved in AtariAge's list.
- PAL. The header says NTSC.

## Next

- Play it. Then tune: `time` and the bends in `tools/stages.py`; the push, brakes and top speed in `drive` (`src/game.asm`).
- Neon City's late pictures: profile it (`A7800_PROFILE`). `road` itself is the biggest part, then `sprite`.
- A browser version, like Mega Racer 7800's. js7800 has no paddle as far as this was looked into, so it would be the joystick's.
- About 1,300 bytes are left in the fixed bank.
