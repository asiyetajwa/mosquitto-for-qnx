import { continueRender, delayRender, staticFile } from 'remotion';

// Mosquitto for QNX's look, the results dashboard's own tokens: frosted taupe glass in a warm room, white ink, one
// lime accent (after Brian's smart-home reference). Outfit and JetBrains Mono (SIL Open Font License).
export const theme = {
  roomA: '#b39a84',
  roomB: '#4b3d33',
  roomC: '#9b8571',
  roomD: '#5d4e43',
  glass: 'rgba(150, 128, 110, 0.42)',
  card: 'rgba(255, 255, 255, 0.085)',
  card2: 'rgba(255, 255, 255, 0.14)',
  line: 'rgba(255, 255, 255, 0.14)',
  ink: '#ffffff',
  ink2: 'rgba(255, 255, 255, 0.72)',
  ink3: 'rgba(255, 255, 255, 0.5)',
  lime: '#c4e04e',
  red: '#ff8a7a',
  term: 'rgba(28, 22, 18, 0.72)',
  font: "'Outfit', system-ui, sans-serif",
  mono: "'JetBrains Mono', ui-monospace, monospace",
  // kept for the shared components
  tile: '#5d4e43',
} as const;

let fontsRequested = false;

export function ensureFonts(): void {
  if (fontsRequested || typeof document === 'undefined') return;
  fontsRequested = true;
  const handle = delayRender('Loading fonts');
  const faces = [
    ...[400, 500, 600].map((w) => new FontFace('Outfit', `url(${staticFile(`fonts/outfit-${String(w)}.woff2`)}) format('woff2')`, { weight: String(w) })),
    ...[400, 500].map((w) => new FontFace('JetBrains Mono', `url(${staticFile(`fonts/mono-${String(w)}.woff2`)}) format('woff2')`, { weight: String(w) })),
  ];
  Promise.all(faces.map((f) => f.load().then((x) => { document.fonts.add(x); })))
    .catch((err: unknown) => { console.error(err); })
    .finally(() => { continueRender(handle); });
}
