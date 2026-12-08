#!/usr/bin/env bash
# Builds upstream Mosquitto with this repository's porting layer.
#   scripts/build.sh qnx     cross-build for QNX 8.0 x86_64 (source qnxsdp-env.sh first)
#   scripts/build.sh linux   native Linux build of the same sources (the baseline)
# Output: out/<target>/ (installed tree, plus the unit-test binaries under out/<target>/tests)
set -euo pipefail
TARGET=${1:?qnx or linux}
HERE=$(cd "$(dirname "$0")/.." && pwd)
. "$HERE/scripts/versions.env"
W=$HERE/work; SRC=$W/src; B=$W/build-$TARGET; STAGE=$W/stage-$TARGET; OUT=$HERE/out/$TARGET
mkdir -p "$SRC" "$B" "$STAGE" "$OUT"
JOBS=$(nproc 2>/dev/null || echo 4)
CM=(-DCMAKE_BUILD_TYPE=${BUILD_TYPE:-Release} -DCMAKE_INSTALL_PREFIX="$STAGE" -DCMAKE_PREFIX_PATH="$STAGE")
if [ "$TARGET" = qnx ]; then
  CM+=(-DCMAKE_TOOLCHAIN_FILE="$HERE/qnx/qnx-x86_64.toolchain.cmake" -DQNX_STAGE="$STAGE")
  # QNX keeps dlopen() and friends in libc and ships no libdl; CMake's OpenSSL targets still ask for -ldl, so an
  # empty archive satisfies the link without changing what the binaries use.
  mkdir -p "$STAGE/lib"
  [ -f "$STAGE/lib/libdl.a" ] || ntox86_64-ar rc "$STAGE/lib/libdl.a" 2>/dev/null || x86_64-pc-nto-qnx8.0.0-ar rc "$STAGE/lib/libdl.a"
  # HTTP API listener: libmicrohttpd (with gnutls) cross-built for QNX by the Dribble repo's qnx-mhd.yml, passed in
  # as QNX_HTTP=<dir with lib/ and include/>. Only the stage's pkg-config files are searched, never the host's.
  export PKG_CONFIG_LIBDIR="$STAGE/lib/pkgconfig"; mkdir -p "$PKG_CONFIG_LIBDIR"
  if [ -n "${QNX_HTTP:-}" ]; then
    cp -a "$QNX_HTTP"/lib/*.so* "$STAGE/lib/"; mkdir -p "$STAGE/include"; cp -a "$QNX_HTTP"/include/. "$STAGE/include/"
    V=$(sed -n 's/^Version: *//p' "$QNX_HTTP"/lib/pkgconfig/libmicrohttpd.pc)
    printf 'prefix=%s\nlibdir=${prefix}/lib\nincludedir=${prefix}/include\n\nName: libmicrohttpd\nDescription: libmicrohttpd for QNX\nVersion: %s\nLibs: -L${libdir} -lmicrohttpd\nCflags: -I${includedir}\n' "$STAGE" "$V" > "$PKG_CONFIG_LIBDIR/libmicrohttpd.pc"
    echo "libmicrohttpd $V for QNX from $QNX_HTTP"
  fi
  CM+=(-DCMAKE_EXE_LINKER_FLAGS="-L$STAGE/lib -Wl,-rpath-link,$STAGE/lib -lsocket" -DCMAKE_SHARED_LINKER_FLAGS="-L$STAGE/lib -Wl,-rpath-link,$STAGE/lib -lsocket" -DCMAKE_MODULE_LINKER_FLAGS="-L$STAGE/lib -Wl,-rpath-link,$STAGE/lib -lsocket")
fi

fetch() { # name url tag
  [ -d "$SRC/$1" ] || git clone -q --depth 1 -b "$3" "$2" "$SRC/$1"
}
fetch mosquitto https://github.com/eclipse-mosquitto/mosquitto "$MOSQUITTO_TAG"
fetch cjson https://github.com/DaveGamble/cJSON "$CJSON_TAG"
fetch cunit https://gitlab.com/cunity/cunit.git "$CUNIT_TAG"
fetch googletest https://github.com/google/googletest "$GTEST_TAG"

