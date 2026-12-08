# Giving the Port Back

The port is meant to live upstream, not only here. Two places take it.

## 1. Eclipse Mosquitto: two source fixes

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

`patches/0003-broker-never-pass-null-to-printf-s.patch`: the broker passes NULL strings to `%s` in log messages. glibc prints `(null)`; the C standard leaves it undefined and QNX's libc faults in `strlen()`, so on QNX the broker and client library crashed in 17 upstream tests. QNX's dumper wrote a core for each crash, and the SDP's gdb traced each one to its log call:

| Test | Log call | NULL argument |
|---|---|---|
| 06-bridge-b2br-disconnect-qos1, 06-bridge-connack-v4-error | `do_disconnect()`, src/loop.c | `context->address` (bridges have none) |
| 21-proxy-v1-success | `do_disconnect()`, src/loop.c | `context->id` and `context->address` (not read yet) |
| 07-will-null-topic | `will__read()`, src/handle_connect.c | `context->id` (not set yet) |
| msg_sequence_test | `read_and_reset_keepalive()` and the overlong-length check, src/handle_connect.c; `property__process_connect()` and `property__process_will()`, src/property_broker.c | `context->id` (not set yet) |
| 17-control-list-listeners | `broker__process_list_listeners()`, src/broker_control.c | `admin_username` (anonymous client) |
| 09-plugin-unsupported | `LIB_ERROR()`, src/plugin_init.c | `dlerror()` (NULL on QNX after a failed `dlsym`) |
| apps-ctrl-dynsec | `dynsec_clients__process_set_id()`, plugins/dynamic-security/clients.c | `client->clientid` (cleared) |
| 02-subscribe-env, 03-publish-env, 04-rr-env, 03-publish-tls | `handle__connack()`, lib/handle_connack.c | `mosq->id` (server-assigned id not set yet; the library's own `SAFE_PRINT` was not used here) |

With the fix, the upstream suite on the QNX 8.0 target went from 311 to 381 of 391 tests passing (Linux: 386 of 391; the 5 HTTP API tests fail on both because neither build has libmicrohttpd).

The fix: `do_disconnect()` falls back to `unknown` for a missing address or id; CONNECT protocol errors raised before the client id is known log the address and port, like the others in handle_connect.c; the `$CONTROL/broker` commands and dynsec `setClientId` log an empty string for a missing username or client id; `LIB_ERROR()` logs `unknown error` when `dlerror()` has none; the library's CONNACK logs use its existing `SAFE_PRINT`. `test/broker/21-proxy-v2-long-tlv.py` expected the glibc text `Client (null) [(null):0]` and now expects `Client unknown [unknown:0]`. The same pattern (`%s` with `mosquitto_client_username()`) appears in the dynamic-security plugin's log calls; they are left for upstream to judge, since that plugin's admin clients normally have usernames.

Proposed commit message:

```
broker: never pass NULL to %s in log messages

glibc prints "(null)" for a NULL %s argument, but the behaviour is
undefined and other C libraries fault. On QNX 8.0 the broker crashed when
a bridge or a PROXY protocol client disconnected, on a will with an empty
topic or a bad CONNECT property, on $CONTROL/broker listListeners from an
anonymous client and on a failed plugin load; the client library crashed
logging CONNACK before a server-assigned client id was known.

Signed-off-by: NAME <EMAIL>
```

`patches/0001-broker-use-poll-mux-on-qnx.patch` stays local: it keeps the broker on the portable poll() multiplexer on QNX, which is a choice for this port rather than an upstream bug.

## 2. qnx-ports: Mosquitto 2.1.4 for QNX users

QNX's own ports collection carries Mosquitto as `qnx-ports/mosquitto` (a fork at 2.0.15, last changed 2024-11-14) built by `qnx-ports/build-files/ports/mosquitto`. This port brings it to the current stable release, 2.1.4, built from unmodified upstream source plus the two fixes above, and adds what this repository proved on the target:

- `qnx/qnx-x86_64.toolchain.cmake` with `CMAKE_FIND_ROOT_PATH_MODE_*` set so CMake never picks up host headers.
- TLS and the test suite on: cJSON, CUnit and googletest built for QNX in the same pass.
- The `-ldl` workaround: CMake's FindOpenSSL asks for libdl, which QNX does not ship (dlopen is in libc).
- A way to run the full upstream CTest suite on a QNX target test by test (`scripts/make-target-suite.py`), with the counts this repository publishes.

The proposal to qnx-ports is a pull request to `build-files` that points the Mosquitto port at upstream v2.1.4 with these changes, and an issue on `qnx-ports/mosquitto` offering the rebase. Both credit QNX's SDP 8.0, mkqnximage and the QEMU target used to verify them.
