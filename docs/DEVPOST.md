# Devpost Submission: Mosquitto for QNX

Category: Open-Source Contribution & Ports. Every number below comes from `results/RESULTS.md`, produced by runs on a QNX 8.0 target and a Linux guest with the same vCPUs and memory.

## Tagline

Eclipse Mosquitto 2.1.4 on QNX 8.0: all 391 upstream tests passing, a broker bug QNX found fixed at the source, and every fix sent back upstream.

## Inspiration

We are building a safety system on QNX 8.0, and it needs to talk to the rest of the machine over MQTT. When we went looking for a broker, QNX's own ports collection carried Mosquitto 2.0.15, several releases behind upstream, and we could find no published results of its test suite on QNX. We could not answer the first question anyone asks of a broker: does it work? So we brought the current release across and found out.

## What It Does

Mosquitto for QNX builds upstream Eclipse Mosquitto 2.1.4 for QNX 8.0 x86_64, with TLS, websockets, persistence and the HTTP API, and proves it on a QNX target:

- **391 of 391 upstream tests pass on QNX 8.0**, and the same 391 on Linux from the same source.
- **A real upstream bug, found by QNX and fixed at the source.** Log messages passed NULL to `%s`. glibc prints `(null)` and moves on; QNX's C library does what the C standard allows and faults. The bug is in Mosquitto on every platform; QNX is where it showed.
- **A benchmark of the same build on both systems.** Beside a neighbour that keeps every CPU busy, one message in a thousand took 594 µs on QNX and 2,044 µs on Linux (p99.9, median of five runners, broker at SCHED_FIFO 20).
- **A dashboard** of every test, every benchmark figure and every upstream contribution.

## How We Built It

- Cross-built with `qcc` from QNX SDP 8.0 through a CMake toolchain file, and the Linux baseline natively from the same source.
- Built a bootable QNX 8.0 target with QNX's own `mkqnximage` and booted it under QEMU/KVM.
- Ran the upstream suite on the target test by test, and when the broker crashed, QNX's `dumper` wrote a core file and the SDP's `ntox86_64-gdb` traced each crash to the NULL `%s` log calls.
- Built GMP, nettle and gnutls with QNX's own qnx-ports recipes, then libmicrohttpd 1.0.1 on top, so the HTTP API and its tests run on QNX.
- Gave the suite's psutil calls a QNX backend that reads the broker's CPU time and memory from QNX's process manager through `devctl(DCMD_PROC_INFO)` on `/proc`.
- Measured with QNX's `hogs` during the benchmark to see where CPU time went.

## Challenges We Ran Into

- **The first full run passed 311 of 391**, and the broker crashed in 17 tests. Reading QNX core files with the SDP's debugger turned a pile of failures into one root cause.
- **The last ten tests needed QNX's own tools**: the HTTP API had no QNX build of its library, and the suite measured the broker through psutil, which has no QNX backend.
- **Benchmarks on shared cloud runners are noisy.** One run is not enough, so every figure is the median of five runners, with the range published.

## Accomplishments That We're Proud Of

- Every upstream test passing on QNX, not most of them.
- A crash fix that makes Mosquitto safer on every platform, sent to Eclipse Mosquitto as [eclipse-mosquitto/mosquitto#3852](https://github.com/eclipse-mosquitto/mosquitto/pull/3852).
- Mosquitto 2.1.4 for QNX users through QNX's own ports collection: [qnx-ports/build-files#363](https://github.com/qnx-ports/build-files/pull/363).

## What We Learned

- A stricter C library is a free bug finder. QNX surfaced a crash that Linux had been quietly papering over.
- On QNX, priorities are the contract. Left at the default priority beside a busy neighbour, the broker waits its turn exactly as QNX's scheduler promises (36 ms median); given its priority, it answers in 98 µs.
- Linux moves more messages per second (227,385 against 41,174 idle). QNX's `hogs` shows why: the network stack, `io-sock`, runs as its own process and took 52% of all CPU time during the run, against 7% for the broker.

## What We Disclose

- One assertion of `passwd-args` is skipped where the argument limit is too small (QNX's `ARG_MAX` is 61,440 bytes; the test sends 65,536), as upstream already does on Windows.
- `bind_interface` needs Linux's `SO_BINDTODEVICE` and is not exercised on QNX.
- Both systems ran as QEMU/KVM guests on GitHub-hosted runners, not on hardware. Idle, Linux answers faster (104 µs against 199 µs median); we think that is the cost of waking an idle CPU inside a guest, and we have not proved it on hardware.

## What's Next

- See the upstream pull requests through review and merge.
- Run the suite and the benchmark on QNX hardware.
- Use the broker in Safety Island, the QNX safety system that started this.

## Built With

QNX SDP 8.0, qcc, mkqnximage, dumper, ntox86_64-gdb, hogs, qnx-ports, Eclipse Mosquitto, C, CMake, QEMU/KVM, GitHub Actions, Python

## Links

- Code: https://github.com/asiyetajwa/mosquitto-for-qnx
- Upstream: https://github.com/eclipse-mosquitto/mosquitto/pull/3852 and https://github.com/qnx-ports/build-files/pull/363