# Porting layer: apply each patch once.
cd "$SRC/mosquitto"
for p in "$HERE"/patches/*.patch; do
  git apply --check "$p" 2>/dev/null && git apply "$p" && echo "applied $(basename "$p")" || git apply -R --check "$p" 2>/dev/null || { echo "patch $p does not apply"; exit 1; }
done

cmake -S "$SRC/cjson" -B "$B/cjson" "${CM[@]}" -DENABLE_CJSON_TEST=OFF -DBUILD_SHARED_LIBS=OFF -DENABLE_CJSON_UTILS=OFF -DCMAKE_POSITION_INDEPENDENT_CODE=ON >/dev/null
cmake --build "$B/cjson" -j"$JOBS" >/dev/null && cmake --install "$B/cjson" >/dev/null
cmake -S "$SRC/cunit" -B "$B/cunit" "${CM[@]}" -DCUNIT_DISABLE_TESTS=ON -DCUNIT_DISABLE_EXAMPLES=ON -DBUILD_SHARED_LIBS=OFF >/dev/null
cmake --build "$B/cunit" -j"$JOBS" >/dev/null && cmake --install "$B/cunit" >/dev/null
cmake -S "$SRC/googletest" -B "$B/googletest" "${CM[@]}" -DBUILD_GMOCK=ON -DBUILD_SHARED_LIBS=OFF >/dev/null
cmake --build "$B/googletest" -j"$JOBS" >/dev/null && cmake --install "$B/googletest" >/dev/null

cmake -S "$SRC/mosquitto" -B "$B/mosquitto" "${CM[@]}" -DCMAKE_INSTALL_PREFIX="$OUT" \
  -DWITH_TLS=ON -DWITH_TESTS=ON -DWITH_LTO=OFF -DWITH_CTRL_SHELL=OFF -DWITH_LIB_CPP=ON -DWITH_DOCS=OFF \
  -DCUnit_INCLUDE_DIR="$STAGE/include" -DCUnit_LIBRARY="$(ls "$STAGE"/lib*/libcunit.a | head -1)"
cmake --build "$B/mosquitto" -j"$JOBS" 2>&1 | grep -E "error|Error|warning: impl|Linking|Built target" | tail -60; test ${PIPESTATUS[0]} -eq 0
cmake --install "$B/mosquitto"
# the broker loads libmicrohttpd and gnutls at run time: ship them beside libmosquitto
if [ "$TARGET" = qnx ] && [ -n "${QNX_HTTP:-}" ]; then
  cp -a "$QNX_HTTP"/lib/*.so* "$OUT/lib/"
  cp -aL "$QNX_TARGET"/x86_64/usr/lib/libintl.so.1 "$OUT/lib/" 2>/dev/null || echo "no libintl.so.1 in the SDP: gnutls needs it on the target"   # gnutls's gettext
fi
grep -q "WITH_HTTP_API" "$B/mosquitto/src/CMakeFiles/mosquitto.dir/flags.make" && echo "HTTP API: on" || echo "HTTP API: off"
mkdir -p "$OUT/tests"
find "$B/mosquitto/test/unit" -type f -perm -u+x -name '*-test' -exec cp {} "$OUT/tests/" \;
cp -r "$SRC/mosquitto/test/unit/broker/files" "$OUT/tests/files"
echo "$SRC/mosquitto/test/unit/broker" > "$OUT/tests/source_dir.txt"   # the unit tests read their fixtures from this compiled-in path
echo "built $TARGET: $(ls "$OUT/sbin" "$OUT/bin" 2>/dev/null | tr '\n' ' ')"; ls "$OUT/tests"

# The benchmark, built against the libmosquitto just installed.
if [ "$TARGET" = qnx ]; then CC=(qcc -Vgcc_ntox86_64 -lsocket); PT=(); else CC=(gcc); PT=(-lpthread); fi   # threads are in libc on QNX
"${CC[@]}" -O2 -Wall -Wextra -o "$OUT/bin/mqbench" "$HERE/bench/mqbench.c" -I"$OUT/include" -I"$STAGE/include" -L"$OUT/lib" -lmosquitto
"${CC[@]}" -O2 -Wall -Wextra -o "$OUT/bin/rtexec" "$HERE/bench/rtexec.c"
"${CC[@]}" -O2 -Wall -Wextra -o "$OUT/bin/spin" "$HERE/bench/spin.c" "${PT[@]}"
echo "built mqbench, rtexec and spin for $TARGET"
# QNX only: the process-info helper behind the minimal psutil stand-in two upstream tests need (qnx/psutil-qnx)
if [ "$TARGET" = qnx ]; then "${CC[@]}" -O2 -Wall -Wextra -o "$OUT/bin/qnx-procinfo" "$HERE/qnx/procinfo.c"; echo "built qnx-procinfo"; fi
