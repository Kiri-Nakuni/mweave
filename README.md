# mweave

TeX Live (web2c) の WEAVE を、UTF-8 のマルチバイト文字（日本語など）に対応させる change ファイルです。
TANGLE 側は [mtangle](https://github.com/Kiri-Nakuni/mtangle) を使ってください。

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

## 未対応

- Pascal コードの中（文字列・コメントの外）に生のマルチバイト文字を書いた場合。Pascal として不正なので放置。
- 索引の並びはバイト順（UTF-8 なのでコードポイント順）。五十音順ではない。
- UTF-8 前提。EUC-JP / Shift_JIS は考えていない。

## ライセンス

このリポジトリのファイル（mweave.ch, build.sh など）は [MIT-0](LICENSE) です。
重ねる元の `weave.web` は Knuth の、`weave.ch` は TeX Live の条件に従います。
