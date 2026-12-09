import React from 'react';
import { AbsoluteFill, Img, interpolate, staticFile, useCurrentFrame } from 'remotion';
import { theme } from '../theme';
import { BlurText, clamp, easeOut, useRoll } from '../components/motion';
import { Bar, Big, Chip, Glass, Label, Rise, Ring, Terminal, fmt, useLines } from './kit';
import type { SceneId } from './script';

// Every figure on screen is copied from results/RESULTS.md (median of five runners for the benchmark) or
// docs/UPSTREAM.md; every terminal shows real output from the QNX target or the build (film/public/real).

type P = { duration: number };
const Center: React.FC<{ children: React.ReactNode; style?: React.CSSProperties }> = ({ children, style }) => (
  <AbsoluteFill style={{ display: 'flex', alignItems: 'center', justifyContent: 'center', ...style }}>{children}</AbsoluteFill>
);
const Stage: React.FC<{ children: React.ReactNode }> = ({ children }) => (
  <AbsoluteFill style={{ padding: '90px 140px', boxSizing: 'border-box', fontFamily: theme.font, color: theme.ink, display: 'flex', flexDirection: 'column', justifyContent: 'center' }}><div>{children}</div></AbsoluteFill>
);
const Kicker: React.FC<{ children: React.ReactNode; at?: number }> = ({ children, at = 0 }) => (
  <Rise at={at}><Label color={theme.lime} size={30}>{children}</Label></Rise>
);

// 1. Our problem: a safety system that needs MQTT
const Hook: React.FC<P> = () => {
  const frame = useCurrentFrame();
  const nodes = [
    { x: 1300, y: 250, t: 'Sensors' },
    { x: 1480, y: 540, t: 'Operator dashboard' },
    { x: 1300, y: 830, t: 'Fleet telemetry' },
  ];
  return (
    <Stage>
      <Kicker>What we were building</Kicker>
      <Rise at={6}><Big size={92} style={{ marginTop: 26, maxWidth: 680 }}>A safety system on QNX 8.0</Big></Rise>
      <Rise at={16}><div style={{ font: `400 34px/1.4 ${theme.font}`, color: theme.ink2, marginTop: 30, maxWidth: 700 }}>It has to talk to the rest of the machine over MQTT.</div></Rise>
      <svg width={1920} height={1080} style={{ position: 'absolute', left: 0, top: 0 }}>
        {nodes.map((n, i) => {
          const t = interpolate(frame, [24 + i * 8, 54 + i * 8], [0, 1], { ...clamp, easing: easeOut });
          return <line key={n.t} x1={1030} y1={540} x2={1030 + (n.x - 1030) * t} y2={540 + (n.y - 540) * t} stroke={theme.lime} strokeWidth={4} strokeDasharray="10 12" strokeDashoffset={-frame * 1.5} opacity={0.8} />;
        })}
      </svg>
      <div style={{ position: 'absolute', left: 930, top: 470 }}>
        <Rise at={20}><Glass strong style={{ width: 200, height: 140, display: 'grid', placeItems: 'center', borderRadius: 32 }}><div style={{ textAlign: 'center' }}><div style={{ font: `600 40px ${theme.font}` }}>MQTT</div><Label size={22}>broker</Label></div></Glass></Rise>
      </div>
      {nodes.map((n, i) => (
        <div key={n.t} style={{ position: 'absolute', left: n.x - 20, top: n.y - 46 }}>
          <Rise at={44 + i * 8}><Chip>{n.t}</Chip></Rise>
        </div>
      ))}
    </Stage>
  );
};

