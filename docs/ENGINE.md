# How 7800 Driver works

## The cart

128K SuperGame, header type `$0446`: 16K of RAM at `$4000`, POKEYs at `$0440` and `$0450`, and the math unit at `$0420-$043F`.

| Bank | |
|---|---|
| 0 | the road's pictures; mapped at `$8000` whenever a picture is showing |
| 1-6 | a stage each: scenery, cars, mountains, palettes, the road. Copied to RAM on a black screen when a game starts, then while we drive |
| 6 | (after the sixth stage, from `$A200`) the font, the clock's big numbers and the title's letters. Then, from `$AC00`, what runs once when the power comes on (`src/boot.asm`), with the display off |
| 7 | fixed at `$C000`: all the code, the music, the tables |

Cart RAM: two sets of the rows' display lists (`$4000`, `$4B00`), the font (`$5600`), the stage's pictures (`$5E00-$7FFF`). `src/ram.asm` has
the rest of the memory map.

## The screen

243 lines: 10 blank, 16 of HUD, 2 blank, six rows of text in the sky (an empty one isn't there at all, to save DMA), 28 more of sky, 64 rows
of two lines each, 11 blank. The 64 rows are where the road, the mountains, the scenery and the cars are.

A row's display list is 40 bytes, six to a page. The first two objects are the road (or, above the horizon, the mountains) and up to
seven more are sprites. The farthest go first, as MARIA draws later objects over earlier ones. A sprite that finds a
row full isn't drawn there, so in a crowd it's the nearest that loses rows; our own car has a place kept for it (`src/sprite.asm`).

## The road

A stage is a list of stretches: length, bend, slope, scenery (`tools/stages.py`). `src/track.asm` turns it into segments as they
come up, easing from one stretch to the next.

`road` (`src/road.asm`) goes from the nearest corner to the horizon, 26 at most, and two segments at a time far off. For each:

1. one division for 1/z, and three multiplications for x, the row and the width;
2. a corner that adds no row is behind a hill, and is skipped;
3. two divisions for the slopes of the centre and the width, a row at a time;
4. `rowloop` fills in the rows. It's copied to RAM, as it changes its own operands.

There are 64 pictures of the road, of 104 bytes, and a row shows any 41 of those, so moving sideways is a matter of where to start. Two
objects make a row because one can't be more than 32 bytes. The stripes are palette 0 or 1, by the row's distance and ours. The
tarmac is the background colour.

Pictures are stored from the bottom row up, with a row's upper line a page above its lower one, as MARIA wants them.

## Through a gate

The next stage comes in while this one is on the screen: `load_step` (`src/track.asm`) says what, and `n_end`, the interrupt at the bottom of the
picture, copies 128 bytes of it a frame. The parts that differ have pages of their own, in the same place in every stage (`tools/gfx.py`), and each is copied
when it's out of sight:

| Segments to the gate | |
|---|---|
| 52 | the next road's list; this one's last stretch has been begun |
| 27 | tall scenery. A stage's last 28 segments have none, and while it's copied its pictures have no rows |
| 15 | the mountains sink, a row a picture, and are copied |
| 0 | the gate: palettes, sky, time, music. It waits for the mountains, if it must |
| after it | the mountains rise, and then low scenery is copied. A stage's first stretch has none |

Segments go on counting, but from the page the last gate was in (`gate_was`, `gate_at`), so they never run out.

## Two frames

A step of the game and a picture together have two frames. A picture that's ready early waits to be shown, and in a race the next one's step is taken in that wait (`early`, `main_loop`),
so a slow picture can use what a quick one left over. That halved the late ones. `load_step` still comes after the picture is shown: it replaces what the last one may use.

## Fog

`sight` in `tools/stages.py`, `far_k` in the program: the first corner that isn't there, 7 on Foggy Moor and `CLEAR` (25) elsewhere. It goes there by one a picture, so the fog comes in and
lifts. The perspective puts segment 9 only ten rows under the horizon, so that alone hides little: the road also stops at row `fog_row`, always the same one, or its edge would shake as the
segments pass. Above it is the last colour of the sky, and as no mountains hide the change to the ground's, it waits for the start of a line (`n_row`; `tests/fog.py`). The mountains stay sunk. From `GHOST` segments on, the road has the mountains'
palette. Cars come out of the fog `HIDE` (3) segments nearer than the road's end, so a bend can be seen before they can: from 4 segments, about 0.8 s at full speed, and only a shape
(the same palette: dark, with red lights) for the first of them.

The strings the program shows are in bank 0, beside the pictures of the road (`TEXT` in `tools/gfx.py`), so bank 0 must be in when text is written.

## Bank switches on the AstroCart

Not like the emulator's. The cart copies the new bank into fast memory, which takes 243 us, four lines and a bit. MARIA can't read the bank until that's
done, and if the cart was loaded over USB the 6502 is stopped meanwhile: a display list interrupt that comes then is lost. So the only place for a switch while
there's a picture is `n_end`, which has no other interrupt for 58 lines. `START` waits 700 us after its switch to bank 6, as it runs code from there.

The interrupts are told apart by counting, and one lost used to leave the sky's colours and the paddle wrong for good. Now `n_end` starts a timer of 43 lines, which must have
run out by the next interrupt. If not, `n_sync` looks for the one that does come after such a gap: it's the first of a frame. `tests/lost.py` upsets the count and
sees that it comes right.

## Time

The game takes a step for every two frames gone by, however long a picture takes, so it's as fast when a picture is late. A picture is
meant to take two frames too. `late` counts the ones that took longer, and `tests/drive.py` prints it.

## The paddle

The bottom interrupt empties the paddle's capacitor (`$86` to VBLANK), and one near the top of the road lets it charge. Interrupts every four
lines look whether it has got there: on odd rows in one buffer and even ones in the other, so two pictures together give
every other line.

`steer = (centre - lines) x 3`, 64 at most, so 21 lines either way (`LOCK`) is full lock. On a real paddle clockwise has less resistance, and charges
sooner. The centre is wherever the wheel is when the button starts the game, within reason (49 to 136 lines).

Both paddles of the pair are timed, and the last one to move by `TURNED` steers; either button is the gas. So it doesn't matter which
paddle is picked up, or how an adapter orders them. If neither has moved when a game starts, it's the one whose button was pressed.

A paddle is only looked for on the title: `pgood` counts the frames in which something charged. Turned nearly all the way to the left it
takes longer than the screen lasts, and the title asks for one. In a race that's full lock, as it should be.

## Bends

A bend pushes outwards by its curve times the speed squared. Up to `GRIP` (1 pixel a step) that's all; what's over it counts nine times, the tyres
smoke and squeal, and the car's nose goes right round into the bend. Full lock is worth 6 pixels a step at top speed. Where the tyres begin to go:

| Curve | 45 | 60 | 75 | 90 | 105 | 127 |
|---|---|---|---|---|---|---|
| km/h, of 240 | 220 | 190 | 170 | 155 | 145 | 130 |

About a seventh more can be held with the wheel. Past that the car goes off, and as long as it slides the grass doesn't slow it, so it reaches the signs. Lifting off
takes the speed from top to 130 in just over a second, and a bend is in sight for two. The hard ones have a gentler stretch first, and the road eases by up to 14 a segment, quick enough for left, right, left, right, so they tighten.

## Traffic

Six cars, eight by the last stage and nine from the second round on (`cars`, the last one's number; seven on Palm Coast, which is the slowest to draw), that keep to a lane's speed. One that's from 2 to 13 segments ahead may move to the
next lane if there's room (`change`, `src/game.asm`). The chance, each step, is 24 in 256 on the first stage, 12 more on each after it, and 72 more from the second round on (`swap`).
They cross at 2 pixels a step on the first two stages, 3 on the rest and 4 from the second round on (`cstep`): at 2, a car is passed before it's across.
One that's in our way only takes half of its chances, and one nearer than 4 segments doesn't come into our way. At 9 segments a car is a tenth of its size, so `drive.py` only counts
changes nearer than that. One we've passed is
used again, 15 to 22 segments ahead: just out of sight, which is at 14, so that few of them cost time without being seen. It's used as soon as it's out of sight: if it stayed, it would come past when we'd hit something, and look like a second copy of the car we hit.

HARD (`hard`, SELECT on the title) is a game whose `round` starts at 1. Traffic, the gates' times and the stage's number all go by `round`, so nothing else knows of it.

When a stage has fewer cars than the one before, the ones too many go when they're out of sight, not at the gate.

## The sky

Its colours change in interrupts, right after a WSYNC. A row of text can take MARIA so long that the interrupt reaches the WSYNC just as a line ends, some
frames before it and some after. `SKYWAIT` moves it away from there. Both buffers have an interrupt on the top row of the 64, for the last change.

## Sound

Five voices on the two POKEYs (`src/sound.asm`): the lead, a second guitar (chugs, power chords, or a harmony under the lead) and the bass, each on a
joined pair of channels at 1.79 MHz; drums; cymbals. The lead is a square wave, with a bend up into each note and vibrato once it has settled. The
bass and guitar use the 4-bit polynomial, 15 steps to a cycle, which rasps like an overdriven amplifier. Its tone depends on the period modulo
15, so `f15` in `tools/music.py` only uses periods that give the whole pattern.

Together the voices come close to the most the output can carry, so louder envelopes clip. The tunes are in `tools/songs.py`. A stage's
starts at GO. The engine and the effects are on the TIA.
