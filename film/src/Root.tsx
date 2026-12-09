import React from 'react';
import { Composition, Still } from 'remotion';
import { Thumbnail } from './mosquitto/Thumbnail';
import { FPS } from './components/Film';
import { mosquittoFilm } from './mosquitto/MosquittoFilm';

export const Root: React.FC = () => (
  <>
  <Composition id="Mosquitto" component={mosquittoFilm.Component} durationInFrames={mosquittoFilm.durationInFrames} fps={FPS} width={1920} height={1080}
    defaultProps={mosquittoFilm.defaultProps} calculateMetadata={mosquittoFilm.calculateMetadata} />
  <Still id="Thumbnail" component={Thumbnail} width={1920} height={1080} />
  </>
);
