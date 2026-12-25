"""The songs, for tools/music.py: written for this game. Rock for the open roads, a synth pulse for the night.

A song is sections, played in order; the parts of a section play at once.

  chords  a bar each, between |
  lead    a tune: note:sixteenths, r for a rest; bars between |
  two     the second guitar: "twin" (a harmony under the lead), "echo" (the lead again, three sixteenths late),
          or bars' patterns, taken in turn
  bass    patterns too. In a pattern, a character is a sixteenth: R root, O its octave, 5 fifth, 3 third,
          a a step up to the next chord's root, - hold, . rest
  kit     two lines: K kick, S snare, T M L toms / h hat, o open, C crash. A snare rattles on the second line too
  fill    the kit of the section's last bar
  ins     instruments, by part: lead, two
  speed   frames a sixteenth: 5 is 180 beats a minute, 6 is 150, 7 is 129
"""
NONE = "................"
EIGHTS = "h.h.h.h.h.h.h.h."
DRIVE = "h.hhh.hhh.hhh.o."
OFF = "..o...o...o...o."
ROCK = "K.K.S..K..K.S..."
FOUR = "K...S...K...S..."
FAST = "K.S.K.S.K.S.KKS."
ROLL = "K.K.S.SSS.SSTTML"
CRASH = "C.h.h.h.h.h.h.h."
CHUG = "RRR.RRR.RRR.RR5R"
GALLOP = "R.RRR.RRR.RRO.RR"

# ---- The title: E minor, big and simple
TITLE = dict(speed=6, loop=1, ins=dict(lead="lead", two="chug"), sections=[
    dict(chords="Em|Em", two=[CHUG], bass=["R...............", "R.......R...R.R."], kit=["K.......K.......", "h...h...h...h..."], fill=[ROLL, NONE]),
    dict(chords="Em|C|G|D|Em|C|D|B", two=[CHUG], bass=["R.RRR.RRR.RRR.a."], kit=[ROCK, EIGHTS], fill=[ROLL, NONE],
         lead="E5:3 G5:3 B5:4 A5:2 G5:2 A5:2|G5:3 E5:3 C5:4 E5:2 G5:4|B5:3 D6:3 B5:4 A5:2 G5:4|A5:6 F#5:2 D5:2 E5:2 F#5:4|"
              "E5:3 G5:3 B5:4 A5:2 B5:4|C6:3 B5:3 G5:4 E5:2 G5:4|A5:3 B5:3 D6:4 A5:2 D6:4|D#6:6 B5:2 F#5:4 B5:4"),
    dict(chords="C|D|Em|G|C|D|Em|Em", two="twin", bass=["R.R.R.R.R.R.O.a."], kit=[ROCK, DRIVE], fill=[ROLL, NONE], ins=dict(two="twin"),
         lead="G5:6 E5:2 G5:4 C6:4|B5:2 A5:6 F#5:4 A5:4|B5:8 E6:6 D6:2|D6:4 B5:4 G5:8|C6:6 B5:2 C6:4 E6:4|D6:2 C6:2 A5:4 F#5:4 D6:4|E6:16|r:16")])

# ---- Palm Coast: A major, top down
COAST_V = dict(chords="A|G|D|A|A|G|D|E", two=["R-R-..R-R-..5-..", "R-R-..R-R-..O-5-"], bass=["R.R.R.R.R.R.5.a."], kit=[ROCK, EIGHTS], fill=[ROLL, NONE],
               lead="E5:2 r:1 E5:3 A5:4 C#6:4 B5:2|B5:3 A5:3 G5:4 D5:4 r:2|F#5:2 r:1 F#5:3 A5:4 D6:4 C#6:2|C#6:3 B5:3 A5:8 r:2|"
                    "E5:2 r:1 E5:3 A5:4 C#6:4 E6:2|D6:3 B5:3 G5:4 B5:4 r:2|A5:3 D6:3 F#6:4 E6:2 D6:4|E6:12 r:4")
COAST_C = dict(chords="F#m|D|A|E|F#m|D|E|E", two="twin", bass=["R.RRR.RRR.RRR.a."], kit=["K.K.S..KK.K.S..K", DRIVE], fill=[ROLL, NONE], ins=dict(two="twin"),
               lead="C#6:6 A5:2 F#5:4 A5:4|D6:6 C#6:2 A5:8|E6:6 C#6:2 A5:4 C#6:4|B5:12 G#5:4|C#6:6 A5:2 F#5:4 C#6:4|D6:4 E6:4 F#6:4 D6:4|E6:6 D6:2 B5:4 G#5:4|B5:8 E6:6 r:2")
COAST = dict(speed=6, loop=0, ins=dict(lead="lead", two="power"), sections=[
    dict(chords="A|G|D|A", two=["R-R-..R-R-..5-.."], bass=["R.R.R.R.R.R.5.a."], kit=[ROCK, CRASH], fill=[ROCK, EIGHTS]),
    COAST_V, COAST_C, COAST_V, COAST_C,
    dict(chords="D|E|D|E", two=[CHUG], bass=["R.RRO.RRR.RRO.5."], kit=[FOUR, OFF], fill=[ROLL, NONE], ins=dict(two="chug"))])

