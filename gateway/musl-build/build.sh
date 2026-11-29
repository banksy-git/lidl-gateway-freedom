#!/bin/bash
# runs INSIDE the lexra-toolchain container. Rebuilds musl 1.2.6 (jnilo1 patches + no-rdhwr)
# and links serialgateway against it. Mount /w (musl-1.2.6.tar.gz, sg/, musl-no-rdhwr.patch, out/).
set -euo pipefail
B=/tmp/musl-build; rm -rf $B; mkdir -p $B; cd $B
tar xzf /w/musl-1.2.6.tar.gz; cd musl-1.2.6
for p in /home/builder/patches/musl/1.2.6/*.patch; do patch -p1 -s < "$p"; echo "applied $(basename $p)"; done
patch -p1 < /w/musl-no-rdhwr.patch
python3 - <<'PY'
import re
p = "arch/mips/pthread_arch.h"
s = open(p).read()
new = "extern uintptr_t __lexra_tp;\nstatic inline uintptr_t __get_tp()\n{\n\treturn __lexra_tp;\n}\n"
s, n = re.subn(r"static inline uintptr_t __get_tp\(\)\n\{.*?\n\}\n", new, s, count=1, flags=re.S)
assert n == 1, "__get_tp not found"
open(p, "w").write(s)
print("pthread_arch.h: __get_tp -> __lexra_tp")
PY
grep -rn "rdhwr\|0x7c03e83b" arch/mips/ src/ || echo "no rdhwr left in arch/mips + src"
CC=mips-lexra-linux-musl-gcc ./configure --target=mips-lexra-linux-musl --prefix=$B/inst --disable-shared >/dev/null
make -j"$(nproc)" >/dev/null && make install >/dev/null
# sysroot is read-only (crosstool-NG): point gcc at the rebuilt musl instead
cd /w/sg
mips-lexra-linux-musl-gcc -Os -static -Wall -fno-stack-protector -B$B/inst/lib -L$B/inst/lib -DVERSION="\"${VERSION:-Release-1.2-nodelay}\"" main.c serial.c -o /w/out/serialgateway-notp
mips-lexra-linux-musl-strip /w/out/serialgateway-notp
mips-lexra-linux-musl-objdump -d /w/out/serialgateway-notp > /w/out/dis-notp.txt
RDHWR=$(grep -c -E '7c03e83b|rdhwr' /w/out/dis-notp.txt || true)
echo "rdhwr count: $RDHWR  lwl/lwr/swl/swr: $(grep -c -E '\s(lwl|lwr|swl|swr)\s' /w/out/dis-notp.txt || true)"
file /w/out/serialgateway-notp; md5sum /w/out/serialgateway-notp
# the stock kernel kills the binary on any rdhwr, so refuse to produce one
[ "$RDHWR" -eq 0 ] || { echo "error: rdhwr left in binary" >&2; exit 1; }
