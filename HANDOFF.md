# Handoff

2026-12-25. The game is complete, from the title to the high scores: five stages, music, a SaveKey. Now it's being tuned, by what Jason says after
playing it:

1. One paddle steered and the other's button was the gas. Now the wheel that's turned steers, and either button is the gas.
2. The music didn't suit a racing game; the paddle took too much turning; passing in a bend was next to impossible. New player and songs, full lock in 21 lines,
   gentler bends. Then: "paddle feels much better", "overall this is very good".
3. More steering to the right than the left; too easy; cars never changed lanes; a second car appeared beside one that was hit; the sky's edges flickered. Answers: a wider
   range for the paddle's centre; the tyres slide over `GRIP`; `change`; passed cars don't come back; `SKYWAIT`. `docs/ENGINE.md` explains them.
4. Left was still much slower than right; cars leaving the bottom of the screen appeared up at the horizon; the music should be louder. Left: over speed 32 (of 48), an
   `inc M_B+1` read the product back instead of what was written, and steering left was a tenth to a half as strong. The cars: the road's last corner can be `KMAX+2`, one past the end of `pt_xl`, `pt_xh`, `pt_nl` and `pt_nh`, so it wrote over the next one's first entry. Sound: `MUSIC_VOL` and `SFX_VOL` in
   `tools/music.py`, and the engine (`eng_v`) and the squeal are quieter.
   Then: "game play is getting better".
5. High score names couldn't be dialled in: the wheel's place was the letter, 3 lines each, and Jason's pot doesn't turn far enough one way for A to E. Now a lean steps through
   the letters, and 9 lines either side of the middle stop it (`ENT_DEAD`, `ENT_SLOW`, `ENT_FAST` in `src/game.asm`). **Not tried by Jason yet.**
6. Non-stop racing: a gate adds time and changes the scenery, without a pause. `load_step` in `src/track.asm`; `docs/ENGINE.md`, "Through a gate". The clock is `time` (a game's
   start) and `extra` (at each gate) in `tools/stages.py`, less 3 seconds a round. The stage clear screen has gone.
7. On the real console with the AstroCart, the sky went black or grey at a gate and the car stuck, though the game went on. What fits: bank switches in the middle of the picture cost
   display list interrupts, and nothing put the count of them right. One dropped on purpose in the emulator did much the same. Now switches are in `n_end` only, and the count mends itself
   (docs/ENGINE.md, "Bank switches on the AstroCart"). **Not yet tried on the console.**

## What has been checked, in the emulator

- `tests/drive.py`: the bot gets home on every stage, and with `--hands human` (sees 9 frames late, turns 2 lines a frame, half expects the
  bends) with 7 to 16 seconds left and never off the road. About 20 to 60 cars change lanes in a stage.
- `--tour 6 --hands human`: from the start through seven gates without a stop, with 18, 14, 14, 14, 13, 11 and 9 seconds left at them.
- Each stage's drive goes on through the gate, and then all of the cartridge's RAM that's the stage's is compared with its file: no byte is wrong.
  Every frame around the five gates was looked at by a script for flashes: none.
- `--how flat`: never lifting off the gas goes off the road on every stage, with crashes on Red Mesa, Pine Pass and Neon City. It's slower than lifting on every stage.
- `tests/balance.py`: the wheel is worth the same both ways, to a pixel, at five speeds, from four places the paddle might be when a game starts.
- The title's sky, over 80 frames in a row: no line of it changes.
- Late pictures (more than two frames): Palm Coast 10%, Red Mesa 5 to 8%, Pine Pass 15 to 17%, Night Drive 5 to 7%, Neon City 11 to 16%. The game keeps its speed when one is late.
- `--how off`: driving off the road crashes. `--how ram`: running into cars costs speed.
- `tests/flow.py`: title, a race, game over, a name, the score still there after a restart, with a paddle and with a joystick; SELECT; all
  five gates and on into the second round.
- `tests/lost.py`: the count of interrupts made wrong 57 times in each of two stages; right again within 3 frames, with the paddle's reading.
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
- About 80 bytes are left in the fixed bank.
