// Builds the MapLibre map styles (DS17: a muted map so the colored pins carry the color) for
// OpenFreeMap's OpenMapTiles vector tiles. One palette per theme; same layers for both.
//   node docs/design/map-style/build-styles.mjs   → assets/map/style-{light,dark}.json (app) + styles.js (preview)
import { writeFileSync } from 'node:fs';
import { dirname, join } from 'node:path';
import { fileURLToPath } from 'node:url';

const palettes = {
  light: {
    ground: '#e9ebef',
    building: '#e4e6eb',
    buildingEdge: '#e4e6eb',
    park: '#dcefd8',
    water: '#cfe3f6',
    road: '#ffffff',
    roadMajor: '#ffffff',
    roadCasing: '#d9dde3',
    label: '#8a9099',
    labelHalo: '#f5f6f8',
    waterLabel: '#7fa3c4',
  },
  dark: {
    ground: '#1d1e22',
    building: '#202125',
    buildingEdge: '#202125',
    park: '#14261a',
    water: '#0d2236',
    road: '#2e3036',
    roadMajor: '#3a3d44',
    roadCasing: '#1d1e22',
    label: '#6e7177',
    labelHalo: '#1d1e22',
    waterLabel: '#3d5d7a',
  },
};

const font = ['Noto Sans Regular'];
const name = ['coalesce', ['get', 'name:latin'], ['get', 'name']];
const classIs = (...c) => ['match', ['get', 'class'], c, true, false];
const byZoom = (...stops) => ['interpolate', ['exponential', 1.5], ['zoom'], ...stops];

const major = classIs('primary', 'secondary', 'tertiary', 'trunk', 'motorway');
const minor = classIs('minor', 'service', 'track');
const majorWidth = byZoom(10, 1, 14, 5, 16, 11, 18, 28);
const minorWidth = byZoom(13, 0.5, 15, 3, 16, 6, 18, 18);

function style(p, theme) {
  return {
    version: 8,
    name: `Reminder App ${theme}`,
    sources: { openmaptiles: { type: 'vector', url: 'https://tiles.openfreemap.org/planet' } },
    glyphs: 'https://tiles.openfreemap.org/fonts/{fontstack}/{range}.pbf',
    layers: [
      { id: 'ground', type: 'background', paint: { 'background-color': p.ground } },
      {
        id: 'park',
        type: 'fill',
        source: 'openmaptiles',
        'source-layer': 'park',
        paint: { 'fill-color': p.park },
      },
      {
        id: 'green',
        type: 'fill',
        source: 'openmaptiles',
        'source-layer': 'landcover',
        filter: classIs('grass', 'wood'),
        paint: { 'fill-color': p.park, 'fill-opacity': 0.7 },
      },
      {
        id: 'green-landuse',
        type: 'fill',
        source: 'openmaptiles',
        'source-layer': 'landuse',
        filter: classIs('pitch', 'playground', 'cemetery', 'garden'),
        paint: { 'fill-color': p.park, 'fill-opacity': 0.7 },
      },
      { id: 'water', type: 'fill', source: 'openmaptiles', 'source-layer': 'water', paint: { 'fill-color': p.water } },
      {
        id: 'waterway',
        type: 'line',
        source: 'openmaptiles',
        'source-layer': 'waterway',
        paint: { 'line-color': p.water, 'line-width': byZoom(12, 1, 18, 6) },
      },
      {
        id: 'building',
        type: 'fill',
        source: 'openmaptiles',
        'source-layer': 'building',
        minzoom: 14,
        paint: { 'fill-color': p.building, 'fill-outline-color': p.buildingEdge },
      },
      {
        id: 'road-major-casing',
        type: 'line',
        source: 'openmaptiles',
        'source-layer': 'transportation',
        filter: major,
        layout: { 'line-cap': 'round', 'line-join': 'round' },
        paint: { 'line-color': p.roadCasing, 'line-width': byZoom(10, 2, 14, 7, 16, 13, 18, 30) },
      },
      {
        id: 'road-minor',
        type: 'line',
        source: 'openmaptiles',
        'source-layer': 'transportation',
        filter: minor,
        layout: { 'line-cap': 'round', 'line-join': 'round' },
        paint: { 'line-color': p.road, 'line-width': minorWidth },
      },
      {
        id: 'road-major',
        type: 'line',
        source: 'openmaptiles',
        'source-layer': 'transportation',
        filter: major,
        layout: { 'line-cap': 'round', 'line-join': 'round' },
        paint: { 'line-color': p.roadMajor, 'line-width': majorWidth },
      },
      {
        id: 'water-label',
        type: 'symbol',
        source: 'openmaptiles',
        'source-layer': 'water_name',
        layout: { 'text-field': name, 'text-font': font, 'text-size': 12 },
        paint: { 'text-color': p.waterLabel, 'text-halo-color': p.labelHalo, 'text-halo-width': 1.2 },
      },
      {
        id: 'road-label',
        type: 'symbol',
        source: 'openmaptiles',
        'source-layer': 'transportation_name',
        minzoom: 14,
        filter: classIs('primary', 'secondary', 'tertiary', 'minor', 'trunk'),
        layout: {
          'symbol-placement': 'line',
          'text-field': name,
          'text-font': font,
          'text-size': byZoom(14, 10, 18, 13),
          'text-padding': 8,
        },
        paint: { 'text-color': p.label, 'text-halo-color': p.labelHalo, 'text-halo-width': 1.4 },
      },
      {
        id: 'place-label',
        type: 'symbol',
        source: 'openmaptiles',
        'source-layer': 'place',
        filter: classIs('city', 'town', 'village', 'suburb', 'neighbourhood', 'quarter'),
        layout: {
          'text-field': name,
          'text-font': font,
          'text-size': ['match', ['get', 'class'], ['city', 'town'], 15, 12],
          'text-max-width': 8,
        },
        paint: { 'text-color': p.label, 'text-halo-color': p.labelHalo, 'text-halo-width': 1.4 },
      },
    ],
  };
}

const here = dirname(fileURLToPath(import.meta.url));
const all = {};
for (const [theme, p] of Object.entries(palettes)) {
  all[theme] = style(p, theme);
  writeFileSync(join(here, '../../../assets/map', `style-${theme}.json`), `${JSON.stringify(all[theme], null, 2)}\n`);
}
// preview.html opens from file://, where fetch() of the JSON is blocked.
writeFileSync(join(here, 'styles.js'), `window.MAP_STYLES = ${JSON.stringify(all)};\n`);
