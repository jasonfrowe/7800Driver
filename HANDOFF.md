# Handoff

2026-12-28. The game is complete, from the title to the high scores: six stages, music, a SaveKey. Now it's being tuned, by what Jason says after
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
   the letters, and 9 lines either side of the middle stop it (`ENT_DEAD`, `ENT_SLOW`, `ENT_FAST` in `src/game.asm`). Jason hasn't said how that is.
6. Non-stop racing: a gate adds time and changes the scenery, without a pause. `load_step` in `src/track.asm`; `docs/ENGINE.md`, "Through a gate". The clock is `time` (a game's
   start) and `extra` (at each gate) in `tools/stages.py`, less a second or more from level 7 on (item 14). The stage clear screen has gone.
7. On the real console with the AstroCart, the sky went black or grey at a gate and the car stuck, though the game went on. What fits: bank switches in the middle of the picture cost
   display list interrupts, and nothing put the count of them right. One dropped on purpose in the emulator did much the same. Now switches are in `n_end` only, and the count mends itself
   (docs/ENGINE.md, "Bank switches on the AstroCart"). Jason, on the console, loaded over USB: "It's working
   well now". The SD card works too (2026-12-27).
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
   gate, or the test's driver, who bumps eight times a stage, stopped at the second.
12. Jason was at level 20 "and still going strong", with 15 to 18 s left at every gate: tune what a gate gives. It had been set by the test's driver, ten seconds a stage slower than Jason,
   and fell by only 3 a round. **The clock is now set from an empty road's times** (`drive.py --how clear`): 56, 62, 62, 57, 64 and 72 s from a standstill, 2.4 less through a gate. `extra` is that
   and 10, 8, 6, 4 and 2 s more for levels 2 to 6, then 8 less a round. By sums, traffic that costs 4 s a stage ends it on level 12, 6 s on level 10, 8 s on 7, 10 s on 6, and none at all
   on 15. Jason's about 6, from 17 s left on level 1. If bends, lengths or the top speed change, measure again.
13. Jason ran out of time on level 5, 133340 points, with 4 or 5 cars hit a level: by the sums (10 s a stage) it's level 6, and `--hands good` ends on 5 too. In the fog, cars were seen
   too soon to surprise: now from 4 segments, not 7, with the road as before (`HIDE` in `src/ram.asm`). The clock is as it was. Jason: "Okay. This is good."
14. From Jason's notes on the port: 8 s less a round came all at once on level 7, so nearly every game ended there, however well it was driven. Now a gate gives all of `extra` in the first round, and then
   `round * 3 + stage / 2 - 2` less (both as they are after the gate): 1 1 2 2 3 3 on levels 7 to 12, 4 4 5 5 6 6 on 13 to 18. By the sums of item 12, traffic that costs 4 s a stage ends it on level
   22 (it was 12), 6 s on 17 (10), 8 s on 11 (8), 10 s on 6 as before, and none at all on 30 (16). Not played on the console yet.
