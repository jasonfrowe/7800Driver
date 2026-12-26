#!/bin/sh
# Build if need be, and play in the a7800 emulator fork: the mouse is the paddle, either paddle's button the gas; a SaveKey in port 2.
# JOY=1 for a joystick instead. TWO=1 for the two-player cart: the mouse is player 1's paddle, a second mouse
# player 2's with A as its button, and the computer drives for whoever isn't there. A7800: the emulator's program.
# The emulator's paddle turns the other way from a real one, so ours has settings of its own, in cfg/, that reverse it.
set -e
ROOT=$(cd "$(dirname "$0")/.." && pwd)
EMU="${A7800:-$HOME/Software/a7800/mame64}"
ROM="$ROOT/build/7800_Driver${TWO:+_2P}.a78"
[ -f "$ROM" ] || python3 "$ROOT/tools/build.py" ${TWO:+--two}
if ! grep -qs 'POTY.*reverse="yes"' "$ROOT/cfg/a7800.cfg"; then
    mkdir -p "$ROOT/cfg"
    [ ! -f "$(dirname "$EMU")/cfg/default.cfg" ] || cp "$(dirname "$EMU")/cfg/default.cfg" "$ROOT/cfg/"
    cat > "$ROOT/cfg/a7800.cfg" <<'CFG'
<?xml version="1.0"?>
<mameconfig version="10"><system name="a7800"><input>
<port tag=":joy1:paddle:POTX" type="P1_PADDLE" mask="255" defvalue="128" reverse="yes" />
<port tag=":joy1:paddle:POTY" type="P2_PADDLE" mask="255" defvalue="128" reverse="yes" />
</input></system></mameconfig>
CFG
fi
CFGS="$ROOT/cfg"
if [ -n "$TWO" ]; then      # player 1 has the paddle the emulator calls the second
    CFGS="$ROOT/cfg/two"
    mkdir -p "$CFGS"
    [ ! -f "$ROOT/cfg/default.cfg" ] || cp "$ROOT/cfg/default.cfg" "$CFGS/"
    cat > "$CFGS/a7800.cfg" <<'CFG'
<?xml version="1.0"?>
<mameconfig version="10"><system name="a7800"><input>
<port tag=":joy1:paddle:POTY" type="P2_PADDLE" mask="255" defvalue="128" reverse="yes"><newseq type="standard">MOUSECODE_1_XAXIS</newseq></port>
<port tag=":joy1:paddle:POTX" type="P1_PADDLE" mask="255" defvalue="128" reverse="yes"><newseq type="standard">MOUSECODE_2_XAXIS</newseq></port>
<port tag=":joy1:paddle:JOY" type="P2_BUTTON1" mask="4" defvalue="4"><newseq type="standard">KEYCODE_LCONTROL OR MOUSECODE_1_BUTTON1</newseq></port>
<port tag=":joy1:paddle:JOY" type="P1_BUTTON1" mask="8" defvalue="8"><newseq type="standard">KEYCODE_A OR MOUSECODE_2_BUTTON1</newseq></port>
</input></system></mameconfig>
CFG
fi
cd "$(dirname "$EMU")"
if [ -n "$JOY" ]; then set -- -joy1 proline_joystick -nomouse "$@"; else set -- -joy1 paddle -mouse "$@"; fi
exec "$EMU" a7800 -cart "$ROM" -joy2 savekey -cfg_directory "$CFGS" "$@"
