#!/usr/bin/env bash
# Stages everything the upstream suite needs on the QNX target into STAGE (copied to /tmp/opt on the target):
#   fx/<absolute host paths>   the upstream test tree and the QNX build tree, at the paths CMake compiled in
#   py/                        the SDP's target Python 3.13 (interpreter, libpython, stdlib, lib-dynload)
#   run-suite.sh               every CTest test as one line (scripts/make-target-suite.py)
# Usage: mosquitto-suite-stage.sh PORT_DIR STAGE     (needs: source qnxsdp-env.sh)
set -euo pipefail
PORT=$1; STAGE=$2
SRC=$PORT/work/src/mosquitto; BLD=$PORT/work/build-qnx/mosquitto
mkdir -p "$STAGE/fx$SRC" "$STAGE/fx$BLD" "$STAGE/py/bin" "$STAGE/py/lib"
cp -r "$SRC/test" "$STAGE/fx$SRC/"
(cd "$BLD" && find . -name CMakeFiles -prune -o \( -type f ! -name '*.o' ! -name '*.a' -print \) | tar -cf - -T -) | tar -C "$STAGE/fx$BLD" -xf -
# libraries the stdlib's C modules load (sqlite3 for the persistence tests), from the SDP
for f in "$QNX_TARGET"/x86_64/usr/lib/libsqlite3.so* "$QNX_TARGET"/x86_64/usr/lib/libffi.so* "$QNX_TARGET"/x86_64/usr/lib/libbz2.so* "$QNX_TARGET"/x86_64/usr/lib/liblzma.so* "$QNX_TARGET"/x86_64/usr/lib/libz.so* "$QNX_TARGET"/x86_64/lib/libz.so*; do
  case $f in *.sym) ;; *) [ -e "$f" ] && cp -a "$f" "$STAGE/py/lib/" ;; esac; done
# the SDP's default libsqlite3 links ICU, which the target image lacks; Python only needs the no-ICU build
N=$(ls "$QNX_TARGET"/x86_64/usr/lib/libsqlite3-noicu.so.1 2>/dev/null) && cp -L --remove-destination "$N" "$STAGE/py/lib/libsqlite3.so.1"
echo "libsqlite3.so.1 needs: $(ntox86_64-readelf -d "$STAGE/py/lib/libsqlite3.so.1" | sed -n 's/.*Shared library: \[\(.*\)\]/\1/p' | tr '\n' ' ')"
# Python: interpreter and libpython from the x86_64 tree, the stdlib from wherever the SDP keeps os.py
cp "$QNX_TARGET/x86_64/usr/bin/python3.13" "$STAGE/py/bin/python3"
for f in "$QNX_TARGET"/x86_64/usr/lib/libpython3*.so*; do case $f in *.sym) ;; *) cp -a "$f" "$STAGE/py/lib/" ;; esac; done
STD=$(find "$QNX_TARGET" -path '*python3.13/os.py' | head -1); STD=$(dirname "$STD")
DYN=$(find "$QNX_TARGET/x86_64" -type d -path '*python3.13/lib-dynload' | head -1)
echo "stdlib: $STD"; echo "lib-dynload: $DYN"
mkdir -p "$STAGE/py/lib/python3.13"
(cd "$STD" && tar --exclude=test --exclude=__pycache__ --exclude=idlelib --exclude=tkinter --exclude='config-3.13*' \
  --exclude=ensurepip --exclude=pydoc_data --exclude='*.sym' -cf - .) | tar -C "$STAGE/py/lib/python3.13" -xf -
# psutil has no QNX backend: stage the port's minimal stand-in (two calls, read with devctl() by qnx-procinfo)
mkdir -p "$STAGE/py/lib/python3.13/site-packages" && cp -r "$PORT/qnx/psutil-qnx/psutil" "$STAGE/py/lib/python3.13/site-packages/"
# the target disk is small: no debug symbols (.sym) and none of the build-only parts of the stdlib
[ -n "$DYN" ] && (cd "$(dirname "$DYN")" && tar --exclude='*.sym' -cf - lib-dynload) | tar -C "$STAGE/py/lib/python3.13" -xf -
for m in "$STAGE"/py/lib/python3.13/lib-dynload/_sqlite3*.so; do echo "$(basename $m) needs: $(ntox86_64-readelf -d "$m" | sed -n 's/.*Shared library: \[\(.*\)\]/\1/p' | tr '\n' ' ')"; done
find "$QNX_TARGET" -name 'libsqlite3*' ! -name '*.sym' | head -5
python3 "$PORT/scripts/make-target-suite.py" "$BLD" /tmp/opt/py/bin/python3 > "$STAGE/run-suite.sh"
echo "suite: $(grep -c '^s=' "$STAGE/run-suite.sh") tests"; du -sh "$STAGE"