15. HARD, from the port (Jason: "great" there): SELECT on the title, which always shows the level, and `round` starts at 1, so the first stage is number 7. (SELECT used to turn the wheel's direction round. Jason: not needed, so
   that's gone from both cartridges. Its byte on the SaveKey stays, unused, so that old scores can still be read.) A difficulty switch was the port's idea, but the a7800 has it at A unless told otherwise. Palm Coast has seven cars from the second round on, not nine, on NORMAL too: 14 to 18% of its pictures
   are late now, and 25 to 44% were. One table of scores for both. Jason, on the console: "hard mode is good", and it's
   smooth enough. The title's words are plainer since: LEVEL: HARD, SELECT TO CHANGE.
16. In the fog the ground's top line flickered, as Jason had seen on the console: its colour was changed in the middle of the line. Now it waits for the next one's start (`n_row` in `src/main.asm`), with 32 cycles to spare
   on one side and 60 on the other. Jason: "the flicker is gone".
17. Jason: the effects are hard to hear over the music. Measured from the emulator (A-weighted), they were 4 to 8 dB under it. The music, drums and all, is 2.4 dB down and the effects are back at full
   level: passing cars and the tyres 2 to 3 dB under it, the crash level with it, the start and the gate over it. The engine's own level is as it was. `MUSIC_VOL`, `DRUM_VOL` and `SFX_VOL` in `tools/music.py` set
   the balance. Jason, on the console: "much better".

**So the one-player game's tuning is done for now.** The manual is `docs/MANUAL.md`: change it with the rules, the clock or the stages. Then came a two-player mode, a second
cartridge from the same source: see `docs/TWO_PLAYER.md`. `tools/build.py` makes both. Jason: head to head, traffic for each, a cartridge of its own. It can be
raced on all six roads, at 20 pictures a second. Jason: "works well", "lots of fun"; the bottom sky's colours flickered, and that's been put right (`tests/two_sky.py`).
Then shoving side by side ("seems fine. Let's keep it"), the best of three, a lighter blue car at night. Then the line between the halves flickered on the console, not in the
emulator, and the computer's car was unfair; both are better, and the computer is "for practice". Last, the players were swapped between the paddles (`PAD0`, `src/ram.asm`): turned round.
Then a time for each player at the gate, from the port: the second one home drives on for theirs. Jason asked for a clock that runs, and music on the title (it's the road's tune), and had no need of a button to skip the wait: RESET does. He asked for gates at the finish, too, and saw the computer's
screen tremble after it: both done. Jason, on the console: the gates look good, and the screen's steady. In the fog
the ground's top line flickered; it now waits for a line's start (`.now` in `n_row`). Jason: "fixed". Then the last from the port's list: HARD for the
computer's car, with PAUSE on the title. It drives by the players' rules (`docs/TWO_PLAYER.md`). Jason, on the console: 60 to 64 s
a race, too fast; make it 66 to 68. It paces itself by the clock now. Jason: "this is good". More times of Jason's, road by road, are to come.
Then the traffic both share (`docs/TWO_PLAYER.md`, `tests/two_cars.py`), so that shoving somebody into a car is fair. Jason, on the console: "this is very good and I'm happy with the results".
Then polish he asked for: a press after a race goes to the title and no further, and PAUSE there goes round player vs player, vs CPU (NORMAL) and vs CPU (HARD). Jason, on the console: "polish is good".
Then the best of seven, a screen for who won it, and 7800 DRIVER in big letters on the title. The screen's text comes from bank 6 at each new screen. Jason, on the console: "this is great. I don't see any problems".

The one-player game is in the browser: https://jasonfrowe.github.io/7800Driver/ (GitHub Pages, from every push to `main`) and https://jasonrowe.org/Atari7800/7800driver/ (kona, by hand: `CLAUDE.md`). It's
played with the arrow keys or a gamepad, by the joystick's code. Tried in headless Chrome: the title, HARD, a race, a gate with its new scenery, and RESET. High scores in the browser haven't been tried.

## What has been checked, in the emulator

- `tests/drive.py --hands human` (sees 9 frames late, turns 2 lines a frame, half expects the bends, lifts off for them): from a standing start, home on four stages, out of time on Red Mesa
  and Foggy Moor, never off the road, 3 to 10 bumps. In the fog it sees a car only when we do.
- `--tour 6`, non-stop: `--hands human` runs out on level 3 (with 2 s more a gate than now), `--hands good` on level 5, after 11, 10, 14 and 2 s left. On an empty road the clock comes out as the sums say, in
  the second round too.
- Each stage's drive goes on through the gate, and then all of the cartridge's RAM that's the stage's is compared with its file: no byte is wrong.
  Every frame around the six gates was looked at by a script for flashes in the sky: none.
- `--how flat`: never lifting off the gas runs out of time on every stage.
- Late pictures: none in the fog, 1 to 13% on the others, and 29% on Palm Coast in the second round, with nine cars.
- `tests/lost.py`: the count of interrupts made wrong 57 times in each of two stages; right again within 3 frames, with the paddle's reading.
- `tests/paddles.py`: either wheel, or neither, turned, with either button: that wheel steers and the car goes.
- The paddle, turned slowly by the emulator from end to end: the count follows it evenly, and full lock is within reach both ways.

## What hasn't

- **The paddle on a real console**: its direction, its range, how steady it is. By the circuit, clockwise charges sooner, and the game takes
  that as right. The emulator's own paddle goes the other way, so `tools/play.sh` reverses it, in a `cfg/` of its own.
- **To tune how it feels**: the numbers are `LOCK`, `GRIP` and `VMAX` (`src/game.asm`), how often cars change lanes (`.steady` there), and `time` in `tools/stages.py`.
- **How the music sounds to a person.** It was recorded from the emulator and measured: the bass is in tune, and under 1% of it clips.
- The SaveKey on a real console. `$7A80-$7A9C` isn't reserved in AtariAge's list.
- PAL. The header says NTSC.

## Next

- Palm Coast's late pictures: profile it (`A7800_PROFILE`). `road` itself is the biggest part, then `sprite`.
- Paddles in js7800 (`src/js/prosystem/Riot.js` has only joysticks), with the mouse or a gamepad's stick as the wheel. Then the two-player game could go in the browser too.
- 359 bytes are left in the fixed bank, and 39 in the two-player cartridge's (it was 2 and 58 before December 27): what runs once, when the power comes on, is in bank 6 now (`src/boot.asm`), where 4.5K more is free for such things.
  Jason has tried both cartridges on the console, loaded over USB and from the SD card: no issues. The songs and their tables are the biggest thing in the fixed bank, nearly 5K.
