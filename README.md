# 7800 Driver

A driving game for the **Atari 7800 and a paddle**: six roads, a clock, and a lot of slow cars in the way. It's a nod to *Night
Driver*, with hills. Built for the **[AstroCart](https://github.com/jasonfrowe/Atari_AstroCart_v4)**: its math unit draws the road, and
two POKEYs play the rock.

[![7800 Driver: the six stages. Click to play it in your browser](docs/driver.gif)](https://jasonfrowe.github.io/7800Driver/)

**[▶ Play it in your browser](https://jasonfrowe.github.io/7800Driver/)** (keyboard or gamepad), or on [jasonrowe.org](https://jasonrowe.org/Atari7800/7800driver/). It runs in
[js7800_astrocart](https://github.com/jasonfrowe/js7800_astrocart), which has the AstroCart's math unit and both POKEYs. That's the one-player game: the two-player one needs a pair of paddles.

| | | |
|---|---|---|
| ![The title](docs/title.png) | ![Palm Coast](docs/palm_coast.png) | ![Red Mesa](docs/red_mesa.png) |
| ![Pine Pass](docs/pine_pass.png) | ![Foggy Moor](docs/foggy_moor.png) | ![Night Drive](docs/night_drive.png) |
| ![Neon City](docs/neon_city.png) | | |

## Playing

Plug the paddles into the **first port**. Turn either wheel to the middle and press a button: where it is then is straight
on. The wheel you turn is the one that steers.

| | paddle | joystick |
|---|---|---|
| Steer | the wheel | left / right |
| Gas | either paddle's button | button |
| Brake | lift off the gas | down |
| NORMAL or HARD, on the title | SELECT | SELECT |
| Back to the title | RESET | RESET |

- **Reach the next gate** before the clock runs out. It adds time, what you had left stays on the clock, and the scenery changes as you drive through: there's no
  stopping. Each gate gives less than the last. After the sixth stage they come round again, with more traffic, and a little less time every second stage.
- **Passing** cars in a row is worth more each time, and a close pass is worth double.
- **Lift off for bends**: smoke and a squeal mean the tyres are letting go.
- **Bumps** cost about two seconds, and **crashes** more than five.

**[The manual](docs/MANUAL.md)** has the rest: scoring, the stages, high scores, and how to get further.

The high scores are kept on a **SaveKey** or AtariVox in the second port. Without one, they last until
the console is switched off.

## Two players

A cartridge of its own, `7800_Driver_2P.a78`: a race on a split screen, one paddle each, the best of seven. Side by side you can shove the other car off the road. On your own, the computer
drives against you. [The manual](docs/MANUAL.md#two-players) has the rules, and [docs/TWO_PLAYER.md](docs/TWO_PLAYER.md) how it's made.

![Two players](docs/two_player.png)

## What it needs

An AstroCart, or an emulator that has its math unit and both POKEYs (`$0440` and `$0450`). It's a 128K SuperGame image, NTSC.

It has been played on a console with an AstroCart, loaded over USB. If the wheel turns the wrong way, please open an
issue.

## Building

```
python3 tools/build.py          # both: build/7800_Driver.a78, and build/7800_Driver_2P.a78 for two players
tools/play.sh                   # play it in the a7800 fork; the mouse is the wheel
TWO=1 tools/play.sh             # the two-player cartridge
```

Python 3 and [wasmtime](https://wasmtime.dev) are all it needs: dasm and 7800sign are here, as WebAssembly. To make the pictures, stages or
music again (`tools/build.py --assets`), it also needs `pip install -r requirements.txt`.

## How it works

- **The road** is 64 rows of two lines each. Dividing by the distance gives a corner's size, and the math unit has the answer by the
  next instruction, so each corner of the road is a real perspective projection rather than a table: bends, hills and dips come
  out right, and so do the cars and trees standing on them.
- **Between the corners**, two more divisions give the slopes, and a loop that rewrites its own operands fills in the display lists.
- **The pictures of the road** are 64 widths in one bank. MARIA draws a row as two objects, and the light and dark stripes are only a
  different palette.
- **The paddle** is timed by interrupts all the way down the screen, while the main program gets on with the next picture.

[docs/ENGINE.md](docs/ENGINE.md) has the details, and [HANDOFF.md](HANDOFF.md) says where the project stands.

## Licence

GPL-3.0: see [LICENSE](LICENSE). `src/i2c7800.inc` is the AtariVox driver by Alex Herbert, converted to the 7800 by Mike Saarna. dasm and
7800sign, in `tools/dasm`, have their own licences beside them.
