[English](README.md) · [Español](README.es.md) · [Français](README.fr.md) · [Deutsch](README.de.md) · [日本語](README.ja.md) · **中文** · [हिन्दी](README.hi.md)

# EMMA Z

一个会说话也会唱歌的女人。[monome norns](https://monome.org/docs/norns/) 脚本：真实的人声（西班牙语、德语或日语；在 PARAMS > EMMA Z > language 切换）说出单词、用旋律唱出来，或朗读她自己写的诗，屏幕上她的脸随每个音节动嘴。

![EMMA Z](docs/poem.png)

## 需要

- norns（shield、标准版或 fates 均可）
- MIDI 键盘（可选）

## 安装

在 maiden 中：

```
;install https://github.com/buenosairesfront/emmaz
```

然后**重启 norns**（SYSTEM > RESTART）以编译 `Hablon` 引擎，再从 SELECT 载入 **emmaz**。下载约 110 MB（人声录音）。

## 操作

| 操作 | 功能 |
|---|---|
| E1 | 单词 |
| E2 / E3 | 选择 / 调节推子 |
| K2 短按 | 说（或唱）一个单词；POEM 模式下读一行诗 |
| K2 长按 | PLAY / STOP |
| K3 短按 | 模式：RANDOM → FIXED → POEM |
| K3 长按 | SING / SPEAK |
| K3 + E1 | 预设 |
| K3 + E2 | 速度 |
| K1 长按 | 保持声音 |

<!-- u-ma:more -->
**更多 U-MA 作品：** 所有乐器和工具汇集一处 → [U-MA 展示](https://github.com/buenosairesfront/U-ma/blob/main/README.zh.md)
<!-- /u-ma:more -->

## 致谢

由 [Buenos Aires Front](https://github.com/buenosairesfront) / U-MA 制作。人声由 [Piper](https://github.com/rhasspy/piper)（es_AR daniela）生成。单词与诗的模板来自 J. L. Bixen。MIT 许可。

代码采用 MIT 许可。日语人声（Hi-Fi-CAPTAIN，CC BY-NC-SA 4.0）：`audio/ja/` 中的音频仅限非商业用途。
