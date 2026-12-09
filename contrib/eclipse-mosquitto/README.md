# Upstream pull request to Eclipse Mosquitto

Three signed-off commits (author Brian Simiyu, Eclipse Contributor Agreement valid to 2029-12-08) against the upstream `fixes` branch at 363a1a5, the branch Mosquitto takes bug fixes on:

1. `db_dump: include <arpa/inet.h> for ntohl()` (build fix on QNX 8.0)
2. `broker: never pass NULL to %s in log messages` (crashes on QNX 8.0; see ../../docs/UPSTREAM.md section 1)
3. `tests: run where arguments are capped and without bind_interface` (ARG_MAX and SO_BINDTODEVICE on QNX; section 3)

They apply with `git am *.patch` on `fixes`, and the tree builds on Linux. Pushed from the asiyetajwa fork as branch `qnx-fixes`, pull request base `eclipse-mosquitto/mosquitto:fixes`.
