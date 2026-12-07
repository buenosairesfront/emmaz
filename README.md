**English** · [Español](README.es.md) · [Français](README.fr.md) · [Deutsch](README.de.md) · [日本語](README.ja.md) · [中文](README.zh.md) · [हिन्दी](README.hi.md)

# EMMA Z

A woman who speaks and sings. A script for
[monome norns](https://monome.org/docs/norns/): a real human voice (in
Spanish) says single words, sings them with melodies, or reads poems that
she writes herself, while her face on the screen moves its mouth with every
syllable.

![EMMA Z reading a poem](docs/poem.png)

- **251 words** recorded with a neural voice, tuned to 9 notes for singing
- **SPEAK or SING**: spoken words, or sung ones held across several notes
- **RANDOM, FIXED or POEM**: a random word, always the same one, or whole
  verses read like someone reading aloud
- **PLAY**: speaks or sings on its own, in time (internal clock or MIDI clock)
- **AUTO POEM**: stanza after stanza at her own pace
- **MIDI keyboard**: every note sings the next word
- 8 presets, echo and reverb

## Requirements

- norns (any: shield, standard or fates)
- MIDI keyboard optional

## Install

From maiden:

```
;install https://github.com/buenosairesfront/EMMA_Z
```

Then **restart norns** (SYSTEM > RESTART) so the `Hablon` engine compiles,
and load **EMMA_Z** from SELECT. The download is about 110 MB (the voice
recordings).

## Controls

| control | action |
|---|---|
| E1 | word |
| E2 / E3 | choose / adjust a fader (the panel fades in and out by itself) |
| K2 tap | say (or sing) one word; in POEM, read one verse |
| K2 hold | PLAY / STOP |
| K3 tap | word mode: RANDOM → FIXED → POEM |
| K3 hold | SING / SPEAK |
| K3 + E1 | preset |
| K3 + E2 | tempo |
| K3 + E3 | word mode |
| K1 hold | hold voices on/off |

AUTO POEM, reverb and the rest are in PARAMS > EMMA Z.

## Files

- `EMMA_Z.lua`: the script
- `hablon.lua`: the first, simpler version (no face)
- `lib/Engine_Hablon.sc`: the SuperCollider engine
- `lib/escena/`: the face, pre-rendered for the screen
- `audio/`: the voice (spoken, sung and whole verses)
- `tools/`: how the voice was made on a computer (Piper + WORLD, Python)

<!-- u-ma:more -->
**More from U-MA:** every instrument and tool in one place → [U-MA showcase](https://github.com/buenosairesfront/U-ma)
<!-- /u-ma:more -->

## Credits

Made by [Buenos Aires Front](https://github.com/buenosairesfront) / U-MA.
Voice generated with [Piper](https://github.com/rhasspy/piper)
(es_AR daniela). Words and poem patterns from J. L. Bixen.
Released under the MIT license.
