# Giving the Port Back

The port is meant to live upstream, not only here. Two places take it.

## 1. Eclipse Mosquitto: the one source fix

`patches/0002-db_dump-include-arpa-inet-for-ntohl.patch`: `apps/db_dump/db_dump.c` calls `ntohl()` without including `<arpa/inet.h>`. glibc reaches it through other headers; QNX 8.0 does not, so `mosquitto_db_dump` fails to compile on QNX. The fix includes the header on every non-Windows build. It is still needed on upstream `develop` (checked against commit 3cc4128, 2026-10-15).

Upstream rules (CONTRIBUTING.md): a pull request against the `fixes` branch, one commit signed off (`git commit -s`) by a person who has signed the Eclipse Contributor Agreement, with the same email address as their Eclipse account and their GitHub username added to that account.

Proposed commit message:

```
db_dump: include arpa/inet.h for ntohl()

mosquitto_db_dump uses ntohl() but relies on another header to declare it.
On QNX 8.0 nothing else pulls in <arpa/inet.h>, so the build fails with an
implicit declaration of ntohl. Include it directly on non-Windows builds.

Signed-off-by: NAME <EMAIL>
```

`patches/0001-broker-use-poll-mux-on-qnx.patch` stays local: it keeps the broker on the portable poll() multiplexer on QNX, which is a choice for this port rather than an upstream bug.

## 2. qnx-ports: Mosquitto 2.1.4 for QNX users

QNX's own ports collection carries Mosquitto as `qnx-ports/mosquitto` (a fork at 2.0.15, last changed 2024-11-14) built by `qnx-ports/build-files/ports/mosquitto`. This port brings it to the current stable release, 2.1.4, built from unmodified upstream source plus the one patch above, and adds what this repository proved on the target:

- `qnx/qnx-x86_64.toolchain.cmake` with `CMAKE_FIND_ROOT_PATH_MODE_*` set so CMake never picks up host headers.
- TLS and the test suite on: cJSON, CUnit and googletest built for QNX in the same pass.
- The `-ldl` workaround: CMake's FindOpenSSL asks for libdl, which QNX does not ship (dlopen is in libc).
- A way to run the full upstream CTest suite on a QNX target test by test (`scripts/make-target-suite.py`), with the counts this repository publishes.

The proposal to qnx-ports is a pull request to `build-files` that points the Mosquitto port at upstream v2.1.4 with these changes, and an issue on `qnx-ports/mosquitto` offering the rebase. Both credit QNX's SDP 8.0, mkqnximage and the QEMU target used to verify them.
