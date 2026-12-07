[English](README.md) · [Español](README.es.md) · [Français](README.fr.md) · [Deutsch](README.de.md) · [日本語](README.ja.md) · [中文](README.zh.md) · **हिन्दी**

# EMMA Z

एक औरत जो बोलती और गाती है। [monome norns](https://monome.org/docs/norns/) के लिए स्क्रिप्ट: असली इंसानी आवाज़ (स्पेनिश, जर्मन या जापानी में; PARAMS > EMMA Z > language) शब्द बोलती है, उन्हें धुन में गाती है या अपनी लिखी कविताएँ पढ़ती है, और स्क्रीन पर उसका चेहरा हर अक्षर के साथ होंठ हिलाता है।

![EMMA Z](docs/poem.png)

## ज़रूरतें

- norns (कोई भी: shield, standard या fates)
- MIDI कीबोर्ड वैकल्पिक

## इंस्टॉल

maiden से:

```
;install https://github.com/buenosairesfront/emmaz
```

फिर **norns रीस्टार्ट करें** (SYSTEM > RESTART) ताकि `Hablon` इंजन कंपाइल हो, और SELECT से **emmaz** लोड करें। डाउनलोड लगभग 110 MB है (आवाज़ की रिकॉर्डिंग)।

## नियंत्रण

| नियंत्रण | काम |
|---|---|
| E1 | शब्द |
| E2 / E3 | फ़ेडर चुनें / बदलें |
| K2 छोटा दबाएँ | एक शब्द बोलती (या गाती) है; POEM में एक पंक्ति पढ़ती है |
| K2 दबाए रखें | PLAY / STOP |
| K3 छोटा दबाएँ | मोड: RANDOM → FIXED → POEM |
| K3 दबाए रखें | SING / SPEAK |
| K3 + E1 | प्रीसेट |
| K3 + E2 | टेम्पो |
| K1 दबाए रखें | आवाज़ें रोके रखें |

<!-- u-ma:more -->
**U-MA से और:** सारे इंस्ट्रूमेंट और टूल एक जगह → [U-MA शोकेस](https://github.com/buenosairesfront/U-ma/blob/main/README.hi.md)
<!-- /u-ma:more -->

## श्रेय

[Buenos Aires Front](https://github.com/buenosairesfront) / U-MA द्वारा बनाया गया। आवाज़ [Piper](https://github.com/rhasspy/piper) (es_AR daniela) से बनाई गई। शब्द और कविता के ढाँचे J. L. Bixen से। MIT लाइसेंस।

कोड MIT लाइसेंस में है। जापानी आवाज़ (Hi-Fi-CAPTAIN, CC BY-NC-SA 4.0): `audio/ja/` का ऑडियो सिर्फ़ गैर-व्यावसायिक उपयोग के लिए है।
