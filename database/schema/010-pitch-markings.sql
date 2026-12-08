-- Opt in individual pitches by OSM area ID. Imported polygons remain the
-- source of their footprints. The template is local map data.
CREATE TABLE IF NOT EXISTS map.pitch_marking_specs (
    area_id bigint PRIMARY KEY,
    sport text NOT NULL CHECK (sport IN (
        'soccer', 'basketball', 'tennis', 'volleyball', 'beachvolleyball'
    )),
    note text NOT NULL
);

CREATE OR REPLACE VIEW basemap.pitch_markings AS
WITH template_lines (sport, wkt, circle_x, circle_y) AS (
    -- Templates use a rectangle from -1 to 1 on both axes. X is the long axis.
    VALUES
        ('soccer',
         'MULTILINESTRING(
             (0 -1,0 1),
             (-1 -.59,-.69 -.59,-.69 .59,-1 .59),
             (1 -.59,.69 -.59,.69 .59,1 .59),
             (-1 -.27,-.90 -.27,-.90 .27,-1 .27),
             (1 -.27,.90 -.27,.90 .27,1 .27)
         )',
         .174, .269),
        ('basketball',
         'MULTILINESTRING(
             (0 -1,0 1),
             (-1 -.33,-.58 -.33,-.58 .33,-1 .33),
             (1 -.33,.58 -.33,.58 .33,1 .33),
             (-1 -.88,-.80 -.88,-.64 -.82,-.50 -.63,-.39 -.34,-.36 0,
              -.39 .34,-.50 .63,-.64 .82,-.80 .88,-1 .88),
             (1 -.88,.80 -.88,.64 -.82,.50 -.63,.39 -.34,.36 0,
              .39 .34,.50 .63,.64 .82,.80 .88,1 .88)
         )',
         .129, .240),
        ('tennis',
         'MULTILINESTRING((-1 -.75,1 -.75),(-1 .75,1 .75),(-.54 -.75,-.54 .75),(.54 -.75,.54 .75),(-.54 0,.54 0))',
         NULL, NULL),
        ('volleyball',
         'MULTILINESTRING((0 -1,0 1),(-.333 -1,-.333 1),(.333 -1,.333 1))',
         NULL, NULL),
        ('beachvolleyball', 'MULTILINESTRING EMPTY', NULL, NULL)
), templates AS (
    SELECT sport,
           ST_CollectionExtract(ST_Collect(ARRAY[
               ST_ExteriorRing(ST_MakeEnvelope(-1, -1, 1, 1)),
               ST_GeomFromText(wkt),
               ST_Scale(ST_ExteriorRing(ST_Buffer(ST_Point(0, 0), 1)),
                        circle_x, circle_y)
           ]), 2) AS geom
    FROM template_lines
), footprints AS (
    SELECT spec.area_id, spec.sport,
           ST_Transform(ST_CollectionExtract(land.geom, 3), 2100) AS geom
    FROM map.pitch_marking_specs spec
    JOIN basemap.land land USING (area_id)
    WHERE land.leisure = 'pitch'
), frames AS (
    SELECT area_id, sport, geom, ST_OrientedEnvelope(geom) AS frame
    FROM footprints
), axes AS (
    SELECT f.*, ST_Centroid(f.frame) AS center,
           (ST_X(ST_EndPoint(e.geom)) - ST_X(ST_StartPoint(e.geom))) / 2 AS dx,
           (ST_Y(ST_EndPoint(e.geom)) - ST_Y(ST_StartPoint(e.geom))) / 2 AS dy,
           ST_Area(f.frame) / NULLIF(ST_Length(e.geom)^2, 0) AS aspect
    FROM frames f
    CROSS JOIN LATERAL (
        SELECT geom FROM ST_DumpSegments(f.frame)
        ORDER BY ST_Length(geom) DESC, path
        LIMIT 1
    ) e
    WHERE GeometryType(f.frame) = 'POLYGON'
)
SELECT a.area_id, a.sport,
       ST_Transform(fit.markings, 4326)::geometry(MultiLineString, 4326) AS geom
FROM axes a
JOIN templates t USING (sport)
CROSS JOIN LATERAL (
    -- Keep the largest inset rectangle that fits the actual footprint. The
    -- same transform applies to the interior markings, even for oval pitches.
    SELECT ST_Affine(ST_SetSRID(t.geom, 2100),
                     a.dx * s, -a.dy * a.aspect * s,
                     a.dy * s,  a.dx * a.aspect * s,
                     ST_X(a.center), ST_Y(a.center)) AS markings
    FROM (SELECT pct / 100.0 AS s FROM generate_series(95, 50, -5) AS pct) scales
    WHERE ST_CoveredBy(
        ST_Affine(ST_MakeEnvelope(-1, -1, 1, 1, 2100),
                  a.dx * s, -a.dy * a.aspect * s,
                  a.dy * s,  a.dx * a.aspect * s,
                  ST_X(a.center), ST_Y(a.center)),
        a.geom
    )
    ORDER BY s DESC
    LIMIT 1
) fit;

GRANT SELECT ON basemap.pitch_markings TO maps;
