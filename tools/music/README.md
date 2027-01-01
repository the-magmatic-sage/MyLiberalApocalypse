# The soundtrack

Written note by note in `songs.py` and played by `studio.py`. No song generator, no loops and no recordings of anyone else's music. Guitars, synth bass, kick, snare and ambience are pure code. The other instruments come from FluidR3, a free instrument library (MIT licence).

```
sudo apt install fluidsynth fluid-soundfont-gm ffmpeg
pip install numpy scipy soundfile pyloudnorm mido
python3 tools/music/songs.py            all tracks, about a minute
python3 tools/music/songs.py texas      one track
```

| File | Where it plays | Tempo, key, length |
| --- | --- | --- |
| `title` | Title, hero select | 96, D minor, 80 s |
| `texas_calm` + `texas_fight` | Mission 1. Same length, played together; the fight layer fades in as zombies get close | 120, E minor, 80 s |
| `boss` | Lawnmower Larry, The Board | 150, D minor, 77 s |
| `last_stand` | The 90-second van hold | 140, E minor then F# minor, 89 s |
| `ending` | After the victory sting | 80, D major, 72 s |
| `level_up`, `boss_arrives`, `victory`, `defeat` | Short stings | 3 to 6 s |
| `texas_dusk` | Ambience under Mission 1 | 48 s |

`THEME` in `songs.py` is the main tune. The title, last stand and ending all use it.
