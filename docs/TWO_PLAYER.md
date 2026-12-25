# Two players: a plan

Two players at once on a split screen, one above the other, with the two paddles of one pair. **Nothing of it is built yet.** This is what was measured, what follows from it, and
what's still to be decided.

## Is it fast enough? Yes, at 20 pictures a second

Measured in the emulator with the game as it is, by drawing everything twice into the same lists (`--hands good`, stages 1, 3 and 6):

| | Frames a picture | Pictures a second |
|---|---|---|
| One player, now | 2.06 to 2.13 | 28 to 29 |
| Two views of full height | 4.02 to 4.16 | 14 to 15 |
| Two views of half the height (`HNEAR` halved) | 3.03 to 3.23 | 19 to 20 |

The last is the split screen's case. It had one player's game step, 6 to 8 cars a view and cars of full size. Two steps cost more, and fewer, smaller cars cost less. So the aim is **a picture every three
frames, 20 a second**. The game goes on taking a step for every two frames gone by, as when a picture is late now, so speeds and the clock don't change.

## The screen

It fits exactly, with the 64 rows there are now, so the display lists need no more memory:

| Lines | |
|---|---|
| 10 | blank |
| 16 + 30 + 64 | the top player: HUD, sky (and messages), 32 rows of road |
| 2 | a line between them |
| 16 + 30 + 64 | the bottom player: the same |
| 11 | blank |

Our cars and the traffic must be drawn at half the height, or they hide the road: in the measurement above they did. That's a second set of pictures, in the banks' free space (7.5K each).

## The game: what's suggested

- **A race, over one stage, to the gate.** The players choose the stage. The first there wins; best of three, perhaps.
- Both see the same road, and **each other's car** on it, and can bump it.
- **Each has traffic of their own**, five cars: far apart, shared cars would only ever be near one of them. It's the odd thing about this plan, when they're side by side.
- No clock: the other player is the clock. A bump and a crash cost what they do now.
- Each paddle steers its own car, and its own button is the gas. The first button on the title for one player, both together for two, say.

One stage at a time, as the pictures of only one fit in the cartridge's RAM, and the two players would go through a gate at different moments.

## What's hard

1. **Room for the program. This decides the shape of it.** The fixed bank has 10 bytes left. Code can't go in the other banks, as bank 0 has to be in while there's a picture, and that's full. So
   the branch builds **a cartridge of its own** at first, without the high scores' entry, the SaveKey, the moves through a gate, and all but one song. If it's fun, the way to one cartridge is to get
   the songs (nearly 5K with their tables) out of the fixed bank.
2. **The paddles are timed down the screen**, from line 28 to 157 after they're let go, by interrupts every four lines of road. Now the middle of the screen has a HUD and a sky in that stretch. Their zones must be
   short, or counted for what they are, or the wheel has a dead or a jumpy place in the middle. Do this first, and measure it with `tests/balance.py`.
3. **Interrupts for two horizons**: each view changes from sky to road at a row of its own. `n_row` counts to one such change now, and it takes two, with a sky between them.
4. **How far apart they can be.** 256 segments of road are kept, and the last player needs the ones the first has passed. Past about 200, some 18 seconds at full speed, the one behind has to be helped along, or has lost.
5. **State for two**: some 35 bytes of zero page and the cars' tables. The simplest is to swap them, for a step and for a picture, so that `drive`, `traffic`, `road` and `things` stay as they are. Two times five cars is
   ten entries, where there are nine.
6. The TIA has two voices: an engine and the effects. With two engines, the effects have to go to a POKEY.

## In what order

1. The split picture: two views of one car, half height, 20 a second. **Stop and look: is it any good to look at?**
2. The paddles, across the middle.
3. Two cars, two states, the start and the finish.
4. Each other's car, traffic for both, bumps.
5. Sound, HUD, the title, tests with two bots.
6. Decide: one cartridge or two.
