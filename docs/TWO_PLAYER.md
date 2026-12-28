# Two players

A race, head to head, on a split screen: `python3 tools/build.py` makes `build/7800_Driver_2P.a78`, a cartridge of its own, beside the one-player one (`--two`: only this). The first through the gate wins,
or the first to be 200 segments ahead. Each has a paddle of the one pair in the left port, and sees the other's car and the same traffic.

![Two players](two_player.png)

Jason has played it: "very impressive and works well", "really good and lots of fun". On the real console, too. The bottom sky's colours bounced, which is put right. The shove: "seems fine. Let's keep it".
The line between the halves flickered, and the computer's car was "obviously unfair". After
changes to both: "the black line is better", "the computer is probably fine. It's for practice". The players were swapped, and that's been turned round: not tried by Jason yet.

## Playing it

- The title is the road itself, under the name in big letters. **SELECT** changes the road (six of them), and its tune plays.
- **Press your button** with the wheel in the middle: that starts 3, 2, 1. The other player has until GO to press theirs. If they don't, where their wheel is at GO is the middle.
  Against the computer, the first to press has their own car and the other button does nothing.
- Player 1's car is red, in the top half; player 2's is blue, in the bottom half. Traffic is yellow. A car the computer drives says COMPUTER.
- Player 1 has the paddle at INPT1 with the button at SWCHA's bit 6, as on Jason's console: the other way round, the players were swapped. `PAD0` and `PAD1` in `src/ram.asm` say so.
  (The emulator calls that one the second.)
- Into the back of the other car: a bump, as any other, and it gives them a push.
- **Side by side you shove each other** across the road, each 3 to 10 pixels in the first step and less in each after it: the harder for how far the other's wheel is turned towards you. It costs no speed.
- A wreck, or a car that's slower than 50 km/h, can be driven through from behind, or nobody could get away from it.
- **PAUSE** on the title goes round PLAYER VS PLAYER (as it is when the power comes on), PLAYER VS CPU (NORMAL) and PLAYER VS CPU (HARD): `hard` is 2, 0 and 1. It used to change only the computer's level, and the computer
  drove for whoever hadn't pressed by GO; Jason wanted it more obvious.
- **The computer's car**, on NORMAL, goes by the same rules: it slows down for bends, sees some cars too late and bumps into them, or into you, and can be shoved. It's slower when it's ahead and a little faster when it's behind,
  so that the race is close, but never as fast as you can go (`ai`, and its numbers `AI_`..., in `src/two.asm`).
