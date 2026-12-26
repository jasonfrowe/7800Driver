# Two players

A race, head to head, on a split screen: `python3 tools/build.py --two` makes `build/7800_Driver_2P.a78`, a cartridge of its own. It's on the branch `two-player`. The first through the gate wins,
or the first to be 200 segments ahead. Each has a paddle of the one pair in the left port, traffic of their own, and sees the other's car.

![Two players](two_player.png)

Jason has played it: "very impressive and works well", "really good and lots of fun". On the real console, too. The bottom sky's colours bounced, which is put right. The shoving, the match and the
lighter blue car at night came after that, and haven't been played by Jason yet.

## Playing it

- The title is the road itself. **SELECT** changes the road (six of them).
- **Press your button** with the wheel in the middle: that starts 3, 2, 1. The other player has until GO to press theirs. If nobody does, the computer drives that car: no faster than 185 km/h, but it hits nothing (it can be shoved).
- The first paddle's car is red, in the top half; the second's is blue, in the bottom half. Traffic is yellow.
- Into the back of the other car: a bump, as any other, and it gives them a push. The computer's car drives through.
- **Side by side you shove each other** across the road, each 3 to 10 pixels in the first step and less in each after it: the harder for how far the other's wheel is turned towards you. It costs no speed.
- A wreck, or a car that's slower than 50 km/h, can be driven through from behind, or nobody could get away from it.
- **The best of three**: a star for each race won. After the finish a button goes on to the next road, or SELECT to another. RESET starts a new match. In a race SELECT turns both wheels' directions round.

`TWO=1 tools/play.sh` plays it in the emulator: the mouse is the first paddle, and the computer has the second car.

## How it's made

One source makes both cartridges: `TWO` is 1 or 0 (`tools/build.py`), and the one-player cartridge is the same, byte for byte, as without any of this. What's only for two is in `src/two.asm`. Pictures of
half the height are in `src/gen2` (`tools/build.py --two --assets`).

- **State**: `drive`, `traffic`, `road` and the rest know of one player. `steer` to `autop` in the zero page, and `own2` on, are whoever's turn it is, and `swap_me` changes them for the other's. The cars are two
  sets of six in the same tables (`carlo` to `carhi`), and the last of each is the other player's car, put there by `rival`.
- **The screen**, 243 lines: 10 blank; the top player's two rows of text; 30 of sky; 32 rows of road; 2 black; 30 of sky; 32 rows; the bottom player's text; 11 blank. That's the 64 rows of road there always were. The bottom
  one's text is below the road, not above it, for the paddles' sake:
- **The paddles** are timed by an interrupt every four lines. With nothing but sky in the middle of the screen, they go on evenly through it. `tests/two_paddles.py` turns each from end to end.
- **What the interrupts do** is a list for each buffer (`ev_c`, `ev_col`, `ev_w`), made with the picture (`picture_two`). An interrupt writes down what's next before it waits for a line, as the next one can
  come meanwhile. Next to rows of road MARIA may leave little of the line, so there the wait is always for the line
  after. The sky's colours must change at the same lines in both buffers, though their interrupts are two lines apart, or they bounce, as Jason saw: `tests/two_sky.py` looks for it.
- **Side by side or from behind?** `beside` says whether we were alongside already at the last step, when we touch (`meet`).
- **Time**: a picture takes three frames and a step of the game two, so there are one or two steps to a picture, and the road would go by in jerks. Every other picture is drawn from half a step further on (`behind`).
- **The road's memory** is 256 segments, 19 of them ahead of whoever leads. So 200 behind is a lost race (`LEAD`).
- Nothing is drawn beyond 15 segments (`KMAX`), and no cars beyond 12: at half the height it's less than a row.

## Measured, in the emulator

Two bots, on all six roads (`tests/two.py`): 3.03 to 3.13 frames a picture, **19.2 to 19.8 a second**, and 30 in the fog. Races take 64 to 74 s. No line of the screen takes MARIA too long.
`tests/two_shove.py`: who shoves whom, a bump from behind, and a match.
`tests/lost.py --two`: the count of interrupts, made wrong 57 times, comes right, with the paddles, in 8 frames at most.

## Not done

- The effects share the TIA's two channels, one for each player, with that one's engine.
- One cartridge for both. There are 0.6K left in this one, without the clock, scores, names, SaveKey and gates. The songs would have to leave the fixed bank.
