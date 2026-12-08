import assert from 'node:assert/strict';
import {test} from 'node:test';
import {validateStyleMin} from '@maplibre/maplibre-gl-style-spec';
import {createStyle} from '../src/style.mjs';

test('the 2D style requests Martin sources and uses the published places layer', () => {
    const origin = 'http://127.0.0.1:3001';
    const style = createStyle('2d', {martinUrl: origin + '/'});

    assert.deepEqual(validateStyleMin(style), []);
    for (const [id, source] of Object.entries(style.sources)) {
        assert.equal(source.url, `${origin}/${id}`);
        assert.equal(source.encoding, undefined);
    }
    assert.equal(style.sources.places.promoteId, 'place_id');
    assert.equal(style.sources.poi_render, undefined);
    for (const prefix of ['poi-markers-', 'poi-labels-', 'poi-hit-area', 'selected-poi-']) {
        const layers = style.layers.filter(layer => layer.id.startsWith(prefix));
        assert.ok(layers.length, prefix);
        for (const layer of layers) {
            assert.equal(layer.source, 'places', layer.id);
            assert.equal(layer['source-layer'], 'places', layer.id);
        }
    }
});

test('the 2D style supports same-origin and prefixed Martin routes', () => {
    assert.equal(createStyle().sources.places.url, '/places');
    assert.equal(createStyle('2d', {martinUrl: '/martin/'}).sources.places.url, '/martin/places');
});

test('pitch markings use the Martin source and draw over the pitch fill', () => {
    const style = createStyle('2d');
    const index = style.layers.findIndex(layer => layer.id === 'sports-pitch-markings');
    const fill = style.layers.findIndex(layer => layer.id === 'sports-pitch-base');
    assert.ok(fill >= 0 && index > fill);
    assert.equal(style.sources.pitch_markings.url, '/pitch_markings');
    assert.equal(style.layers[index].source, 'pitch_markings');
    assert.equal(style.layers[index]['source-layer'], 'pitch_markings');
    assert.equal(style.layers[index].minzoom, 17);
});