// 2. What QNX's ports collection had
const Old: React.FC<P> = () => (
  <Stage>
    <Kicker>What we found</Kicker>
    <div style={{ display: 'flex', gap: 48, marginTop: 70 }}>
      <Rise at={6}>
        <Glass style={{ width: 760, padding: 56, opacity: 0.92 }}>
          <Label>qnx-ports/mosquitto</Label>
          <Big size={130} style={{ marginTop: 18 }} color={theme.ink2}>2.0.15</Big>
          <div style={{ font: `400 30px/1.45 ${theme.font}`, color: theme.ink3, marginTop: 26 }}>Last changed November 2024<br />Test results on QNX: none published</div>
        </Glass>
      </Rise>
      <Rise at={20}>
        <Glass strong style={{ width: 760, padding: 56, border: `2px solid ${theme.lime}` }}>
          <Label color={theme.lime}>Eclipse Mosquitto, current release</Label>
          <Big size={130} style={{ marginTop: 18 }}>2.1.4</Big>
          <div style={{ font: `400 30px/1.45 ${theme.font}`, color: theme.ink2, marginTop: 26 }}>Upstream test suite: 391 tests<br />On QNX: no published results</div>
        </Glass>
      </Rise>
    </div>
  </Stage>
);

const Question: React.FC<P> = () => (
  <Center>
    <BlurText text="Does it work?" at={4} style={{ font: `600 190px ${theme.font}`, color: theme.ink, letterSpacing: '-.03em' }} />
  </Center>
);

const Title: React.FC<P> = () => (
  <Center style={{ flexDirection: 'column' }}>
    <Rise at={2}><Label color={theme.lime} size={34}>Built for the QNX Global Hackathon</Label></Rise>
    <BlurText text="Mosquitto for QNX" at={8} style={{ font: `600 170px ${theme.font}`, color: theme.ink, letterSpacing: '-.03em', marginTop: 24 }} />
    <Rise at={34}><div style={{ display: 'flex', gap: 20, marginTop: 50 }}><Chip>Eclipse Mosquitto 2.1.4</Chip><Chip>QNX 8.0 x86_64</Chip><Chip on>Every upstream test</Chip></div></Rise>
  </Center>
);

// 3. The build and the target, real output
const Build: React.FC<P> = () => {
  const build = useLines('real/build-qnx.txt');
  const boot = useLines('real/console-boot.txt');
  return (
    <Stage>
      <Kicker>QNX SDP 8.0, qcc, mkqnximage, QEMU</Kicker>
      <div style={{ display: 'flex', gap: 40, marginTop: 44 }}>
        <Rise at={4}><Terminal title="scripts/build.sh qnx" lines={build} at={10} perFrame={0.5} rows={15} width={880} size={20} mark={(l) => (l.includes('QCC') || l.includes('qcc') ? theme.lime : undefined)} /></Rise>
        <Rise at={20}><Terminal title="QNX 8.0 target, serial console" lines={boot} at={30} perFrame={0.35} rows={15} width={760} size={20} mark={(l) => (l.startsWith('QNX') || l.includes('Startup complete') ? theme.lime : undefined)} /></Rise>
      </div>
    </Stage>
  );
};

// 4. The suite, test by test, real RESULT lines
const Suite: React.FC<P> = () => {
  const lines = useLines('real/suite-qnx.txt');
  const frame = useCurrentFrame();
  const n = Math.min(391, Math.max(0, Math.floor((frame - 10) * 2.6)));
  return (
    <Stage>
      <Kicker>On the QNX target, one test at a time</Kicker>
      <div style={{ display: 'flex', gap: 60, marginTop: 44, alignItems: 'center' }}>
        <Terminal title="mosquitto-target.sh" lines={lines} at={10} perFrame={2.6} rows={16} width={1050} size={22} mark={(l) => (l.includes(' pass ') ? undefined : theme.red)} />
        <div>
          <Big size={170}>{fmt(n)}</Big>
          <Label size={32}>of 391 upstream tests run</Label>
        </div>
      </div>
    </Stage>
  );
};

