[English](README.md) · **Español** · [Français](README.fr.md) · [Deutsch](README.de.md) · [日本語](README.ja.md) · [中文](README.zh.md) · [हिन्दी](README.hi.md)

# EMMA Z

Una mujer que habla y canta. Un script para
[monome norns](https://monome.org/docs/norns/): una voz humana real dice
palabras sueltas, las canta con melodías o lee poemas que escribe ella
misma, mientras su cara en la pantalla mueve la boca con cada sílaba.

![EMMA Z leyendo un poema](docs/poem.png)

- **251 palabras** grabadas con una voz neuronal, afinadas en 9 notas para cantar
- **SPEAK o SING**: palabras dichas, o cantadas sosteniendo varias notas
- **RANDOM, FIXED o POEM**: una palabra al azar, siempre la misma, o versos
  enteros leídos como alguien que lee en voz alta
- **PLAY**: habla o canta sola, a tempo (reloj interno o MIDI clock)
- **AUTO POEM**: estrofa tras estrofa, a su ritmo
- **teclado MIDI**: cada nota canta la palabra siguiente
- 8 presets, eco y reverb

## Requisitos

- norns (cualquiera: shield, estándar o fates)
- teclado MIDI opcional

## Instalación

Desde maiden:

```
;install https://github.com/buenosairesfront/EMMA_Z
```

Después **reiniciá la norns** (SYSTEM > RESTART) para que compile el motor
`Hablon`, y cargá **EMMA_Z** desde SELECT. La descarga pesa unos 110 MB (las
grabaciones de la voz).

## Controles

| control | acción |
|---|---|
| E1 | palabra |
| E2 / E3 | elegir / ajustar un fader (el panel aparece y se va solo) |
| K2 tocado | dice (o canta) una palabra; en POEM, lee un verso |
| K2 mantenido | PLAY / STOP |
| K3 tocado | modo de palabra: RANDOM → FIXED → POEM |
| K3 mantenido | SING / SPEAK |
| K3 + E1 | preset |
| K3 + E2 | tempo |
| K3 + E3 | modo de palabra |
| K1 mantenido | retener voces on/off |

AUTO POEM, la reverb y lo demás están en PARAMS > EMMA Z.

## Archivos

- `EMMA_Z.lua`: el script
- `hablon.lua`: la primera versión, más simple (sin cara)
- `lib/Engine_Hablon.sc`: el motor de SuperCollider
- `lib/escena/`: la cara, ya preparada para la pantalla
- `audio/`: la voz (hablada, cantada y versos enteros)
- `tools/`: cómo se hizo la voz en la compu (Piper + WORLD, Python)

<!-- u-ma:more -->
**Más de U-MA:** todos los instrumentos y herramientas en un lugar → [muestrario U-MA](https://github.com/buenosairesfront/U-ma/blob/main/README.es.md)
<!-- /u-ma:more -->

## Créditos

Hecho por [Buenos Aires Front](https://github.com/buenosairesfront) / U-MA.
Voz generada con [Piper](https://github.com/rhasspy/piper) (es_AR daniela).
Palabras y moldes de poema de J. L. Bixen. Licencia MIT.
