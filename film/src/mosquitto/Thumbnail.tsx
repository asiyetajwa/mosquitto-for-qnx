import React from 'react';
import { ensureFonts, theme } from '../theme';
import { Big, Chip, Glass, Label, Ring, Room } from './kit';

// The cover for YouTube and Devpost: the name, the proof (391 of 391) and the platform, nothing animated.
export const Thumbnail: React.FC = () => {
  ensureFonts();
  return (
  <div style={{ position: 'absolute', inset: 0, fontFamily: theme.font }}>
    <Room />
    <div style={{ position: 'absolute', left: 120, top: 0, bottom: 0, display: 'flex', flexDirection: 'column', justifyContent: 'center', width: 980 }}>
      <Label color={theme.lime} size={40}>QNX 8.0 · Eclipse Mosquitto 2.1.4</Label>
      <Big size={168} style={{ marginTop: 26, lineHeight: 1.0 }}>Mosquitto for QNX</Big>
      <div style={{ display: 'flex', gap: 18, marginTop: 56, transform: 'scale(1.3)', transformOrigin: 'left center' }}>
        <Chip on>Every upstream test</Chip><Chip>Fixes sent upstream</Chip>
      </div>
    </div>
    <div style={{ position: 'absolute', right: 120, top: 190 }}>
      <Glass strong style={{ width: 640, height: 700, borderRadius: 56, display: 'grid', placeItems: 'center' }}>
        <Ring value={391} total={391} size={500}>
          <div style={{ textAlign: 'center' }}>
            <div style={{ font: `600 168px/1 ${theme.font}`, color: theme.lime, letterSpacing: '-.03em' }}>391</div>
            <Label size={36}>of 391 pass on QNX</Label>
          </div>
        </Ring>
      </Glass>
    </div>
  </div>
);
};