// 5. The first full run
const Crash: React.FC<P> = () => {
  const v = useRoll(0, 311, 6, 40);
  const crashed = ['06-bridge-b2br-disconnect-qos1', '07-will-null-topic', '17-control-list-listeners', '21-proxy-v1-success', '09-plugin-unsupported', 'apps-ctrl-dynsec', '02-subscribe-env'];
  return (
    <Stage>
      <Kicker>The first full run on QNX 8.0</Kicker>
      <div style={{ display: 'flex', gap: 90, marginTop: 40, alignItems: 'center' }}>
        <Ring value={v} total={391} size={560}>
          <div><Big size={150}>{fmt(v)}</Big><Label size={30}>of 391 passed</Label></div>
        </Ring>
        <div>
          <Rise at={40}><Big size={96} color={theme.red}>17 crashed</Big></Rise>
          <div style={{ marginTop: 30 }}>
            {crashed.map((t, i) => (
              <Rise key={t} at={50 + i * 4}><div style={{ font: `400 28px/1.7 ${theme.mono}`, color: theme.ink2 }}>{t}</div></Rise>
            ))}
            <Rise at={80}><div style={{ font: `400 28px/1.7 ${theme.mono}`, color: theme.ink3 }}>and ten more</div></Rise>
          </div>
        </div>
      </div>
    </Stage>
  );
};

// 6. QNX's dumper and the SDP's gdb, the real backtrace
const Dumper: React.FC<P> = () => {
  const lines = useLines('real/gdb-core1.txt');
  return (
    <Stage>
      <Kicker>QNX dumper core file, read with the SDP's ntox86_64-gdb</Kicker>
      <div style={{ marginTop: 40 }}>
        <Terminal title="gdb mosquitto mosquitto.1.core" lines={lines} at={8} perFrame={0.3} rows={20} width={1640} size={21} wrap
          mark={(l) => (l.includes('strlen') || l.includes('SIGSEGV') ? theme.red : l.includes('Client %s') || l.includes('do_disconnect') ? theme.lime : undefined)} />
      </div>
    </Stage>
  );
};

// 7. The bug: undefined behaviour that glibc hides
const Bug: React.FC<P> = () => (
  <Stage>
    <Kicker>log__printf(..., "Client %s [%s:%d] disconnected", NULL, ...)</Kicker>
    <div style={{ display: 'flex', gap: 48, marginTop: 70 }}>
      <Rise at={6}>
        <Glass style={{ width: 760, padding: 56 }}>
          <Label>Linux, glibc</Label>
          <div style={{ font: `500 44px/1.5 ${theme.mono}`, marginTop: 30, color: theme.ink2 }}>Client (null) [(null):0]<br />disconnected</div>
          <div style={{ font: `400 28px ${theme.font}`, color: theme.ink3, marginTop: 30 }}>Prints a placeholder and carries on</div>
        </Glass>
      </Rise>
      <Rise at={40}>
        <Glass strong style={{ width: 760, padding: 56, border: `2px solid ${theme.red}` }}>
          <Label color={theme.red}>QNX 8.0</Label>
          <div style={{ font: `500 44px/1.5 ${theme.mono}`, marginTop: 30, color: theme.red }}>SIGSEGV in strlen()</div>
          <div style={{ font: `400 28px ${theme.font}`, color: theme.ink2, marginTop: 30 }}>Undefined in the C standard, so QNX stops</div>
        </Glass>
      </Rise>
    </div>
    <Rise at={110}><div style={{ font: `500 40px ${theme.font}`, marginTop: 70, color: theme.lime }}>The bug was in upstream Mosquitto, on every platform.</div></Rise>
  </Stage>
);

const Fix: React.FC<P> = () => {
  const v = useRoll(311, 381, 4, 36);
  return (
    <Stage>
      <Kicker>broker: never pass NULL to %s in log messages</Kicker>
      <div style={{ display: 'flex', gap: 90, marginTop: 40, alignItems: 'center' }}>
        <Ring value={v} total={391} size={560}><div><Big size={150}>{fmt(v)}</Big><Label size={30}>of 391 passed</Label></div></Ring>
        <Rise at={30}><div style={{ font: `400 36px/1.5 ${theme.font}`, color: theme.ink2, maxWidth: 700 }}>Every log call that could pass NULL, in the broker, a plugin and the client library, fixed at the source.</div></Rise>
      </div>
    </Stage>
  );
};

