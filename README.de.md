[English](README.md) · [Español](README.es.md) · [Français](README.fr.md) · **Deutsch** · [日本語](README.ja.md) · [中文](README.zh.md) · [हिन्दी](README.hi.md)

# EMMA Z

Eine Frau, die spricht und singt. Ein Script für [monome norns](https://monome.org/docs/norns/): eine echte menschliche Stimme (auf Spanisch, Deutsch oder Japanisch; PARAMS > EMMA Z > language) sagt einzelne Wörter, singt sie als Melodie oder liest Gedichte, die sie selbst schreibt, während ihr Gesicht auf dem Display bei jeder Silbe den Mund bewegt.

![EMMA Z](docs/poem.png)

## Voraussetzungen

- norns (alle: shield, standard oder fates)
- MIDI-Keyboard optional

## Installation

In maiden:

```
;install https://github.com/buenosairesfront/emmaz
```

Dann **norns neu starten** (SYSTEM > RESTART), damit die Engine `Hablon` kompiliert, und **emmaz** unter SELECT laden. Der Download ist etwa 110 MB groß (die Stimmaufnahmen).

## Bedienung

| Bedienelement | Aktion |
|---|---|
| E1 | Wort |
| E2 / E3 | Fader wählen / einstellen |
| K2 kurz | sagt (oder singt) ein Wort; in POEM liest einen Vers |
| K2 halten | PLAY / STOP |
| K3 kurz | Modus: RANDOM → FIXED → POEM |
| K3 halten | SING / SPEAK |
| K3 + E1 | Preset |
| K3 + E2 | Tempo |
| K1 halten | Stimmen halten |

<!-- u-ma:more -->
**Mehr von U-MA:** alle Instrumente und Werkzeuge an einem Ort → [U-MA-Schaufenster](https://github.com/buenosairesfront/U-ma/blob/main/README.de.md)
<!-- /u-ma:more -->

## Credits

Gemacht von [Buenos Aires Front](https://github.com/buenosairesfront) / U-MA. Stimme erzeugt mit [Piper](https://github.com/rhasspy/piper) (es_AR daniela). Wörter und Gedichtmuster von J. L. Bixen. MIT-Lizenz.

Der Code steht unter der MIT-Lizenz. Die japanische Stimme (Hi-Fi-CAPTAIN, CC BY-NC-SA 4.0): das Audio in `audio/ja/` ist nur für nicht-kommerzielle Nutzung.
