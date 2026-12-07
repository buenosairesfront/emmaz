**English** · [Español](README.es.md) · [Français](README.fr.md) · [Deutsch](README.de.md) · [日本語](README.ja.md) · [中文](README.zh.md) · [हिन्दी](README.hi.md)

# EMMA Z

A woman who speaks and sings. A script for
[monome norns](https://monome.org/docs/norns/): a real human voice (in
Spanish, German or Japanese) says single words, sings them with melodies, or reads poems that
she writes herself, while her face on the screen moves its mouth with every
syllable.

![EMMA Z reading a poem](docs/poem.png)

- **3 languages**: Spanish (251 words), German and Japanese (from J. L. Bixen),
  each with its own voice; switch in PARAMS > EMMA Z > language
- every word recorded with a neural voice and tuned to 9 notes for singing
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
;install https://github.com/buenosairesfront/emmaz
```

Then **restart norns** (SYSTEM > RESTART) so the `Hablon` engine compiles,
and load **emmaz** from SELECT. The download is about 110 MB (the voice
recordings, three languages).

## Controls

After the intro EMMA asks for the language (ESPAÑOL, DEUTSCH, 日本語): turn
any encoder to choose and press K2 or K3. The last one used comes selected.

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
Voices generated with [Piper](https://github.com/rhasspy/piper):
es_AR daniela, de_DE kerstin (CC0) and ja_JP hi_fi_captain. Words and poem
patterns from J. L. Bixen. The German and Japanese grammar is rule-based and
has not been checked by native speakers.

The code is released under the MIT license. The Japanese voice is trained on
[Hi-Fi-CAPTAIN](https://ast-astrec.nict.go.jp/en/release/hi-fi-captain/)
(CC BY-NC-SA 4.0), so the Japanese audio in `audio/ja/` is for
non-commercial use only and shares that license.
