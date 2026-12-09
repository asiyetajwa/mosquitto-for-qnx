import React from 'react';
import { Composition } from 'remotion';
import { FPS } from './components/Film';
import { mosquittoFilm } from './mosquitto/MosquittoFilm';

export const Root: React.FC = () => (
  <Composition id="Mosquitto" component={mosquittoFilm.Component} durationInFrames={mosquittoFilm.durationInFrames} fps={FPS} width={1920} height={1080}
    defaultProps={mosquittoFilm.defaultProps} calculateMetadata={mosquittoFilm.calculateMetadata} />
);
