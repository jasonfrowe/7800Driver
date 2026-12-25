# 7800 Driver

A driving game for the **Atari 7800 and a paddle**: six roads, a clock, and a lot of slow cars in the way. It's a nod to *Night
Driver*, with hills. Built for the **[AstroCart](https://github.com/jasonfrowe/Atari_AstroCart_v4)**: its math unit draws the road, and
two POKEYs play the rock.

![7800 Driver: the six stages](docs/driver.gif)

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
| Turn the wheel's direction round | SELECT | |
| Back to the title | RESET | RESET |

- **Reach the next gate** before the clock runs out. It adds time, and the scenery changes as you drive through: there's no stopping. After the sixth
  stage they come round again, with much less time at each gate.
- **Passing** a car is worth 100 points, the next one 200, and so on up to 800, as long as you keep passing: a bump, a crash or a
  couple of seconds without one starts it again. A **close** pass is worth double.
- **Bends** push you outwards, and the faster you go the harder they push. Smoke and a squeal mean the tyres are letting go: lift off, or you'll slide
  into the signs. The hard ones tighten as you go in, and the tightest want about 130 km/h.
  Later stages have runs of them: left, right, left, right.
- **Cars change lanes** in front of you, more often and more quickly on each stage, and more like to move into your way than out of it.
- **In the fog** a car is a dim red shape until your headlights reach it.
- **A bump** halves your speed, and the gas does nothing for most of a second: about two seconds lost. **A crash** stops you dead for three, and you start again
  from nothing: more than five lost.
- **Off the road** is slow. What stands beside it is a crash, or if it's small, a bump.
- Each second left at a gate is worth 100 points, and stays on the clock (99 at most). You'll need them: each gate adds less than the last, for the road it opens.

The high scores and the wheel's direction are kept on a **SaveKey** or AtariVox in the second port. Without one, they last until
the console is switched off.

## What it needs

An AstroCart, or an emulator that has its math unit and both POKEYs (`$0440` and `$0450`). It's a 128K SuperGame image, NTSC.

It has been played on a console with an AstroCart, loaded over USB. If the wheel turns the wrong way, press SELECT, and please open an
issue.

## Building

```
python3 tools/build.py          # build/7800_Driver.a78
tools/play.sh                   # play it in the a7800 fork; the mouse is the wheel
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

[docs/ENGINE.md](docs/ENGINE.md) has the details.

## Licence

GPL-3.0: see [LICENSE](LICENSE). `src/i2c7800.inc` is the AtariVox driver by Alex Herbert, converted to the 7800 by Mike Saarna. dasm and
7800sign, in `tools/dasm`, have their own licences beside them.
