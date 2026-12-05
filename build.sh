#!/bin/sh
# build.sh -- weave.web + mweave.ch から mweave を作り、~/.local に入れる。
# 使い方:  ./build.sh            (ビルドとインストール)
#          PREFIX=... で入れ先を変えられる (既定は ~/.local)。
# 必要なもの: TeX Live (tie, tangle, kpsewhich), gcc, make, git, sh。bison/flex は不要。
# 理由は NOTES.md を参照。
set -eu

HERE=$(cd "$(dirname "$0")" && pwd)
PREFIX=${PREFIX:-$HOME/.local}
WORK=${WORK:-$HERE/_build}
TS=$WORK/texlive-source
W2=$TS/texk/web2c

mkdir -p "$WORK"

# 1. texlive-source から必要な部分だけを取ってくる (sparse checkout)
if [ ! -d "$TS/.git" ]; then
  git clone -q --depth 1 --filter=blob:none --sparse \
    https://github.com/TeX-Live/texlive-source.git "$TS"
  (cd "$TS" && git sparse-checkout set --no-cone \
    '/build-aux/' '/m4/' '/texk/kpathsea/' \
    '/texk/web2c/web2c/' '/texk/web2c/lib/' '/texk/web2c/w2c/' \
    '/texk/web2c/*.h' '/texk/web2c/*.in')
fi

# 2. kpathsea (静的ライブラリ)。ビルドディレクトリ名は kpathsea でなければならない
#    (config.h が <kpathsea/c-auto.h> を探すため)。
if [ ! -f "$WORK/kpathsea/.libs/libkpathsea.a" ]; then
  mkdir -p "$WORK/kpathsea"
  (cd "$WORK/kpathsea" && "$TS/texk/kpathsea/configure" -q \
      --disable-shared --enable-static >cfg.log 2>&1 &&
   make -s libkpathsea.la >mk.log 2>&1)
fi
KPSE=$WORK/kpathsea/.libs/libkpathsea.a

# 3. web2c 全体の configure の代わりに、最小限の w2c/c-auto.h を置く
mkdir -p "$WORK/w2c"
cat > "$WORK/w2c/c-auto.h" <<'EOF'
#define HAVE_ASSERT_H 1
#define HAVE_ERRNO_H 1
#define HAVE_FLOAT_H 1
#define HAVE_LIMITS_H 1
#define HAVE_INTTYPES_H 1
#define HAVE_STDINT_H 1
#define HAVE_FSEEKO 1
#define HAVE_FTELLO 1
#define HAVE_GETTIMEOFDAY 1
#define HAVE_SYS_TIME_H 1
#define HAVE_LOCALE_H 1
#define HAVE_LANGINFO_H 1
#define HAVE_MKSTEMP 1
#define HAVE_MKDTEMP 1
#define SIZEOF_LONG 8
#define SIZEOF_OFF_T 8
#define SIZEOF_INT 4
#define WEB2CVERSION " (TeX Live, mweave)"
EOF
CFLAGS="-O2 -w -DHAVE_CONFIG_H -I$WORK -I$W2 -I$TS/texk"

# 4. Pascal→C 変換器 (web2c, fixwrites)。パーサとレキサは生成済みの .c を使う
S=$W2/web2c
gcc $CFLAGS -I$S -o "$WORK/web2c" $S/main.c $S/web2c-parser.c $S/web2c-lexer.c $S/kps.c "$KPSE"
gcc $CFLAGS -I$S -o "$WORK/fixwrites" $S/fixwrites.c $S/kps.c "$KPSE"

# 5. libweb2c (weave が使う小さな実行時ライブラリ)
mkdir -p "$WORK/libw"
(cd "$WORK/libw" && rm -f *.o libweb2c.a &&
 for f in main openclose uexit usage version printversion chartostring \
          eofeoln inputint input2int zround basechsuffix fprintreal setupvar; do
   gcc $CFLAGS -c "$W2/lib/$f.c"; done && ar rcs libweb2c.a *.o)

# 6. tangle → web2c → fixwrites → gcc
cd "$WORK"
# weave.web に TeX Live の weave.ch、その上に mweave.ch を重ねる
tie -m mweave.web "$HERE/weave.web" "$HERE/weave.ch" "$HERE/mweave.ch" >/dev/null
tangle mweave.web                          # mweave.p ができる
cat "$S/common.defines" mweave.p | ./web2c -hcpascal.h -cmweave \
  | ./fixwrites mweave > mweave.c
if grep -q @error@ mweave.c mweave.h; then echo "web2c conversion failed" >&2; exit 1; fi
# -DWEAVE: help.h の WEAVEHELP (使い方の表示) を使うため
gcc $CFLAGS -DWEAVE -o mweave mweave.c libw/libweb2c.a "$KPSE" -lm

# 7. インストール。kpathsea は実行ファイルの場所から texmf.cnf を探すので、
#    TeX Live の外に置く場合は TEXMFCNF を教えるラッパーを介する。
mkdir -p "$PREFIX/libexec/mweave" "$PREFIX/bin"
install -m 755 mweave "$PREFIX/libexec/mweave/mweave"
cat > "$PREFIX/bin/mweave" <<EOF
#!/bin/sh
: "\${TEXMFCNF:=\$(kpsewhich -var-value=TEXMFCNF)}"
export TEXMFCNF
exec "$PREFIX/libexec/mweave/mweave" "\$@"
EOF
chmod 755 "$PREFIX/bin/mweave"
echo "installed: $PREFIX/bin/mweave"