# ---- Red Mesa: E minor, fast and heavy
MESA_V = dict(chords="Em|Em|G|A|Em|Em|C|D", two=[CHUG, "RRR.RRR.R.5.O.5."], bass=["RRRRRRRRRRRRRRRR", "RRRRRRRRRRRRR.a."], kit=[FAST, EIGHTS], fill=[ROLL, NONE],
              lead="E5:2 E5:2 G5:2 E5:2 A5:2 G5:2 E5:4|r:4 D5:2 E5:6 B4:4|G5:2 G5:2 B5:2 G5:2 D6:4 B5:4|C#6:4 A5:4 E5:8|"
                   "E5:2 E5:2 G5:2 E5:2 A5:2 G5:2 E5:4|r:4 B5:2 A5:2 G5:4 E5:4|C6:4 G5:4 E5:4 G5:4|A5:4 D6:4 F#5:8")
MESA_C = dict(chords="C|D|Em|Em|Am|C|B|B", two="twin", bass=["R.RRR.RRR.RRR.RR"], kit=["K.K.S.K.K.K.S.K.", DRIVE], fill=["S.SSS.SSTTMMLLLL", NONE], ins=dict(two="twin"),
              lead="E6:6 D6:2 C6:8|D6:6 C6:2 A5:8|B5:4 G5:4 E5:4 G5:4|B5:12 r:4|C6:6 B5:2 A5:4 C6:4|E6:8 G5:4 C6:4|D#6:8 F#5:4 B5:4|D#6:4 B5:4 F#6:8")
MESA = dict(speed=5, loop=1, ins=dict(lead="lead", two="chug"), sections=[
    dict(chords="Em|Em|G|A", two=[CHUG, "RRR.RRR.R.5.O.5."], bass=["R.......R......."], kit=[FAST, CRASH], fill=[ROLL, NONE]),
    MESA_V, MESA_C,
    dict(chords="Em|G|Em|A", two=["R--R--R-O-5-3-R-"], bass=[GALLOP], kit=["K..KS..K..K.S...", EIGHTS], fill=[ROLL, NONE], ins=dict(two="power"))])

# ---- Night Drive: A minor, a synth pulse
NIGHT_V = dict(chords="Am|Am|F|G", two="echo", bass=[GALLOP], kit=[FOUR, OFF], fill=["K...S...K...S.SS", OFF], ins=dict(two="pluck"),
               lead="A5:12 G5:2 A5:2|E5:12 r:4|C6:6 B5:2 A5:4 F5:4|B5:6 D6:2 G5:8")
NIGHT = dict(speed=7, loop=1, ins=dict(lead="synth", two="pluck"), sections=[
    dict(chords="Am|Am|F|G", two=["R.O.5.O.R.O.5.O."], bass=[GALLOP], kit=[FOUR, CRASH], fill=["K...S...K...S.SS", OFF]),
    NIGHT_V, NIGHT_V,
    dict(chords="F|G|Am|C|F|G|E|E", two=["ROR5ROR5ROR5RO5O"], bass=["R.RRR.RRR.RRR.a."], kit=["K...S..KK...S...", DRIVE], fill=[ROLL, NONE],
         lead="A5:6 C6:2 F6:8|D6:6 B5:2 G5:8|C6:4 E6:8 C6:4|G5:4 C6:4 E6:8|A5:6 C6:2 F6:4 E6:4|D6:6 E6:2 D6:4 B5:4|E6:8 B5:8|G#5:8 E6:8")])

# ---- Neon City: D minor, with a strut
CITY_V = dict(chords="Dm|Dm|Bb|C|Dm|Dm|Bb|A", two=["..R...R-..R...5-"], bass=["R..R..R.O.R.5.a."], kit=["K..KS.....K.S..K", "h.hhh.hoh.hhh.o."], fill=[ROLL, NONE],
              lead="D5:2 F5:2 A5:3 r:1 A5:2 G5:2 F5:2 G5:2|A5:3 C6:3 D6:6 r:4|D6:2 C6:2 Bb5:3 r:1 Bb5:2 A5:2 F5:4|G5:3 E5:3 C5:4 E5:2 G5:4|"
                   "D5:2 F5:2 A5:3 r:1 A5:2 C6:2 D6:2 F6:2|E6:3 D6:3 A5:6 r:4|Bb5:3 D6:3 F6:4 D6:2 Bb5:4|C#6:6 A5:2 E5:4 A5:4")
CITY_C = dict(chords="Bb|C|Dm|F|Bb|C|A|A", two="twin", bass=["R.RRR.RRR.RRR.a."], kit=["K.K.S..KK.K.S..K", DRIVE], fill=[ROLL, NONE], ins=dict(two="twin"),
              lead="F5:4 Bb5:4 D6:8|E6:6 D6:2 C6:8|D6:4 A5:4 F5:4 A5:4|C6:12 A5:4|D6:6 C6:2 Bb5:4 D6:4|E6:4 G6:4 E6:4 C6:4|C#6:8 A5:4 E6:4|E6:12 r:4")
CITY = dict(speed=6, loop=1, ins=dict(lead="lead", two="power"), sections=[
    dict(chords="Dm|Dm|Bb|C", two=["..R...R-..R...5-"], bass=["R..R..R.O.R.5.a."], kit=["K..KS.....K.S..K", CRASH], fill=[ROLL, NONE]),
    CITY_V, CITY_C])

# ---- Out of time: once
OVER = dict(speed=7, loop=0, ins=dict(lead="lead", two="twin"), sections=[
    dict(chords="C|D|Em|Em", lead="E5:4 G5:4 C6:8|D6:4 A5:4 F#5:8|G5:4 F#5:4 E5:8|E5:16", two="twin", bass=["R-------R---5---", "R-------R---a---", "R---5---R-------", "R---------------"],
         kit=["K.......S.......", "h...h...h...h..."], fill=["K...............", "C..............."])])

SONGS = dict(Title=TITLE, Coast=COAST, Mesa=MESA, Night=NIGHT, Over=OVER, City=CITY)
