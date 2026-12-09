Title: Fixes for QNX 8.0: db_dump build, NULL %s in log messages, tests where ARG_MAX is small

Thank you for Mosquitto. We ported 2.1.4 to QNX 8.0 for the QNX Global Hackathon and ran the full upstream suite on a QNX 8.0 x86_64 target (mkqnximage, QEMU/KVM). These are the fixes it needed that are not QNX-only choices.

- [x] Have you signed the [Eclipse Contributor Agreement](https://www.eclipse.org/legal/ECA.php), using the same email address as you used in your commits? Yes, foundermode.press@gmail.com.
- [x] Do each of your commits have a "Signed-off-by" line, with the correct email address? Yes, all three.
- [ ] If you are contributing a new feature, is your work based off the develop branch? Not a feature.
- [x] If you are contributing a bugfix, is your work based off the fixes branch? Yes, fixes at 363a1a5.
- [x] Have you added an explanation of what your changes do and why you'd like us to include them? Below.
- [x] Have you successfully run `make test` with your changes locally? The full CTest suite (391 tests) passes on Linux and on the QNX 8.0 target with these changes applied to the v2.1.4 tag. On fixes, the tree builds cleanly on Linux.

-----

**1. db_dump: include <arpa/inet.h> for ntohl()**
`apps/db_dump/db_dump.c` calls `ntohl()` without including `<arpa/inet.h>`. glibc happens to declare it through other headers; QNX 8.0 does not, so `mosquitto_db_dump` fails to build there.

**2. broker: never pass NULL to %s in log messages**
glibc prints `(null)` for a NULL `%s` argument, but that is undefined behaviour and other C libraries fault. On QNX 8.0 the broker crashed (found with QNX's dumper and gdb) when:
- a bridge or a PROXY protocol client disconnects (`do_disconnect()`: no address or id yet)
- a will has an empty topic, or CONNECT carries a bad property (`will__read()`, `read_and_reset_keepalive()`, the overlong-length check, `property__process_connect()/_will()`: no client id yet)
- an anonymous client sends `$CONTROL/broker` listListeners or listPlugins (`admin_username`)
- a plugin fails to load and `dlerror()` returns NULL (`LIB_ERROR()`)
- dynsec `setClientId` clears a client id
- the client library logs CONNACK before a server-assigned id is known (`handle__connack()`; it now uses the existing `SAFE_PRINT`)

The broker now logs `unknown` for a missing address or id, the address and port for CONNECT errors raised before the id is known (as the rest of handle_connect.c does), and an empty string for a missing username or client id. `test/broker/21-proxy-v2-long-tlv.py` expected the glibc text `Client (null) [(null):0]` and now expects `Client unknown [unknown:0]`. With this change the QNX suite went from 311 to 381 of 391 tests passing.

**3. tests: run where arguments are capped and without bind_interface**
QNX fixes ARG_MAX at 61440 bytes. `03-publish-qos1-ws-large.py` now passes its payload with `-f` when it would not fit on the command line (unchanged where it fits), and `passwd-args.py` skips the overlong-username case where `SC_ARG_MAX` is too small, as it already does on Windows. `16-config-huge.py` takes its Windows branch on QNX too, which has no `SO_BINDTODEVICE` for `bind_interface`.

Details, the QNX build and the per-test results: https://github.com/asiyetajwa/mosquitto-for-qnx
