# 7800 Driver

A paddle driving game for the Atari 7800 with the AstroCart: a road in perspective, on the cart's math unit. All 6502 assembly,
for dasm; Python tools make the data. Start with `HANDOFF.md` for where things stand, and `docs/ENGINE.md` before you change
the display, the road or the memory map.

## Commands

```
python3 tools/build.py                          assemble both carts, build/7800_Driver.a78 and 7800_Driver_2P.a78, and what room is left in each. --one or --two: only that
.venv/bin/python tools/build.py --assets        make src/gen and src/gen2 again first (stages, pictures, music)
python3 tools/fixbranches.py                    when dasm says a branch is out of range
tools/play.sh                                   play it; the mouse is the wheel (JOY=1: a joystick)
python3 tests/drive.py [--stage N] [--snaps F,F]    a bot drives all six stages at once, headless (30 s)
python3 tests/drive.py --hands human            the same with a person's slow eyes and hands. Judge the steering by this one
python3 tests/drive.py --round 2                 the same stages with the second round's traffic, as on HARD
python3 tests/drive.py --how off --frames 5500  off the road: it must crash.  --how ram: into the cars, it must bump
python3 tests/drive.py --hands good              a better player, who lifts off rather than hit a car.  --how clear: an empty road, for the best times
python3 tests/drive.py --tour 6 --hands human   non-stop through six gates, for the clock (2 minutes: run it in the background)
python3 tests/drive.py --how flat --hands human  never off the gas: it must go off the road
python3 tests/balance.py OUT                    left and right are worth the same, wherever the paddle starts (10 s)
python3 tests/lost.py OUT                       interrupts lost, as on the real cart: the count must come right (20 s)
python3 tests/paddles.py OUT                    either wheel with either button (5 s)
.venv/bin/python tests/fog.py OUT                the ground's top line is steady in the fog (15 s)
python3 tests/flow.py OUT                       every screen, paddle and joystick, SaveKey, with pictures in OUT (30 s)
                                                The two-player cart (docs/TWO_PLAYER.md) is from the same source: after a change to src/, test both
python3 tests/two.py                            two bots race on all six roads (1 minute). --solo (the computer; and --hard), --slow2 20
.venv/bin/python tests/two_sky.py OUT           its skies' colours change at the same lines in every frame (20 s)
python3 tests/two_shove.py OUT                  the two cars side by side, one into the other's back, a match, after the first is home, the title's modes, and who won the match (1 minute)
python3 tests/two_cars.py OUT                   the traffic both share: none comes or goes in sight, or through anybody from behind (30 s). --apart, --solo
python3 tests/two_paddles.py OUT                each paddle from end to end, through the middle of the screen (10 s).  And lost.py OUT --two
.venv/bin/python tools/shots.py DIR OUT.png     a run's pictures side by side
.venv/bin/python tools/make_gif.py              the README's pictures and GIF
```

Run `drive.py`, with `--hands human` too, the `--how`s, `balance.py`, `lost.py`, `paddles.py`, `fog.py` and `flow.py` after a change to the code (they can run at once), and look at the pictures. They need the
a7800 fork in `~/Software/a7800` (`EMU` to change that). Give the emulator `< /dev/null`, or it hangs.

## Where things are

| | |
|---|---|
| `src/main.asm` | start, main loop, NMI (palettes, the paddle), display lists of lists |
| `src/boot.asm` | what runs from bank 6: once, when the power comes on, the lists of lists, and the row loop on its way to RAM. For two players, also the text for each new screen |
| `src/road.asm` | the road and the mountains |
| `src/sprite.asm` | scenery, cars, our car |
| `src/track.asm` | loading a stage, on a black screen or on the move; the gates; making its segments |
| `src/game.asm` | the states, the controls, driving, traffic, scoring |
| `src/hud.asm` | text and the HUD |
| `src/save.asm` | what's kept on a SaveKey |
| `src/sound.asm` | the music's player, and effects |
| `src/two.asm` | two players: the split screen, and their game. Elsewhere, `if TWO` |
| `src/gen/` | made by the tools, and committed so that a build needs no numpy |
| `tools/stages.py` | the stages: colours, scenery, bends, hills, times |
| `tools/gfx.py` | draws everything, and packs it |
| `web/game.json`, `.github/workflows/web.yml` | the browser version's page (js7800_astrocart's `player/README.md`): the one-player cart, by joystick, as js7800 has no paddles. A push to `main` puts it on GitHub Pages |
| `docs/MANUAL.md` | the player's manual: keep it true when the rules, the clock or the stages change |

## Rules

- **The NMI must never touch the math unit.** The main program would find its answers changed.
- **Never INC, DEC or shift a math unit register**: what's read at `M_A` and `M_B` is the product, not what was written.
- **Switch banks only on a black screen** (`black`, then `light`), or in `n_end`. On the AstroCart a switch takes four lines and can cost an interrupt, which the emulator doesn't show (docs/ENGINE.md).
- A stage's last 28 segments have no tall scenery and its first stretch no low: the pictures are replaced then (docs/ENGINE.md, "Through a gate").
- A picture and a game step together must fit in two frames: about 44,000 cycles after DMA. `drive.py` counts the late ones; profile with
  `A7800_PROFILE` and `tools/pcprof.py`.
- A step of the game is two frames. Counts of time go down by twos: never test one for an odd number.
- `rowloop` runs in RAM: no absolute jumps to its own labels but `rowloop` itself, and it must fit in its `ds` in `src/ram.asm`.
- The clock's big numbers and the title's letters share the font's last 64 cells. Whoever loads one must clear what shows the other.
- `t0`-`t7` are anybody's: check what a routine uses before you call it with something in them.
- `fixbranches.py` rewrites the source. Look at what it did before replacing text near it.
- If what's saved changes shape, change the "D1" in `src/save.asm` too.
- The browser version on kona (jasonrowe.org/Atari7800/7800driver/) doesn't follow `main`: `~/Software/js7800_astrocart/player/publish.sh <this repo>` builds the last commit and copies it there. Keep `web/game.json` true when the controls change.
- In public files, link the cartridge as https://github.com/jasonfrowe/Atari_AstroCart_v4.
