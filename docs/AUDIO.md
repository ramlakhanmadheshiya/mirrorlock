# Mirrorlock — Audio

All music and sound effects in `assets/audio/music/` and `assets/audio/sfx/` are
**original and fully synthesized** by `tools/synth_audio.py`, using only the
Python standard library. There are no samples, recordings or third-party
material. They are released with the project under CC0 terms.

Format: 16-bit PCM WAV, mono; effects at 44100 Hz, music at 22050 Hz.

```sh
python3 tools/synth_audio.py
```

The script is deterministic (fixed seeds): every rerun produces identical files.

## Effects

| File | Used for | How it is made |
|---|---|---|
| `zip.wav` | a group escaping | a short wooden pluck |
| `bump.wav` | a blocked move | a falling low sine thud with a short noise rattle |
| `heart.wav`, `error.wav` | losing a heart | a falling minor third in a soft triangle wave |
| `crumble.wav` | one or more stones break on the same move | two quiet clay taps and a softer settling tap |
| `hint.wav` | a hint | a quick run of five bell notes |
| `undo.wav` | Undo | a short falling sine sweep |
| `complete.wav` | a level cleared | a seven-note bell arpeggio over a warm pad |
| `fail.wav` | out of hearts | three falling bells over a minor pad |
| `coin.wav`, `unlock.wav`, `click.wav`, `tap.wav` | rewards and UI | short bells and plucks |

## Music

`menu.wav` (about 23 s, 82 BPM) and `play.wav` (30 s, 64 BPM) use soft electric
keys, warm pads and light room reverb. Each loop is rendered with a tail that is folded back onto the start,
so ringing notes carry across the loop point seamlessly; `audio.gd` loops the
whole file.
