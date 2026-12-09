#!/bin/sh
# Runs on the QNX 8.0 target from /tmp/opt (the installed Mosquitto tree): unit tests, then a broker smoke test.
cd /tmp/opt; OUT=${OUTDIR:-/tmp/out}; mkdir -p $OUT
export LD_LIBRARY_PATH=/tmp/opt/lib:$LD_LIBRARY_PATH PATH=/tmp/opt/bin:/tmp/opt/sbin:$PATH
uname -a | tee $OUT/target.txt
(command -v python3 && python3 --version) >> $OUT/target.txt 2>&1 || echo "python3: not on target" >> $OUT/target.txt
cat $OUT/target.txt
# The upstream test tree and the QNX build tree sit under /tmp/opt/fx at their build-host paths; QNX's path
# space links that top directory in place (ln -P), so every compiled-in path resolves on the target unchanged.
[ -d /tmp/opt/fx/home/runner ] && ln -sP /tmp/opt/fx/home/runner /home/runner && echo "linked /home/runner into the path space"
cd /tmp/opt/tests
# the unit tests open their fixtures under the source path compiled into them; provide it on the target
D=$(cat source_dir.txt)
if ! { mkdir -p "$D" && cp -r files "$D/"; } 2>/dev/null; then
  # read-only root: stage the tree under /tmp and link its top directory into QNX's path space (ln -P)
  TOP=/$(echo "$D" | cut -d/ -f2)
  mkdir -p "/tmp/fx$D" && cp -r files "/tmp/fx$D/" && ln -sP "/tmp/fx$TOP" "$TOP"
fi
ls "$D/files/persist_read" | head -3 > $OUT/fixtures.txt 2>&1; echo "fixtures at $D: $(wc -l < $OUT/fixtures.txt) entries" | tee -a $OUT/fixtures.txt
for t in *-test; do ./$t > $OUT/$t.log 2>&1; echo "$t exit $?" | tee -a $OUT/unit.txt; done
cd /tmp/opt
# The broker drops root privileges to a 'mosquitto' user by default; this minimal image has none, so the smoke
# test configures it to stay as the user that started it.
printf 'listener 1883 127.0.0.1\nallow_anonymous true\nuser root\n' > /tmp/opt/smoke.conf
mosquitto -c /tmp/opt/smoke.conf > $OUT/broker.log 2>&1 & B=$!
sleep 1
mosquitto_sub -h 127.0.0.1 -p 1883 -t island/test -C 1 -W 10 > $OUT/sub.txt 2>&1 & S=$!
sleep 1
mosquitto_pub -h 127.0.0.1 -p 1883 -t island/test -m "hello from QNX" -q 1
wait $S; echo "smoke: received '$(cat $OUT/sub.txt)'" | tee $OUT/smoke.txt
kill $B
echo "--- broker.log"; tail -20 $OUT/broker.log
for t in persist-read-test persist-write-test; do echo "--- $t"; grep -vE "^\s*$" $OUT/$t.log | tail -15; done

# QNX's dumper writes a core file for any process that crashes; start it if the image does not run it
mkdir -p /tmp/dumps; chmod 777 /tmp/dumps
if pidin -p dumper 2>/dev/null | grep -q dumper; then slay -f dumper; echo "restarting the image's dumper"; fi
if command -v dumper >/dev/null; then dumper -n -d /tmp/dumps & echo "started dumper -n -d /tmp/dumps"; else echo "no dumper on target"; fi
# ---- the upstream suite, test by test, on the target --------------------------------------------------------
if [ -f /tmp/opt/run-suite.sh ]; then
  export PYTHONHOME=/tmp/opt/py LD_LIBRARY_PATH=/tmp/opt/py/lib:$LD_LIBRARY_PATH PATH=/tmp/opt/py/bin:$PATH
  # the SDP's libsqlite3 calls zlib's uncompress() without linking libz; load it ahead of Python
  Z=$(ls /tmp/opt/py/lib/libz.so.* 2>/dev/null | head -1); [ -n "$Z" ] && export LD_PRELOAD=$Z
  /tmp/opt/py/bin/python3 -c 'import sys, socket, ssl, sqlite3; print("python", sys.version.split()[0], "ok")' 2>&1 | tee $OUT/python.txt
  chmod -R a+rwX /tmp/opt/fx $OUT 2>/dev/null; chmod -R a+rX /tmp/opt 2>/dev/null
  # The broker refuses to keep root privileges; run the suite as the image's ordinary user when su allows it.
  if su qnxuser -c true 2>/dev/null; then RUNAS="su qnxuser -c"; echo "suite runs as qnxuser"; else RUNAS="sh -c"; echo "suite runs as root"; fi
  # QNX 8.0 lets an ordinary user open no process's /proc entry, its own included; the psutil stand-in's helper is
  # setuid root and drops root as soon as the entry is open
  P=/tmp/opt/bin/qnx-procinfo
  if [ -x $P ]; then chown 0:0 $P; chmod 4755 $P; sleep 30 & SP=$!; echo "qnx-procinfo as the suite user: $($RUNAS "$P $SP" 2>&1)" | tee $OUT/procinfo.txt; kill $SP 2>/dev/null; fi
  # fail fast: if Python cannot start as the suite's user, every test would fail for that one reason
  if ! $RUNAS "LD_PRELOAD=${LD_PRELOAD:-} PYTHONHOME=$PYTHONHOME LD_LIBRARY_PATH=$LD_LIBRARY_PATH /tmp/opt/py/bin/python3 -c 'import encodings, ssl'" >> $OUT/python.txt 2>&1; then
    echo "python does not start as the suite user; suite not run" | tee $OUT/suite-summary.txt; ls -ld /tmp/opt /tmp/opt/py /tmp/opt/py/lib/python3.13 >> $OUT/python.txt; exit 0
  fi
  SUITE=/tmp/opt/run-suite.sh
  if [ -n "${SUITE_ONLY:-}" ]; then  # a diagnostic run: only the tests whose names match
    { head -3 $SUITE; grep -E "/suite/($SUITE_ONLY)\.log" $SUITE; } > /tmp/opt/run-subset.sh; SUITE=/tmp/opt/run-subset.sh
    echo "subset: $(grep -c '^s=' $SUITE) tests"
  fi
  $RUNAS "LD_PRELOAD=${LD_PRELOAD:-} OUTDIR=$OUT PYTHONHOME=$PYTHONHOME LD_LIBRARY_PATH=$LD_LIBRARY_PATH PATH=$PATH sh $SUITE" > $OUT/suite.txt 2>&1
  echo "suite: $(grep -c ' pass ' $OUT/suite.txt) pass, $(grep -c ' fail ' $OUT/suite.txt) fail, $(grep -c ' timeout ' $OUT/suite.txt) timeout of $(grep -c '^RESULT' $OUT/suite.txt)" | tee $OUT/suite-summary.txt
fi
# core files QNX's dumper wrote for anything that crashed (read on the host with the SDP's gdb)
mkdir -p $OUT/cores; ls -l /var/dumps /tmp/dumps 2>/dev/null | tee $OUT/dumps.txt
for c in $(ls -t /tmp/dumps/mosquitto* /var/dumps/mosquitto* 2>/dev/null | head -10); do cp "$c" $OUT/cores/; done
