// Mosquitto for QNX, the hackathon film. Narrated by the hackathon narrator ("Brian", ElevenLabs), every line recorded
// with its neighbours as context and checked word for word by scripts/takes.mjs. Every number on screen and in the
// narration comes from results/RESULTS.md (scripts/collect.py) or docs/UPSTREAM.md; numbers are spoken as a person says
// them. Copy rules: first person plural, the problem we hit ourselves first, no em dashes, Title Case calls to action.

export const SCENES = [
  { id: 'hook', voiceover: 'We are building a safety system on QNX eight point oh, and it needed to talk to the rest of the machine over MQTT.', minSeconds: 6 },
  { id: 'old', voiceover: 'QNX\'s own ports collection carried Mosquitto two point oh, several releases behind upstream, and nobody had published its test results on QNX.', minSeconds: 7 },
  { id: 'question', voiceover: 'So we could not answer the first question you ask of a broker. Does it work?', minSeconds: 4 },
  { id: 'title', voiceover: 'So we brought Mosquitto two point one point four to QNX eight point oh, and ran every upstream test on a QNX target.', minSeconds: 6 },
  { id: 'build', voiceover: 'We cross-built it with the compiler in QNX\'s SDP, made a bootable QNX target with QNX\'s own image tool, and booted it in a virtual machine.', minSeconds: 7 },
  { id: 'suite', voiceover: 'Then we ran all three hundred and ninety one upstream tests on the target, one by one.', minSeconds: 5 },
  { id: 'crash', voiceover: 'The first full run passed three hundred and eleven. The broker crashed in seventeen tests.', minSeconds: 5 },
  { id: 'dumper', voiceover: 'QNX\'s dumper wrote a core file for every crash, and the SDP\'s debugger traced each one to the same mistake: a log message handed a null string.', minSeconds: 8 },
  { id: 'bug', voiceover: 'Linux prints the word null, and moves on. QNX\'s C library does what the standard allows, and stops. The bug was in Mosquitto on every platform. QNX found it.', minSeconds: 8 },
  { id: 'fix', voiceover: 'We fixed it, and three hundred and eighty one tests passed.', minSeconds: 4 },
  { id: 'last', voiceover: 'The last ten took QNX\'s own tools. We built the HTTP API\'s libraries from QNX\'s port recipes, and read the broker\'s CPU time and memory straight from QNX\'s process manager.', minSeconds: 9 },
  { id: 'all', voiceover: 'Now all three hundred and ninety one tests pass, on QNX and on Linux. Where QNX works differently, the read me says so.', minSeconds: 7 },
  { id: 'bench', voiceover: 'Then we measured it beside a neighbour that keeps every CPU busy. With the broker given its priority, one message in a thousand took under six hundred microseconds on QNX. On Linux, it took over two thousand.', minSeconds: 10 },
  { id: 'honest', voiceover: 'Linux moves more messages per second. QNX\'s hogs shows why: the network stack runs as its own process, and it is the busiest thing on the system.', minSeconds: 9 },
  { id: 'back', voiceover: 'Every fix is on its way home: a pull request to Eclipse Mosquitto, and Mosquitto two point one point four for QNX\'s own ports collection.', minSeconds: 7 },
  { id: 'close', voiceover: 'Mosquitto for QNX. Built with QNX\'s tools, proven on QNX, and given back.', minSeconds: 6 },
] as const;

export type SceneId = (typeof SCENES)[number]['id'];
