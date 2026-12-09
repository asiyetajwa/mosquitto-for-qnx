import { createFilm } from '../components/Film';
import { Room } from './kit';
import { SCENE_COMPONENTS } from './scenes';
import { SCENES } from './script';

export const mosquittoFilm = createFilm('mosquitto', SCENES.map((s) => ({ ...s })), SCENE_COMPONENTS, Room);
