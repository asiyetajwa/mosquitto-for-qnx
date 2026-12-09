# Mosquitto for QNX

Eclipse Mosquitto 2.1.4, the MQTT broker, built and verified on QNX 8.0 with QNX's own tools. Built for the QNX Global Hackathon (Open-Source Contribution and Ports).

**All 391 upstream tests pass on QNX 8.0 and on Linux.** The fixes are on their way back upstream, to Eclipse Mosquitto and to QNX's own ports collection.

## Why We Built It

We build Safety Island, a 1 kHz safety loop on QNX 8.0, and needed it to talk to the rest of the vehicle over MQTT. When we went looking for a broker, QNX's own ports collection carried Mosquitto 2.0.15, several releases behind upstream, and we could find no published results of its test suite on QNX. So we brought the current release across and ran every upstream test on a QNX target, one by one.

The first full run passed 311 of 391. The broker crashed in 17 tests, and QNX's `dumper` and the SDP's `gdb` traced every crash to the same bug: log messages that passed NULL to `%s`. glibc quietly prints `(null)`; QNX's libc does what the C standard allows and faults. That bug sits in upstream Mosquitto on every platform, Linux included. QNX found it.

## What Is In Here

| Path | What it is |
|---|---|
| `scripts/build.sh` | Cross-builds upstream Mosquitto 2.1.4 for QNX 8.0 x86_64 with `qcc` from SDP 8.0 (or natively for the Linux baseline), with TLS, websockets, the HTTP API and the test binaries |
| `qnx/qnx-x86_64.toolchain.cmake` | CMake toolchain for `qcc`, with the find-root modes set so no host header leaks in |
| `patches/` | Four patches on upstream source (below) |
| `target/` | Builds a QNX 8.0 image with `mkqnximage`, boots it under QEMU/KVM and runs the upstream suite test by test |
| `qnx/procinfo.c`, `qnx/psutil-qnx` | A QNX backend for the two psutil calls the suite uses, through `devctl(DCMD_PROC_INFO)` on `/proc` |
| `bench/` | The benchmark: round-trip latency and throughput, the same binary and the same load on QNX and Linux |
| `scripts/collect.py` | Turns the raw run outputs into `results/RESULTS.md` and the dashboard's data |
| `dashboard/` | The results dashboard: open `dashboard/index.html` |
| `contrib/` | The upstream contributions, as sent |

## The Patches

| Patch | Where it goes |
|---|---|
| `0001-broker-use-poll-mux-on-qnx` | Stays here. QNX has no epoll, so the broker uses its portable `poll()` multiplexer. A choice for this port, not an upstream bug |
| `0002-db_dump-include-arpa-inet-for-ntohl` | Eclipse Mosquitto: `mosquitto_db_dump` used `ntohl()` without its header |
| `0003-broker-never-pass-null-to-printf-s` | Eclipse Mosquitto: the NULL `%s` crashes in the broker, the dynamic-security plugin and the client library |
| `0004-tests-run-where-arguments-are-capped-and-without-bind-interface` | Eclipse Mosquitto: two tests assumed Linux's argument limit and `SO_BINDTODEVICE` |

## Results

Every number comes from `results/raw/`, produced by runs on a QNX 8.0 target and a Linux guest with the same vCPUs and memory. `results/RESULTS.md` has the full tables.

### Upstream test suite: 391 of 391

| Group | Tests | QNX 8.0 | Linux |
|---|---|---|---|
| Apps | 15 | 15 | 15 |
| Broker | 268 | 268 | 268 |
| Clients | 43 | 43 | 43 |
| Library | 58 | 58 | 58 |
| Unit | 7 | 7 | 7 |
| **All** | **391** | **391** | **391** |

The broker is built with TLS, websockets, persistence and the HTTP API. The HTTP API needed libmicrohttpd, which QNX had no build of: we built GMP, nettle and gnutls with QNX's own qnx-ports recipes, then libmicrohttpd 1.0.1 with HTTPS on top.

### Benchmark

The same build and the same benchmark (`bench/mqbench.c`), in a QNX 8.0 guest and a Linux guest with 2 vCPUs and 1 GB each, one after the other on the same GitHub runner, on five runners. Each figure is the median of the five; `results/RESULTS.md` has the range and every case.

Round trip of a 64-byte QoS 0 message, beside a neighbour that keeps every CPU busy, broker and client at SCHED_FIFO 20:

| | p50 | p99 | p99.9 | Worst |
|---|---|---|---|---|
| QNX 8.0 | 98 µs | 157 µs | **594 µs** | **3.2 ms** |
| Linux | 76 µs | 136 µs | 2,044 µs | 5.1 ms |