- **On HARD** it has a wheel and the gas, and nothing else: `ai` sets `steer` and `joy`, and then `drive` does with them what it does with a player's, tyres, slides, scenery and all. It isn't slowed when it's ahead
  of you, or helped when it's behind. It lifts off for the sharpest bend within 7 segments (`AI_BEND`), sooner with traffic near, to have some wheel left to dodge with (`AI_CARE`). It takes the lane that's clear
  the furthest, up to 8 segments, and lifts off when there's none (`AI_LIFT`). Two things a person can't do: it turns the wheel at once, and in the fog it sees cars before you would. Jason takes about 64 s for a race
  and NORMAL 72 to 74. HARD took 60 to 64 against Jason, too fast, who asked for 66 to 68. A lower top speed changed nothing (it's always in a bend or near traffic), so it has a schedule: the road's length x `race_t` / 2048, and
  the further ahead of that it is, the slower it goes (`AI_TOP`). It has nothing to do with where the player is. Now it takes 66 to 69 s on every road but Neon City, where it's 71 to 74: that one's bends are the limit.
- **Times**: the first through the gate wins and rolls to a stop, and the other drives on for a time of their own, for 30 seconds at most (`PATIENCE`). Each one's clock runs in their row of messages
  (`T_CLOCK`) until they're home. A lead of 200 segments ends the race at once, and whoever isn't through the gate has no time. Once somebody's home there are no more bumps or shoves between the two.
- **The ground's top** is under the mountains, so its colour may change in the middle of a line (`.now` in `n_row`). In the fog there are none, and that flickered, on the console too: there it waits for the line's start.
- **The gate** stands where the race ends: when a stage's list runs out it's read again from its start, which is the gate, so there's a road with scenery behind it too (`seg_make`).
- A computer's car that's home keeps its line. Drawn to the middle of the road at a standstill, near rows and far ones moved at different times, and its picture trembled.
- **The best of seven** (`MATCH`; it was three, too short for Jason): a star for each race won. After the finish a button goes on to the next road, on the title, and another press starts the race. Both have to be new presses (`btnhit`): one press used to do it all. When somebody has four, a screen says who won: PLAYER 1 WINS!, PLAYER 2 WINS! or COMPUTER WINS!, the races, and the one-player title's tune.
  It comes with a press, or by itself 8 seconds after the race, and a press there (after 4) goes on to the next road and a new match. RESET starts a new match.

`TWO=1 tools/play.sh` plays it in the emulator: the mouse is player 1's paddle. PAUSE gives the computer the other car.

## How it's made

One source makes both cartridges: `TWO` is 1 or 0 (`tools/build.py`), and the one-player cartridge is the same, byte for byte, as without any of this. What's only for two is in `src/two.asm`. Pictures of
half the height are in `src/gen2` (`tools/build.py --two --assets`).

- **State**: `drive`, `traffic`, `road` and the rest know of one player. `steer` to `autop` in the zero page, and `own2` on, are whoever's turn it is, and `swap_me` changes them for the other's. The cars'
  distances (`car_l`, `car_h`) are from whoever's turn it is: `rel` works them out, and `rival` puts the other player's car last in the tables.
- **The traffic is shared**: eight cars, with their places on the road in `ab_h`, `ab_l` and `ab_f`, moved once a step (`traffic`). Whoever has fewer than four (`AHEAD`) in the 24 segments ahead gets one that neither needs, put
  where neither can see it come (`car_new`). So near each other they have the same cars, and far apart each has some. A car that comes up behind somebody slow waits out of sight until its way is clear. None changes
  lanes within 4 segments of either. Ten cars, five ahead, was more than there had been and cost a picture a second. Jason's rule: with different traffic the two shouldn't bump, with the same they should.
- **The screen**, 243 lines: 10 blank; the top player's two rows of text; 30 of sky; 32 rows of road; 2 black; 30 of sky; 32 rows; the bottom player's text; 11 blank. That's the 64 rows of road there always were. The bottom
  one's text is below the road, not above it, for the paddles' sake:
- **The paddles** are timed by an interrupt every four lines. With nothing but sky in the middle of the screen, they go on evenly through it. `tests/two_paddles.py` turns each from end to end.
- **The big letters**, on the title and for who won (`champ`), are the font's last 64 cells, in the top two rows of text. They and the code for the rows (`huds6`) are in bank 6 (`src/boot.asm`), and it runs on a black screen,
  700 us after the switch. The black lines' 20 bytes used to be in those cells and are now in bank 0 (`SOLID`, `tools/gfx.py`).
- **What the interrupts do** is a list for each buffer (`ev_c`, `ev_col`, `ev_w`), made with the picture (`picture_two`). An interrupt writes down what's next before it waits for a line, as the next one can
  come meanwhile. Next to rows of road MARIA may leave little of the line, so there the wait is always for the line
  after. The sky's colours must change at the same lines in both buffers, though their interrupts are two lines apart, or they bounce, as Jason saw: `tests/two_sky.py` looks for it.
- **Side by side or from behind?** `beside` says whether we were alongside already at the last step, when we touch (`meet`).
- **The black line between the halves** is drawn, two lines of it (`blackdl`), and the sky's colour changes behind it. It used to be the background's colour, changed twice at exact lines: steady in the emulator, and
  flickering on Jason's console. Now it can come 75 cycles early or late (`DIVWAIT`). On the console, don't count on a line after a row of road.
- **Time**: a picture takes three frames and a step of the game two, so there are one or two steps to a picture, and the road would go by in jerks. Every other picture is drawn from half a step further on (`behind`).
- **The road's memory** is 256 segments, 19 of them ahead of whoever leads. So 200 behind is a lost race (`LEAD`).
- **The road ends at a fixed distance**, 15 segments, part of the way to the next corner (`.last` in `src/road.asm`). It used to end at a corner, so its last row went up and down as they passed, and the mountains
  with it: 42 to 75 quick reversals in the first 48 s of a race, and now 0 to 5. In the fog `fog_row` does the same.
- Nothing is drawn beyond 15 segments (`KMAX`), and no cars beyond 12: at half the height it's less than a row.

## Measured, in the emulator

Two bots, on all six roads (`tests/two.py`): 3.03 to 3.17 frames a picture, **18.9 to 19.8 a second**, and 30 in the fog. Races take 64 to 74 s. No line of the screen takes MARIA too long.
With `--solo` (and `--hard`) the computer drives. On NORMAL it won 7 of 18 races against bots of three speeds, with as many bumps as they had.
`tests/two_shove.py`: who shoves whom, a bump from behind, and a match.
`tests/lost.py --two`: the count of interrupts, made wrong 57 times, comes right, with the paddles, in 8 frames at most.

`race_t` counts steps from GO, 30 a second; `tests/two.py` compares both times with the frames that went by. `tests/two_shove.py` has the 30 seconds (`patience`).

## Not done

- The effects share the TIA's two channels, one for each player, with that one's engine.
- One cartridge for both. A SuperGame has one fixed bank, and each game nearly fills it, with the same source made differently: 39 bytes are left in this one (which has no time limit, scores, names, SaveKey or what comes after a gate), and 359 in the other.
  It would take the songs out of the fixed bank and much of the engine written again. Recommended against on December 28; it's for Jason to decide.