// 8. The last ten, with QNX's own tools
const Last: React.FC<P> = () => {
  const cards = [
    { n: '5 tests', t: 'HTTP API', d: 'libmicrohttpd 1.0.1 on GMP, nettle and gnutls, built from qnx-ports recipes' },
    { n: '2 tests', t: 'Broker CPU and memory', d: "devctl(DCMD_PROC_INFO) on /proc, from QNX's process manager" },
    { n: '3 tests', t: 'Linux-only assumptions', d: "Payloads sized to QNX's argument limit; Windows' path for bind_interface" },
  ];
  return (
    <Stage>
      <Kicker>The last ten</Kicker>
      <div style={{ display: 'flex', gap: 36, marginTop: 70 }}>
        {cards.map((c, i) => (
          <Rise key={c.t} at={8 + i * 22}>
            <Glass style={{ width: 520, height: 470, padding: 48, boxSizing: 'border-box' }}>
              <Label color={theme.lime}>{c.n}</Label>
              <div style={{ font: `600 52px/1.1 ${theme.font}`, marginTop: 22 }}>{c.t}</div>
              <div style={{ font: `400 30px/1.45 ${theme.font}`, color: theme.ink2, marginTop: 26 }}>{c.d}</div>
            </Glass>
          </Rise>
        ))}
      </div>
    </Stage>
  );
};

// 9. 391 of 391, the dashboard
const All: React.FC<P> = ({ duration }) => {
  const frame = useCurrentFrame();
  const z = interpolate(frame, [0, duration], [0.96, 1.04], clamp);
  return (
    <AbsoluteFill>
      <AbsoluteFill style={{ transform: `scale(${String(z)})`, transformOrigin: '50% 40%' }}>
        <Img src={staticFile('shots/dash-suite.png')} style={{ width: 1920, position: 'absolute', top: 0, left: 0 }} />
      </AbsoluteFill>
      <div style={{ position: 'absolute', right: 150, bottom: 110 }}>
        <Rise at={14}><Glass strong style={{ padding: '36px 52px' }}><Big size={110} color={theme.lime}>391 / 391</Big><Label size={30}>on QNX 8.0 and on Linux, same build</Label></Glass></Rise>
      </div>
    </AbsoluteFill>
  );
};

// 10. The benchmark tail
const Bench: React.FC<P> = () => {
  const w = 1020;
  const rows = [
    { s: 'QNX 8.0', v: 594, c: theme.lime },
    { s: 'Linux', v: 2044, c: 'rgba(255,255,255,.45)' },
  ];
  return (
    <Stage>
      <Kicker>Round trip beside a CPU-saturating neighbour, broker at SCHED_FIFO 20</Kicker>
      <Rise at={4}><div style={{ font: `600 64px ${theme.font}`, marginTop: 30 }}>One message in a thousand (p99.9)</div></Rise>
      <div style={{ marginTop: 70, display: 'grid', gap: 54 }}>
        {rows.map((r, i) => (
          <Rise key={r.s} at={14 + i * 16}>
            <div style={{ display: 'flex', alignItems: 'center', gap: 40 }}>
              <div style={{ width: 220, font: `500 40px ${theme.font}` }}>{r.s}</div>
              <Bar frac={r.v / 2200} at={20 + i * 16} color={r.c} width={w} height={84} />
              <div style={{ font: `600 60px ${theme.font}`, whiteSpace: 'nowrap', color: r.c === theme.lime ? theme.lime : theme.ink }}>{fmt(r.v)} µs</div>
            </div>
          </Rise>
        ))}
      </div>
      <Rise at={70}><div style={{ font: `400 28px/1.5 ${theme.font}`, color: theme.ink3, marginTop: 80 }}>64-byte QoS 0 messages. Median of five GitHub runners, QNX and Linux guests with 2 vCPUs and 1 GB each. Worst case 3.2 ms on QNX, 5.1 ms on Linux.</div></Rise>
    </Stage>
  );
};

