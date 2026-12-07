[English](README.md) · [Español](README.es.md) · **Français** · [Deutsch](README.de.md) · [日本語](README.ja.md) · [中文](README.zh.md) · [हिन्दी](README.hi.md)

# EMMA Z

Une femme qui parle et qui chante. Un script pour [monome norns](https://monome.org/docs/norns/) : une vraie voix humaine (en espagnol, allemand ou japonais ; PARAMS > EMMA Z > language) dit des mots, les chante en mélodie ou lit des poèmes qu'elle écrit elle-même, pendant que son visage à l'écran bouge la bouche à chaque syllabe.

![EMMA Z](docs/poem.png)

## Prérequis

- norns (toutes : shield, standard ou fates)
- clavier MIDI optionnel

## Installation

Depuis maiden :

```
;install https://github.com/buenosairesfront/emmaz
```

Puis **redémarrez norns** (SYSTEM > RESTART) pour compiler le moteur `Hablon`, et chargez **emmaz** depuis SELECT. Le téléchargement fait environ 110 Mo (les enregistrements de la voix).

## Commandes

| commande | action |
|---|---|
| E1 | mot |
| E2 / E3 | choisir / régler un fader |
| K2 court | dit (ou chante) un mot ; en POEM, lit un vers |
| K2 maintenu | PLAY / STOP |
| K3 court | mode : RANDOM → FIXED → POEM |
| K3 maintenu | SING / SPEAK |
| K3 + E1 | preset |
| K3 + E2 | tempo |
| K1 maintenu | tenir les voix |

<!-- u-ma:more -->
**Plus de U-MA :** tous les instruments et outils au même endroit → [vitrine U-MA](https://github.com/buenosairesfront/U-ma/blob/main/README.fr.md)
<!-- /u-ma:more -->

## Crédits

Fait par [Buenos Aires Front](https://github.com/buenosairesfront) / U-MA. Voix générée avec [Piper](https://github.com/rhasspy/piper) (es_AR daniela). Mots et modèles de poème de J. L. Bixen. Licence MIT.

Le code est sous licence MIT. La voix japonaise (Hi-Fi-CAPTAIN, CC BY-NC-SA 4.0) : l'audio de `audio/ja/` est réservé à un usage non commercial.
