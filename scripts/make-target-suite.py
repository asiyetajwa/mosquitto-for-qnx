#!/usr/bin/env python3
"""Turns CTest's description of the upstream test suite into a plain shell script the QNX target can run.

  make-target-suite.py BUILD_DIR PYTHON_ON_TARGET > run-suite.sh

Each test keeps its own command, working directory and environment exactly as CMake defined them; only the host's
python3 is swapped for the target's. Tests run one at a time, so the default ports (1888 and up) never collide.
The script prints one line per test, `RESULT <name> <pass|fail|timeout> <seconds>`, and writes each test's output
to $OUT/suite/<name>.log.
"""
import json, shlex, subprocess, sys

build, py = sys.argv[1], sys.argv[2]
d = json.loads(subprocess.check_output(["ctest", "--show-only=json-v1"], cwd=build))
print("#!/bin/sh\nOUT=${OUTDIR:-/tmp/out}; mkdir -p $OUT/suite; T=${TEST_TIMEOUT:-120}\ncommand -v timeout >/dev/null 2>&1 || timeout() { shift; \"$@\"; }")
for t in d["tests"]:
    props = {p["name"]: p["value"] for p in t.get("properties", [])}
    cmd = list(t.get("command") or [])
    if not cmd:
        continue
    if "python" in cmd[0].rsplit("/", 1)[-1]:
        cmd[0] = py
    env = " ".join(shlex.quote(e) for e in props.get("ENVIRONMENT", []))
    wd = props.get("WORKING_DIRECTORY", build)
    name = t["name"]
    line = f"cd {shlex.quote(wd)} && env {env} timeout $T {' '.join(shlex.quote(c) for c in cmd)}"
    print(f"s=$(date +%s); ( {line} ) > $OUT/suite/{name}.log 2>&1; rc=$?; "
          f"r=pass; [ $rc -ne 0 ] && r=fail; [ $rc -eq 124 ] && r=timeout; echo \"RESULT {name} $r $(( $(date +%s) - s ))\"")
