[English](README.md) · [Español](README.es.md) · [Français](README.fr.md) · [Deutsch](README.de.md) · **日本語** · [中文](README.zh.md) · [हिन्दी](README.hi.md)

# EMMA Z

話して歌う女性。[monome norns](https://monome.org/docs/norns/) 用のスクリプト：本物の人間の声（スペイン語・ドイツ語・日本語。PARAMS > EMMA Z > language で切り替え）が単語を話し、メロディーで歌い、自分で書いた詩を朗読します。画面の顔は音節ごとに口を動かします。

![EMMA Z](docs/poem.png)

## 必要なもの

- norns（shield、標準、fates いずれも可）
- MIDI キーボード（任意）

## インストール

maiden から：

```
;install https://github.com/buenosairesfront/emmaz
```

その後 **norns を再起動**（SYSTEM > RESTART）して `Hablon` エンジンをコンパイルし、SELECT から **emmaz** を読み込みます。ダウンロードは約 110 MB（声の録音）。

## 操作

| 操作 | 動作 |
|---|---|
| E1 | 単語 |
| E2 / E3 | フェーダーを選ぶ / 調整 |
| K2 短押し | 単語をひとつ話す（歌う）。POEM では詩を一行読む |
| K2 長押し | PLAY / STOP |
| K3 短押し | モード：RANDOM → FIXED → POEM |
| K3 長押し | SING / SPEAK |
| K3 + E1 | プリセット |
| K3 + E2 | テンポ |
| K1 長押し | 声をホールド |

<!-- u-ma:more -->
**U-MA のほかの作品：** すべての楽器とツールをひとつに → [U-MA ショーケース](https://github.com/buenosairesfront/U-ma/blob/main/README.ja.md)
<!-- /u-ma:more -->

## クレジット

[Buenos Aires Front](https://github.com/buenosairesfront) / U-MA 制作。声は [Piper](https://github.com/rhasspy/piper)（es_AR daniela）で生成。単語と詩の型は J. L. Bixen より。MIT ライセンス。

コードは MIT ライセンス。日本語の声（Hi-Fi-CAPTAIN、CC BY-NC-SA 4.0）：`audio/ja/` の音声は非商用に限ります。
