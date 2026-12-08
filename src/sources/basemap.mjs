const semanticSources = [
    'places',
    'transit_stops',
    'place_labels',
    'area_labels',
    'building_labels',
    'named_roads'
];

const vectorSources = [
    'ocean',
    'land',
    'water',
    'waterways',
    'coastline',
    'running_track_lanes',
    'pitch_markings',
    'bleacher_rows',
    'transportation',
    'transportation_areas',
    'road_surfaces',
    'sidewalk_surfaces',
    'crossing_markings',
    'named_road_surfaces',
    'buildings',
    'barriers',
    'barrier_points'
];

export function createSources(representation, martinUrl = '') {
    const baseUrl = (martinUrl ?? '').replace(/\/+$/, '');
    const sources = Object.fromEntries(semanticSources.map(name => [
        name, {type: 'vector', url: `${baseUrl}/${name}`}
    ]));
    sources.places.promoteId = 'place_id';

    if (representation.surface === 'vector') {
        for (const name of vectorSources) {
            sources[name] = {type: 'vector', url: `${baseUrl}/${name}`};
        }
        return sources;
    }

    sources['regional-satellite'] = {
        type: 'raster',
        tiles: ['https://services.arcgisonline.com/ArcGIS/rest/services/World_Imagery/MapServer/tile/{z}/{y}/{x}'],
        tileSize: 256,
        maxzoom: 19
    };

    if (representation.surface === 'aerial') {
        sources['campus-aerial'] = {
            type: 'raster',
            url: `${baseUrl}/result.martin.allzoom.cog`,
            tileSize: 512,
            scheme: 'xyz'
        };
    }
    return sources;
}
