# Handoff

2026-12-25. The game is complete, from the title to the high scores: six stages, music, a SaveKey. Now it's being tuned, by what Jason says after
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
   (docs/ENGINE.md, "Bank switches on the AstroCart"). Jason, on the console, loaded over USB: "It's working
   well now". The SD card hasn't been tried.
8. Jason finished all five stages at the first try, with 120620: the bends didn't look hard, crashes were rare, and it hardly got harder. Now bends look twice as sharp and the hard ones
   tighten, up to 127; sliding points the nose into the bend and goes on into the signs; lifting off slows it twice as fast; and cars change lanes from 2 (stage 1) to 14 (stage 5)
   times in 256 steps, where it was 2 to 6. Then: "skidding and corners are a bit better now", but still beaten at the first try.
9. Jason: cars hardly change lanes, "maybe once off in the distance"; wants left, right, left, right on later stages, and a stage in fog with headlights. Most changes were too far off to see:
   now they're 5 to 16 segments ahead, 12 to 32 in 256 steps, and mostly into our way. Bends ease faster, and Pine Pass, Night Drive and Neon City have runs of them. Foggy Moor is the new
   stage 4 (docs/ENGINE.md, "Fog").
10. Jason got to stage 8 at the first try, 190960: "we need more traffic and cars need to change lanes more often". The count of changes had flattered itself, with cars a few pixels wide:
   nearer than 9 segments there were 17 to 25 a stage. Now 43 to 64: six to nine cars that come back sooner, and changes up to 2 segments ahead. 4 seconds more at the start and 5 at each
   gate pay for the traffic. The next step is taken while a picture waits, to have the time to draw it all (docs/ENGINE.md, "Two frames").
11. Jason got to stage 7, and the clock ended it: a bump and a crash should take longer to get over, a crash the longest; more lane changes on later stages; "we want the player active on the
   paddles (think of Kaboom!)". A bump now costs 2.2 s (it was 1.0) and a crash 5.4 s (3.2), measured on a straight: `HURT` and `CRASHED` in `src/ram.asm`. What kept changes down wasn't the
   chance but the second each took, so cars cross faster as well (`cstep`): 60 to 102 changes a stage near us, 76 to 147 in the second round. 3 seconds more at the start and 5 at each
   gate, or the test's driver, who bumps eight times a stage, stopped at the second. **Not tried by Jason yet.**

## What has been checked, in the emulator

- `tests/drive.py --hands human` (sees 9 frames late, turns 2 lines a frame, half expects the bends, lifts off for them): from a standing start, home on four stages with 2 to 7 s left, and just out of time on Red Mesa and
  Foggy Moor (a real game brings seconds along to those), never off the road, 3 to 11 bumps. `--round 2`: home on all but Red Mesa. **It knows where cars are in the fog, so it says nothing of how hard that is for a person.**
- `--tour 6 --hands human`: non-stop, with 7, 4, 4, 1 and 5 seconds left at the first five gates; the run ends before the sixth.
- Each stage's drive goes on through the gate, and then all of the cartridge's RAM that's the stage's is compared with its file: no byte is wrong.
  Every frame around the six gates was looked at by a script for flashes in the sky: none.
- `--how flat`: never lifting off the gas runs out of time on every stage.
- Late pictures: none in the fog, 1 to 13% on the others, and 29% on Palm Coast in the second round, with nine cars.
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

- Palm Coast's late pictures: profile it (`A7800_PROFILE`). `road` itself is the biggest part, then `sprite`.
- A browser version, like Mega Racer 7800's. js7800 has no paddle as far as this was looked into, so it would be the joystick's.
- **No bytes are left in the fixed bank**: make room before adding anything.