// 11. Throughput, and QNX's hogs saying why
const Honest: React.FC<P> = () => {
  const hogs = [
    { p: 'io-sock', ms: '1049', pc: '52%' },
    { p: 'mqbench (client)', ms: '193', pc: '9%' },
    { p: 'mosquitto (broker)', ms: '153', pc: '7%' },
  ];
  return (
    <Stage>
      <Kicker>Throughput, 64-byte QoS 0 messages per second</Kicker>
      <div style={{ display: 'grid', gap: 40, marginTop: 50 }}>
        {[{ s: 'Linux', v: 227385, c: 'rgba(255,255,255,.45)' }, { s: 'QNX 8.0', v: 41174, c: theme.lime }].map((r, i) => (
          <Rise key={r.s} at={6 + i * 12}>
            <div style={{ display: 'flex', alignItems: 'center', gap: 40 }}>
              <div style={{ width: 220, font: `500 38px ${theme.font}` }}>{r.s}</div>
              <Bar frac={r.v / 240000} at={10 + i * 12} color={r.c} width={1000} height={64} />
              <div style={{ font: `600 50px ${theme.font}` }}>{fmt(r.v)}</div>
            </div>
          </Rise>
        ))}
      </div>
      <Rise at={70}>
        <Glass style={{ marginTop: 70, padding: '34px 46px', width: 1100 }}>
          <Label color={theme.lime}>QNX hogs, during the QoS 0 run (share of all CPU time)</Label>
          {hogs.map((h, i) => (
            <div key={h.p} style={{ display: 'flex', font: `400 32px/1.7 ${theme.mono}`, color: i === 0 ? theme.ink : theme.ink2, marginTop: i === 0 ? 14 : 0 }}>
              <div style={{ width: 560 }}>{h.p}</div><div style={{ width: 220, textAlign: 'right' }}>{h.ms} ms</div><div style={{ width: 200, textAlign: 'right', color: i === 0 ? theme.lime : undefined }}>{h.pc}</div>
            </div>
          ))}
        </Glass>
      </Rise>
    </Stage>
  );
};

// 12. Giving it back
const Back: React.FC<P> = () => (
  <Stage>
    <Kicker>On its way home</Kicker>
    <div style={{ display: 'flex', gap: 48, marginTop: 70 }}>
      {[
        { k: 'eclipse-mosquitto/mosquitto #3852', t: 'Fixes for QNX 8.0', d: 'db_dump build, NULL %s in log messages, tests where ARG_MAX is small. Three signed-off commits.' },
        { k: 'qnx-ports/build-files #363', t: 'Mosquitto 2.1.4 for QNX', d: 'From 2.0.15 to the current release, with TLS and the test suite built for QNX.' },
      ].map((c, i) => (
        <Rise key={c.k} at={8 + i * 20}>
          <Glass strong style={{ width: 760, padding: 56, boxSizing: 'border-box' }}>
            <Label color={theme.lime}>Open pull request</Label>
            <div style={{ font: `500 30px ${theme.mono}`, color: theme.ink2, marginTop: 18 }}>{c.k}</div>
            <div style={{ font: `600 62px/1.1 ${theme.font}`, marginTop: 26 }}>{c.t}</div>
            <div style={{ font: `400 30px/1.45 ${theme.font}`, color: theme.ink2, marginTop: 26 }}>{c.d}</div>
          </Glass>
        </Rise>
      ))}
    </div>
  </Stage>
);

const Close: React.FC<P> = () => (
  <Center style={{ flexDirection: 'column' }}>
    <BlurText text="Mosquitto for QNX" at={4} style={{ font: `600 150px ${theme.font}`, color: theme.ink, letterSpacing: '-.03em' }} />
    <Rise at={28}><div style={{ font: `400 40px ${theme.font}`, color: theme.ink2, marginTop: 30 }}>Built with QNX's tools. Proven on QNX. Given back.</div></Rise>
    <Rise at={48}><div style={{ marginTop: 60, transform: 'scale(1.35)' }}><Chip on>See It on GitHub</Chip></div></Rise>
    <Rise at={56}><div style={{ font: `500 32px ${theme.mono}`, color: theme.ink, marginTop: 28 }}>github.com/asiyetajwa/mosquitto-for-qnx</div></Rise>
    <Rise at={64}><Label size={26}>Built for the QNX Global Hackathon</Label></Rise>
  </Center>
);

export const SCENE_COMPONENTS: Record<SceneId, React.FC<P>> = {
  hook: Hook, old: Old, question: Question, title: Title, build: Build, suite: Suite, crash: Crash, dumper: Dumper,
  bug: Bug, fix: Fix, last: Last, all: All, bench: Bench, honest: Honest, back: Back, close: Close,
};