Throughput, 64-byte QoS 0 messages, one publisher to one subscriber:

| | Idle | Beside the neighbour |
|---|---|---|
| QNX 8.0 | 41,174 msg/s | 57,492 msg/s |
| Linux | 227,385 msg/s | 222,584 msg/s |

What we read from it:

- **The tail is where QNX shows.** Under a CPU-saturating neighbour, one message in a thousand on QNX took 594 µs; on Linux, 2,044 µs. QNX's run-to-run spread was also tighter (p99 between 142 and 169 µs across the five runners, against 88 to 200 µs for Linux).
- **Linux moves more messages.** QNX's own `hogs` explains why: during the QoS 0 run it put `io-sock`, QNX's network stack, at 52% of all CPU time on the two-CPU guest, against 7% for the broker itself. On QNX the network stack runs as its own process and every socket call is a message to it, so per-message cost sits there, not in the port.
- **Priorities are the contract.** Left at the default priority beside the neighbour, the broker on QNX waits its turn exactly as QNX's scheduler promises (36 ms median); given its priority, it answers in 98 µs. Linux's scheduler shares the CPU by default instead.
- **Idle, Linux answers faster** (104 µs against 199 µs median). QNX answers faster loaded than idle (98 µs), which points at the cost of waking an idle CPU inside a guest; we have not proved that on hardware.

## How We Got To 391

| Step | Passing on QNX 8.0 |
|---|---|
| Upstream 2.1.4 with the poll() patch, first full run | 311 of 391 |
| NULL `%s` fix, traced with `dumper` and `gdb` | 381 of 391 |
| libmicrohttpd from qnx-ports recipes, psutil backend on `/proc`, argument-limit-aware tests | 391 of 391 |

`docs/UPSTREAM.md` walks through every test that failed and why.

## What We Disclose

- **One assertion skipped on QNX.** `passwd-args` checks a 65,536-byte username on the command line. QNX's `ARG_MAX` is 61,440 bytes, so that one case is skipped where the argument limit is too small, as upstream already does on Windows. The rest of the test runs.
- **`bind_interface` not exercised on QNX.** It needs Linux's `SO_BINDTODEVICE`. `16-config-huge` takes its existing Windows branch on QNX.
- **The psutil stand-in runs setuid root on the test target.** QNX 8.0 refuses an ordinary user's open of another process's `/proc` entry. The helper opens it and drops root at once. This is test tooling only; the broker never runs it.
- **Virtual machines, not hardware.** Both systems ran as QEMU/KVM guests on a GitHub-hosted runner, itself a virtual machine. Absolute latencies include that host's noise; the comparison is fair because both guests had the same vCPUs, memory and QEMU options.

## Run It Yourself

You need QNX SDP 8.0 (a free non-commercial licence from myQNX), a Linux host with KVM, and `qemu-system-x86`.

```sh
source ~/qnx800/qnxsdp-env.sh
scripts/build.sh qnx         # cross-build with qcc into out/qnx
scripts/build.sh linux       # the Linux baseline from the same source
scripts/test-qnx.sh          # mkqnximage target, full upstream suite, results/qnx/
scripts/bench.sh             # QNX and Linux guests, results/bench/
python3 scripts/collect.py   # results/RESULTS.md and dashboard/data.js
```

For the HTTP API on QNX, set `QNX_HTTP` to a directory holding libmicrohttpd built for QNX (`lib/` and `include/`) before `scripts/build.sh qnx`.

## Giving It Back

- **Eclipse Mosquitto:** [eclipse-mosquitto/mosquitto#3852](https://github.com/eclipse-mosquitto/mosquitto/pull/3852), the db_dump header, the NULL `%s` fix and the test changes, against the `fixes` branch.
- **QNX ports:** [qnx-ports/build-files#363](https://github.com/qnx-ports/build-files/pull/363), Mosquitto 2.1.4 for QNX users, with TLS and the test suite on.

## Made Possible By QNX

QNX SDP 8.0 and `qcc` build every binary. `mkqnximage` builds the target image. QNX's `dumper` and `ntox86_64-gdb` found the crashes. `hogs` sampled CPU per process during the benchmark, and the qnx-ports recipes built the libraries the HTTP API needed. Thanks to the QNX team for the free SDP licence and the ports collection that made this a contribution rather than a fork.

## Licence

The porting work in this repository is MIT licensed (`LICENSE`). Eclipse Mosquitto is developed at https://github.com/eclipse-mosquitto/mosquitto and remains under its own licence, EPL-2.0 and EDL-1.0; the patches here are offered upstream under those terms.
