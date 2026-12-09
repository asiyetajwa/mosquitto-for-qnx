Title: mosquitto: update to upstream Eclipse Mosquitto 2.1.4

## What

Updates the Mosquitto port from the qnx-ports/mosquitto fork (2.0.15) to upstream Eclipse Mosquitto v2.1.4, built straight from the eclipse-mosquitto/mosquitto tag with three small patches applied by the port.

- `ports/mosquitto/common.mk`: builds 2.1.x. Applies `patches/*.patch` to `QNX_PROJECT_ROOT` once (a tree that already has them is left alone), links `-lsocket`, and gives CMake's FindOpenSSL the empty `libdl.a` it asks for (dlopen() is in libc on QNX). Defines `INSTALL_ROOT` so headers of the cJSON, cunit and googletest ports are found in the sysroot. Docs, LTO and the ctrl shell are off; tests follow `BUILD_TESTING`.
- `ports/mosquitto/patches/0001-broker-use-poll-mux-on-qnx.patch`: the broker uses its poll() multiplexer on QNX.
- `ports/mosquitto/patches/0002-db_dump-include-arpa-inet-for-ntohl.patch`: `mosquitto_db_dump` includes `<arpa/inet.h>` for ntohl() (also offered upstream).
- `ports/mosquitto/patches/0003-broker-never-pass-null-to-printf-s.patch`: the broker logged NULL strings with `%s` when a bridge disconnects, a PROXY protocol client drops before its header, a will has an empty topic, or an anonymous client uses `$CONTROL/broker`. glibc prints `(null)`; QNX's libc faults (found on a QNX 8.0 target with dumper and gdb), so the broker crashed in each case. Also offered upstream.
- `ports/mosquitto/qnx.nto.toolchain.cmake`: marks `$QNX_TARGET/usr/include` as an implicit include directory, as the ros2 toolchains do. Without it, FindOpenSSL's explicit `-I` puts the C headers ahead of libc++'s wrappers and `<cstdlib>` fails in libmosquittopp.
- `ports/cunit/build-hooks`: also installs CUnit's headers (`make -C CUnit/Headers install`). Until now the port installed only the library, so other ports could not `find_package(CUnit)`. Mosquitto 2.1's unit tests need it.
- `ports/mosquitto/README.md` and `.github/workflows/mosquitto.yml`: build from the upstream tag, after the cJSON, cunit and googletest ports.

## Tested

On QNX SDP 8.0 (Ubuntu 24.04 host), exactly as the updated workflow does: cJSON, cunit and googletest ports, then `BUILD_TESTING=ON make -C build-files/ports/mosquitto install` for `nto-aarch64-le` and `nto-x86_64-o`. The installed x86_64 broker, `mosquitto_pub` and `mosquitto_sub` were then run on a QNX 8.0 target (mkqnximage, QEMU/KVM), and a publish/subscribe round trip passed.

With these patches, the full upstream test suite (391 tests: CUnit unit tests and the Python broker, client and library tests) passes 391 of 391 on a QNX 8.0 x86_64 target, with TLS, websockets and the HTTP API (libmicrohttpd 1.0.1 built on the qnx-ports gnutls recipe, with ALPN support turned on, since the recipe's `--disable-alpn-support` leaves libmicrohttpd unable to link). Two QNX limits are worked around in test code only (a test patch offered upstream, not part of this port): QNX's fixed ARG_MAX (one overlong-username check is skipped) and the absence of SO_BINDTODEVICE (bind_interface is not exercised). The results, and how to run the suite, are at https://github.com/asiyetajwa/mosquitto-for-qnx.

Built for the QNX Global Hackathon (Open-Source Contribution & Ports).
