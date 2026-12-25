"""The songs, for tools/music.py.

A song is sections, played in order, and all the parts of a section play at once.

  chords  a bar each, between |; two in a bar share it. "Bb/D" has D in the bass
  lead    a tune: note:sixteenths, r for a rest; bars between |
  bass    a bar's pattern, or a list taken in turn, a character for each sixteenth: R root, O its octave,
          5 fifth, 3 third, a a step up to the next chord's root, - hold, . rest
  arp     the same: 0-7 the chord's notes going up
  kit     two lines: K kick, S snare, s a soft one, T M L toms / h hat, o open, C crash
  fill    the kit of the section's last bar
  ins     instruments, for the parts that change theirs
  up      semitones to raise it all
  speed   frames a sixteenth: 6 is 150 beats a minute, 7 is 129
"""
NONE = "................"
HATS = "h.h.h.h.h.h.h.o."
OFF = "h.o.h.o.h.o.h.o."
BEAT = "K...S...K.K.S..."
FOUR = "K...S...K...S..."
ROLL = "K...S..KK.S.SSTL"

# The title: an open road, A major
TITLE_A = dict(chords="A|E|F#m|D", lead="E5:6 C#5:2 E5:4 A5:4|G#5:6 E5:2 B4:8|A5:6 F#5:2 C#5:4 F#5:4|E5:4 D5:4 F#5:8",
               bass=["R.R.O.R.R.R.O.5."], arp=["0123432101234321"], kit=[FOUR, OFF], fill=[ROLL, "h.h.h.h........."])
TITLE = dict(speed=7, loop=1, ins=dict(lead="horn"), sections=[
    dict(chords="A|D", bass=["R-------R-------"], arp=["0.1.2.3.4.3.2.1."], kit=["K.......K.......", "h...h...h...h..."], fill=["K...K...S.S.SSTL", NONE]),
    TITLE_A,
    dict(chords="D|E|C#m|F#m|D|E|A|A", lead="F#5:4 A5:4 D6:8|B5:6 A5:2 G#5:8|E5:4 G#5:4 C#6:8|A5:12 r:4|F#5:4 A5:4 D6:4 C#6:4|B5:8 G#5:8|A5:16|r:16",
         bass=["R.RRO.R.R.RRO.a."], arp=["0213243502132435"], kit=[BEAT, HATS], fill=[ROLL, "h.h.h.h........."], ins=dict(lead="brass"))])

# By the sea: quick, D major
COAST_A = dict(chords="D|G|Bm|A", lead="D5:2 F#5:2 A5:4 B5:2 A5:6|G5:2 B5:2 D6:4 B5:8|F#5:2 A5:2 D6:4 C#6:2 B5:6|A5:4 E5:4 C#5:8",
               bass=["R.O.R.O.R.O.5.O."], arp=["0.2.4.2.3.4.3.2."], kit=[BEAT, HATS], fill=[ROLL, "h.h.h.h........."])
COAST_B = dict(chords="Em|A|F#m|Bm|G|A|D|D", lead="G5:6 E5:2 B4:8|C#5:6 E5:2 A5:8|A5:6 F#5:2 C#5:8|D5:4 F#5:4 B5:8|D6:4 B5:4 G5:8|E6:4 C#6:4 A5:8|D6:12 A5:4|F#5:16",
               bass=["R.RRO.R.R.R.O.a."], arp=["0123432101234321"], kit=["K..KS..K..K.S...", OFF], fill=[ROLL, "h.h.h.h........."], ins=dict(lead="brass"))
COAST = dict(speed=6, loop=0, ins=dict(lead="saw"), sections=[COAST_A, COAST_A, COAST_B, dict(COAST_A, up=2, ins=dict(lead="reed")), COAST_B])

# The desert, and the city: E minor, heavier
MESA_A = dict(chords="Em|Em|G|A", lead="E5:3 D5:3 E5:2 G5:8|r:4 E5:4 D5:4 B4:4|D5:3 E5:3 G5:2 A5:8|G5:4 E5:4 A5:8",
              bass=["R.RRR.R.O.R.5.R.", "R.RRR.R.O.R.3.a."], arp=["0.0.2.0.3.0.2.0."], kit=["K..KS..K..K.S...", HATS], fill=[ROLL, "h.h.h.h........."])
MESA_B = dict(chords="C|D|Em|Em|C|D|B|B", lead="E5:4 G5:4 C6:8|D6:4 A5:4 F#5:8|G5:4 B5:4 E6:8|D6:4 B5:4 G5:8|C6:6 B5:2 G5:8|A5:6 G5:2 F#5:8|F#5:4 B5:4 D#6:8|B5:16",
              bass=["R.R.O.R.R.R.O.5."], arp=["0123432101234321"], kit=[BEAT, OFF], fill=["K..KS..KSSTTMMLL", NONE], ins=dict(lead="brass"))
MESA = dict(speed=6, loop=0, ins=dict(lead="reed"), sections=[MESA_A, MESA_A, MESA_B])

# Night: slower, A minor, mostly the bass and the bells
NIGHT_A = dict(chords="Am|F|C|G", lead="A5:8 E5:8|F5:4 A5:4 C6:8|G5:8 E5:8|D5:4 G5:4 B5:8",
               bass=["R.R.R.R.O.R.5.R."], arp=["0.2.4.5.4.2.1.2."], kit=[FOUR, "..h...h...h...h."], fill=["K...S...K...S.TL", "..h...h........."])
NIGHT = dict(speed=7, loop=0, ins=dict(lead="bell"), sections=[
    dict(NIGHT_A, lead=None), NIGHT_A,
    dict(chords="Dm|Am|F|E", lead="F5:6 E5:2 D5:8|E5:6 C5:2 A4:8|A5:6 G5:2 F5:8|E5:4 G#5:4 B5:8", bass=["R.RRO.R.R.RRO.a."], arp=["0123432101234321"],
         kit=[BEAT, HATS], fill=[ROLL, "h.h.h.h........."], ins=dict(lead="flute"))])

OVER = dict(speed=8, loop=0, ins=dict(lead="horn"), sections=[
    dict(chords="F|G|A|A", lead="C6:4 A5:4 F5:8|B5:4 G5:4 D5:8|C#5:4 E5:4 A5:8|A5:16", bass=["R-------5-------", "R-------a-------", "R---5---O-------", "R---------------"],
         arp=["0.1.2.3.4.3.2.1.", "0.1.2.3.4.3.2.1.", "0.1.2.3.4.5.6.7.", "0..............."], kit=["K.......S.......", "h...h...h...h..."], fill=["C...............", NONE])])

SONGS = dict(Title=TITLE, Coast=COAST, Mesa=MESA, Night=NIGHT, Over=OVER)
