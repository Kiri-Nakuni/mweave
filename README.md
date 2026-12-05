# mweave

TeX Live (web2c) の WEAVE を、UTF-8 のマルチバイト文字（日本語など）に対応させる change ファイルです。

## 使い方

```sh
./build.sh          # ビルドして ~/.local/bin/mweave に入れる (PREFIX=... で変更可)
mweave foo.web      # foo.tex ができる。upTeX などで組版する
```

`weave.web`（Knuth）と `weave.ch`（TeX Live）はこのリポジトリに含めていません。
[CTAN](https://ctan.org/pkg/weave) と [texlive-source](https://github.com/TeX-Live/texlive-source/tree/trunk/texk/web2c) から入手し、`build.sh` と同じディレクトリに置いてください。

## 構成

```
weave.web            Knuth の原典（変更しない）
  + weave.ch         TeX Live (web2c) の change ファイル（変更しない）
    + mweave.ch      マルチバイト対応の差分だけ。これを公開する
```

`tie -m mweave.web weave.web weave.ch mweave.ch` で重ねる。
`tie` は「前の change ファイルが書き換えた行」をまたぐ書き換えを受け付けない（`Sections do not match` になる）。
そのため、`weave.ch` が触った行（break_out の `if (d="\")...` の2行など）は避けて、チャンクを細かく分けてある。

## 「break_out だけ」では足りなかった理由

1. **break_out**（地の文の行分割）
   空白のない日本語の行は、最終手段の「Line had to be broken」に落ち、1文字の途中に `%` が入って UTF-8 が壊れていた。
   → 2つのマルチバイト文字の間でも（`%` 付きで）切れるようにした。
   最終手段で切る場合も、文字の途中では切らない。
   pTeX/upTeX では制御綴の名前に和文を含められるので、`\あいう` の途中では切らない。
2. **Pascal 部分の文字列・コメント**
   weave は tok_mem の中で `@'200..@'377` を制御コード（force, math_rel など）に使っている。
   そのため、UTF-8 のバイトが制御コードと取り違えられ、`\&{file}` のようなゴミになっていた。
   → コメントや文字列から写すバイト（128 以上）には `@'400` を足して格納し、`get_output` でそのまま出力する。
   `@'400` 以上 `id_flag`（10240）未満の値はもともと使われていない。

ASCII だけの入力では、本家 weave と出力がバイト単位で一致する（weave.web 自身で確認済み）。

## ビルドに何が要るか、なぜか（`build.sh` が全部やる）

web2c 版の weave は、`tangle` で Pascal を作り、それを **web2c という変換器で C に変換して** gcc でコンパイルする。
TeX Live のバイナリ配布には、この変換の道具が入っていない。そのため texlive-source から取ってくる。

| 要るもの | なぜ |
|---|---|
| `web2c`, `fixwrites`（texk/web2c/web2c/） | Pascal → C の変換器。生成済みの parser/lexer の `.c` があるので bison/flex は不要 |
| `common.defines` | web2c に型や関数名（`cinttype` など）を教える |
| kpathsea（静的ライブラリ） | weave.ch がファイル探索に使う。システムの libkpathsea6 にはヘッダが無いので自前でビルドする |
| libweb2c（texk/web2c/lib/ の数ファイル） | `main()` や open/close、使い方の表示など、web2c 製プログラム共通の実行時ルーチン |
| `w2c/c-auto.h` | 本来は web2c 全体の configure が作る。重いので、必要な数行を手で書いて置く |
| `-DWEAVE` | help.h の `WEAVEHELP`（`--help` の文面）を使うため。文面は weave のまま |

ハマりどころ:

- `tangle -underlines` を付けてはいけない。`c_int_type` → `cinttype` の変換が要る。
- kpathsea のビルドディレクトリ名は `kpathsea` でなければならない（`<kpathsea/c-auto.h>` を探すため）。
- kpathsea は「実行ファイルの場所」から texmf.cnf を探す。
  そのため、`~/.local/bin/mweave` は `TEXMFCNF` を設定してから本体（`~/.local/libexec/mweave/mweave`）を呼ぶラッパーにしてある。

## 先行研究

「weave（Pascal WEB）をマルチバイト対応させたもの」は、検索では見つからなかった。
近いものはどれも weave 本体ではない: pTeX/upTeX 本体、web2c の p/up 系ツール（pbibtex, pdvitype など。`ptexdir/kanji.h` を使う）、
CWEB の UTF-8 対応。

## 未対応

- Pascal コードの中（文字列・コメントの外）に生のマルチバイト文字を書いた場合。Pascal として不正なので放置。
- 索引の並びはバイト順（UTF-8 なのでコードポイント順）。五十音順ではない。
- UTF-8 前提。EUC-JP / Shift_JIS は考えていない。

## ライセンス

このリポジトリのファイル（mweave.ch, build.sh など）は [MIT-0](LICENSE) です。
重ねる元の `weave.web` は Knuth の、`weave.ch` は TeX Live の条件に従います。
